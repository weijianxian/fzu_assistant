import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart'
    show InAppWebViewController;
import 'package:fzu_assistant/common/utils/serial_queue.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/service/webview_session.dart';
import 'package:html/parser.dart' as html;
import 'package:pointycastle/export.dart';

typedef SmsVerification = Future<String?> Function(
  String phone,
  String tip,
  Future<void> Function() sendSms,
);

/// 请求发出时的账号、登录代次和业务凭据，供响应回来时核对。
class SsoTokenSnapshot {
  const SsoTokenSnapshot._(
    this._prefix,
    this._kind,
    this._generation,
    this.value,
  );
  final String _prefix, _kind;
  final int _generation;
  final String? value;
  String get _key => '$_prefix$_kind';
}

/// Protocol adapted from west2-online/fzuhelper-app lib/sso-login.ts.
/// SSO cookies are isolated from the academic session and stored per account.
class SsoService {
  SsoService({Dio? dio, Future<void> Function()? clearWebViewCookies})
    : dio = dio ?? Dio(),
      _clearWebViewCookies = clearWebViewCookies ?? clearNativeWebViewCookies {
    this.dio.options
      ..followRedirects = false
      ..connectTimeout = const Duration(seconds: 20)
      ..receiveTimeout = const Duration(seconds: 30)
      ..validateStatus = (status) => status != null && status < 500;
    // Login and the native browser must present the same client identity.
    this.dio.options.headers['User-Agent'] = userAgent;
    this.dio.interceptors.add(_cookieManager);
  }

  static final instance = SsoService();
  static const loginUrl = 'https://sso.fzu.edu.cn/login';
  static const _smsUrl =
      'https://sso.fzu.edu.cn/api/protected/sms/publicNoToken/sendSmsCode';
  static const _traceSms = bool.fromEnvironment('FZU_SSO_SMS_TRACE');
  static const studyAuthorizeUrl =
      'https://sso.fzu.edu.cn/oauth2.0/authorize?response_type=code&client_id=wlwxt&redirect_uri=http://aiot.fzu.edu.cn/api/admin/sso/getIbsToken';
  static const appUserAgent =
      'appId/cn.edu.fzu.fdxypa appScheme/kysk-fdxy-app hengfeng/fdxyappzs appType/2 ruijie-facecamera';
  static const userAgent =
      'Mozilla/5.0 (iPad; CPU OS 18_3 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 $appUserAgent';

  static Future<String> browserUserAgent() async => Platform.isAndroid
      ? '${await InAppWebViewController.getDefaultUserAgent()} $appUserAgent'
      : userAgent;

  final Dio dio;
  CookieManager _cookieManager = CookieManager(CookieJar());
  CookieJar get _cookies => _cookieManager.cookieJar;
  final sessionRevision = ValueNotifier(0);
  int _sessionGeneration = 0;
  bool _loggingOut = false;
  final Future<void> Function() _clearWebViewCookies;
  final _storage = const FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  final _queue = SerialQueue();

  static String _prefix(String account) =>
      'fzu_sso_${Uri.encodeComponent(account)}_';
  static const _keys = ['cookie', 'study_token', 'campus_token'];

  Future<String?> _accountPrefix() async {
    final account = (await AuthStorage().loadCredentials())?.username;
    return account == null ? null : _prefix(account);
  }

  Future<String> _key(String kind) async {
    final prefix = await _accountPrefix();
    if (prefix == null) throw Exception('请先登录教务账号');
    return '$prefix$kind';
  }

  Future<String?> loadStudyToken() async =>
      _storage.read(key: await _key('study_token'));

  Future<SsoTokenSnapshot> captureStudyToken() => _capture('study_token');
  Future<SsoTokenSnapshot> captureCampusToken() => _capture('campus_token');

  Future<SsoTokenSnapshot> _capture(String kind) async {
    final generation = _sessionGeneration;
    final prefix = await _key('');
    return _queue.run(() async {
      final value = await _storage.read(key: '$prefix$kind');
      await _checkAccount(prefix, generation);
      return SsoTokenSnapshot._(prefix, kind, generation, value);
    });
  }

  Future<void> _checkAccount(String prefix, int generation) async {
    final current = await _accountPrefix();
    if (_loggingOut || generation != _sessionGeneration || prefix != current) {
      throw const SsoLoginRequired();
    }
  }

  Future<void> checkToken(SsoTokenSnapshot token, {bool invalidate = false}) =>
      _queue.run(() async {
        final value = await _storage.read(key: token._key);
        await _checkAccount(token._prefix, token._generation);
        if (value != token.value) throw const SsoLoginRequired();
        if (invalidate) {
          await _storage.delete(key: token._key);
          await _checkAccount(token._prefix, token._generation);
        }
      });

  Future<void> _setToken(String kind, String? value) async {
    final generation = _sessionGeneration;
    final prefix = await _key('');
    await _queue.run(() async {
      await _checkAccount(prefix, generation);
      await _storage.write(key: '$prefix$kind', value: value);
    });
  }

  Future<void> saveStudyToken(String token) => _setToken('study_token', token);

  Future<void> clearStudyToken() => _setToken('study_token', null);

  Future<String?> loadCampusToken() async =>
      _storage.read(key: await _key('campus_token'));

  Future<void> clearCampusToken() => _setToken('campus_token', null);

  Future<void> _saveAuthorizedToken(
    String prefix,
    String kind,
    String token,
    String cookie,
    int generation,
  ) => _queue.run(() async {
    final current = await _storage.read(key: '${prefix}cookie');
    await _checkAccount(prefix, generation);
    if (cookie != current) throw const SsoLoginRequired();
    await _storage.write(key: '$prefix$kind', value: token);
  });

  /// Only the SSO host may receive this ticket. The browser follows each
  /// service's own redirect flow and obtains its own domain-scoped session.
  Future<String> loadWebViewCookie() async {
    final generation = _sessionGeneration;
    final key = await _key('cookie');
    final cookie = await _storage.read(key: key);
    final currentKey = await _key('cookie');
    if (_loggingOut ||
        cookie == null ||
        cookie.isEmpty ||
        generation != _sessionGeneration ||
        key != currentKey) {
      throw const SsoLoginRequired();
    }
    return cookie;
  }

  Future<bool> hasSession() async {
    final prefix = await _key('');
    final values = await Future.wait([
      for (final kind in _keys) _storage.read(key: '$prefix$kind'),
    ]);
    return values.any((value) => value != null && value.isNotEmpty);
  }

  Future<void> _deleteStored(String prefix) async {
    for (final kind in _keys) {
      await _storage.delete(key: '$prefix$kind');
    }
  }

  Future<void> removeSavedAccount(String account) =>
      _queue.run(() => _deleteStored(_prefix(account)));

  Future<void> logout({Future<void> Function()? clearAcademic}) =>
      changeAccount(() async {
        final prefix = await _accountPrefix();
        if (prefix != null) await _deleteStored(prefix);
        await clearAcademic?.call();
      });

  /// 切换时停用原生浏览器和旧请求，保留各账号独立的 SSO 授权。
  Future<void> changeAccount(Future<void> Function() commit) async {
    _sessionGeneration++;
    _loggingOut = true;
    sessionRevision.value++;
    try {
      final index = dio.interceptors.indexOf(_cookieManager);
      _cookieManager = CookieManager(CookieJar());
      dio.interceptors[index] = _cookieManager;
      await _clearWebViewCookies();
      await _queue.run(commit);
    } finally {
      _sessionGeneration++;
      _loggingOut = false;
      sessionRevision.value++;
    }
  }

  static String encrypt(String text, String base64Key) {
    final cipher = PaddedBlockCipherImpl(
      PKCS7Padding(),
      ECBBlockCipher(AESEngine()),
    );
    cipher.init(
      true,
      PaddedBlockCipherParameters<KeyParameter, Null>(
        KeyParameter(base64Decode(base64Key)),
        null,
      ),
    );
    return base64Encode(cipher.process(Uint8List.fromList(utf8.encode(text))));
  }

  static Map<String, String> csrfHeaders() {
    const alphabet =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    final key = List.generate(
      32,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
    final encoded = base64Encode(utf8.encode(key));
    final half = encoded.length ~/ 2;
    return {
      'Csrf-Key': key,
      'Csrf-Value': md5
          .convert(
            utf8.encode(
              '${encoded.substring(0, half)}$encoded${encoded.substring(half)}',
            ),
          )
          .toString(),
    };
  }

  static Set<String> _sentSessions(RequestOptions request) {
    final header = request.headers[HttpHeaders.cookieHeader];
    return {
      if (header is String)
        for (final entry in header.split(';').map((part) => part.trim()))
          if (entry.startsWith('SESSION=')) entry.substring('SESSION='.length),
    };
  }

  Future<void> login(
    String username,
    String password, {
    required SmsVerification onSmsRequired,
    bool loadStudyToken = true,
  }) async {
    if (username.trim().isEmpty || password.isEmpty) {
      throw Exception('账号密码不能为空');
    }
    final generation = ++_sessionGeneration;
    final prefix = await _key('');
    final loginUserAgent = await browserUserAgent();
    await _checkAccount(prefix, generation);
    dio.options.headers['User-Agent'] = loginUserAgent;
    final jar = _cookies;
    await jar.deleteAll();
    await _checkAccount(prefix, generation);
    final page = await dio.get<String>(loginUrl);
    await _checkAccount(prefix, generation);
    final initialSessions = <String>{
      if (_traceSms)
        for (final cookie in await jar.loadForRequest(Uri.parse(loginUrl)))
          if (cookie.name == 'SESSION') cookie.value,
    };
    if (_traceSms) {
      debugPrintSynchronously(
        '[FZU-SSO-SMS] flow=$generation login_page http=${page.statusCode} '
        'session_count=${initialSessions.length}',
      );
    }
    final document = html.parse(page.data);
    final key = document.getElementById('login-croypto')?.text.trim();
    final execution = document
        .getElementById('login-page-flowkey')
        ?.text
        .trim();
    if (key == null || key.isEmpty || execution == null || execution.isEmpty) {
      throw Exception('无法从统一认证页面提取密钥，请稍后重试');
    }
    final form = <String, String>{
      'username': username.trim(),
      'type': 'UsernamePassword',
      '_eventId': 'submit',
      'geolocation': '',
      'execution': execution,
      'captcha_code': '',
      'croypto': key,
      'password': encrypt(password, key),
      'captcha_payload': encrypt('{}', key),
    };
    Future<Response<String>> submit(Map<String, String> data) =>
        dio.post<String>(
          loginUrl,
          data: data,
          options: Options(contentType: Headers.formUrlEncodedContentType),
        );
    await _checkAccount(prefix, generation);
    var response = await submit(form);
    await _checkAccount(prefix, generation);
    final challenge = html.parse(response.data);
    final requiresSms =
        challenge.getElementById('current-login-type')?.text.trim() ==
        'smsLogin';
    if (_traceSms) {
      final sentSessions = _sentSessions(response.requestOptions);
      debugPrintSynchronously(
        '[FZU-SSO-SMS] flow=$generation password_submit '
        'http=${response.statusCode} sms_challenge=$requiresSms '
        'session_count=${sentSessions.length} '
        'session_matches_initial=${setEquals(sentSessions, initialSessions)}',
      );
    }
    if (requiresSms) {
      final phone = challenge.getElementById('phone-number')?.text.trim();
      if (phone == null || phone.isEmpty) throw Exception('未找到手机验证号码');
      final tip =
          challenge.getElementById('second-auth-tip')?.text.trim() ?? '';
      final challengeSessions = <String>{
        if (_traceSms)
          for (final cookie in await jar.loadForRequest(Uri.parse(_smsUrl)))
            if (cookie.name == 'SESSION') cookie.value,
      };
      var smsAttempt = 0;
      final code = await onSmsRequired(phone, tip, () async {
        await _checkAccount(prefix, generation);
        final timer = _traceSms ? (Stopwatch()..start()) : null;
        final attempt = _traceSms ? ++smsAttempt : 0;
        void traceResult(RequestOptions request, int? status, String outcome) {
          if (!_traceSms) return;
          final sentSessions = _sentSessions(request);
          debugPrintSynchronously(
            '[FZU-SSO-SMS] flow=$generation attempt=$attempt send_result '
            'http=$status $outcome ms=${timer!.elapsedMilliseconds} '
            'session_count=${sentSessions.length} '
            'session_matches_initial=${setEquals(sentSessions, initialSessions)} '
            'session_matches_challenge=${setEquals(sentSessions, challengeSessions)} '
            'flow_current=${generation == _sessionGeneration} '
            'ua_matches_login=${request.headers[HttpHeaders.userAgentHeader] == loginUserAgent}',
          );
        }

        final Response<String> result;
        try {
          result = await dio.post<String>(
            _smsUrl,
            data: {'businessNo': '0008', 'phone': phone},
            options: Options(
              headers: csrfHeaders(),
              contentType: Headers.jsonContentType,
              responseType: ResponseType.plain,
            ),
          );
        } on DioException catch (error) {
          traceResult(
            error.requestOptions,
            error.response?.statusCode,
            'error=${error.type.name}',
          );
          rethrow;
        }
        if (result.statusCode == 412) {
          traceResult(result.requestOptions, result.statusCode, 'rate_limited');
          throw const SsoSmsRateLimited();
        }
        final Object? payload;
        try {
          payload = jsonDecode(result.data ?? '');
        } on FormatException {
          traceResult(result.requestOptions, result.statusCode, 'invalid_json');
          throw Exception('验证码发送失败');
        }
        final data = payload is Map<String, dynamic> ? payload : null;
        final resultCode = data?['code']?.toString();
        if (_traceSms) {
          final safeCode = RegExp(r'^[0-9]{1,4}$').hasMatch(resultCode ?? '')
              ? resultCode
              : resultCode == null
              ? 'missing'
              : 'other';
          traceResult(
            result.requestOptions,
            result.statusCode,
            'code=$safeCode message_present=${data?['msg'] is String}',
          );
        }
        if (resultCode == '412') throw const SsoSmsRateLimited();
        if (result.statusCode != 200 || resultCode != '200') {
          final message = data?['msg'];
          throw Exception(
            message is String && message.trim().isNotEmpty
                ? message
                : '验证码发送失败',
          );
        }
      });
      if (code == null || code.trim().isEmpty) throw Exception('已取消手机验证');
      await _checkAccount(prefix, generation);
      final verified = await dio.post<Map<String, dynamic>>(
        'https://sso.fzu.edu.cn/api/protected/sms/checkToken',
        data: {
          'phone': phone,
          'token': code.trim(),
          'delete': 'false',
          'trustDevice': 'false',
        },
        options: Options(
          headers: csrfHeaders(),
          contentType: Headers.jsonContentType,
        ),
      );
      if (verified.data?['code'].toString() != '200') {
        throw Exception(verified.data?['msg'] ?? '验证码验证失败');
      }
      await _checkAccount(prefix, generation);
      response = await submit({
        'username': username.trim(),
        'password': code.trim(),
        'type': 'smsLogin',
        '_eventId': 'submit',
        'geolocation': '',
        'execution':
            challenge.getElementById('login-page-flowkey')?.text.trim() ??
            execution,
        'captcha_code': '',
        'trustDevice': 'false',
      });
    }
    await _checkAccount(prefix, generation);
    final cookies = await jar.loadForRequest(Uri.parse(loginUrl));
    final ticket = cookies
        .where((cookie) => cookie.name == 'SOURCEID_TGC')
        .firstOrNull;
    if (ticket == null || ticket.value.isEmpty) {
      final message = html
          .parse(response.data)
          .querySelector('.error-message, #msg')
          ?.text
          .trim();
      throw Exception(
        message?.isNotEmpty == true ? message : '登录失败，请检查统一认证账号密码或验证码',
      );
    }
    await _queue.run(() async {
      await _checkAccount(prefix, generation);
      await _storage.write(key: '${prefix}cookie', value: ticket.value);
      await _storage.delete(key: '${prefix}study_token');
      await _storage.delete(key: '${prefix}campus_token');
    });
    await _checkAccount(prefix, generation);
    if (loadStudyToken) await getStudyToken();
    sessionRevision.value++;
  }

  Future<({String prefix, String cookie})> _prepareAuthorization(
    int generation,
  ) async {
    final prefix = await _key('');
    final cookie = await _storage.read(key: '${prefix}cookie');
    await _checkAccount(prefix, generation);
    if (cookie == null || cookie.isEmpty) throw const SsoLoginRequired();
    // 绑定本次授权的 CookieJar，换号后的新容器不能收到旧票据。
    final jar = _cookies;
    await jar.deleteAll();
    await jar.saveFromResponse(Uri.parse(loginUrl), [
      Cookie('SOURCEID_TGC', cookie),
    ]);
    return (prefix: prefix, cookie: cookie);
  }

  Future<String> getCampusToken() async {
    final generation = _sessionGeneration;
    final (:prefix, :cookie) = await _prepareAuthorization(generation);
    final target = Uri.https('xcx.fzu.edu.cn', '/berserker-base/redirect', {
      'appId': '16',
      'nodeId': '15',
      'type': 'app',
    });
    final service = Uri.https(
      'xcx.fzu.edu.cn',
      '/berserker-auth/cas/login/ruiJie',
      {'targetUrl': target.toString()},
    );
    var url = Uri.parse(loginUrl)
        .replace(queryParameters: {'service': service.toString()});
    for (var hop = 0; hop < 12; hop++) {
      await _checkAccount(prefix, generation);
      if (url.scheme != 'https' ||
          !{'sso.fzu.edu.cn', 'xcx.fzu.edu.cn'}.contains(url.host)) {
        throw Exception('统一认证返回了不支持的跳转地址');
      }
      final token =
          url.queryParameters['synjones-auth'] ??
          Uri.tryParse(url.fragment)?.queryParameters['synjones-auth'];
      if (url.host == 'xcx.fzu.edu.cn' && token != null && token.isNotEmpty) {
        await _saveAuthorizedToken(
          prefix,
          'campus_token',
          token,
          cookie,
          generation,
        );
        return token;
      }
      final response = await dio.getUri<String>(
        url,
        options: Options(headers: {'User-Agent': userAgent}),
      );
      final location = response.headers.value('location');
      if (location == null || location.isEmpty) {
        if (url.host == 'sso.fzu.edu.cn') throw const SsoLoginRequired();
        throw Exception('一卡通未返回登录 token');
      }
      url = url.resolve(location);
    }
    throw Exception('一卡通登录跳转次数过多');
  }

  Future<String> getStudyToken() async {
    final generation = _sessionGeneration;
    final (:prefix, :cookie) = await _prepareAuthorization(generation);
    var url = Uri.parse(studyAuthorizeUrl);
    for (var hop = 0; hop < 12; hop++) {
      await _checkAccount(prefix, generation);
      // Never send SSO cookies to another host; CookieManager scopes them.
      if (!{'sso.fzu.edu.cn', 'aiot.fzu.edu.cn'}.contains(url.host) ||
          !{'https', 'http'}.contains(url.scheme)) {
        throw Exception('统一认证返回了不支持的跳转地址');
      }
      final token =
          url.queryParameters['token'] ??
          Uri.tryParse(url.fragment)?.queryParameters['token'];
      if (url.host == 'aiot.fzu.edu.cn' && token != null && token.isNotEmpty) {
        await _saveAuthorizedToken(
          prefix,
          'study_token',
          token,
          cookie,
          generation,
        );
        return token;
      }
      // The published OAuth callback uses HTTP; prefer TLS for the same endpoint.
      if (url.host == 'aiot.fzu.edu.cn' && url.scheme == 'http') {
        url = url.replace(scheme: 'https');
      }
      final response = await dio.getUri<String>(
        url,
        options: Options(headers: {'User-Agent': userAgent}),
      );
      final location = response.headers.value('location');
      if (location == null || location.isEmpty) {
        if (url.host == 'sso.fzu.edu.cn') throw const SsoLoginRequired();
        throw Exception('学习中心未返回登录 token');
      }
      url = url.resolve(location);
    }
    throw Exception('学习中心登录跳转次数过多');
  }
}

class SsoSmsRateLimited implements Exception {
  const SsoSmsRateLimited();

  static const retryAfter = Duration(seconds: 120);
}

class SsoLoginRequired implements Exception {
  const SsoLoginRequired();
  @override
  String toString() => '统一认证登录状态已过期，请重新登录';
}
