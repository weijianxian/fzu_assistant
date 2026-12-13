import 'dart:async';
import 'dart:convert';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/service/calendar_sync_service.dart';
import 'package:fzu_assistant/service/course_reminder_service.dart';
import 'package:fzu_assistant/service/next_course_widget_service.dart';
import 'package:fzu_assistant/service/widget_sync_service.dart';
import 'package:fzu_assistant/service/captcha_solver.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';
import 'package:html/parser.dart' as html_parser;

/// One explicit login lifetime, including automatic renewals for that account.
class AcademicSessionGuard {
  AcademicSessionGuard._(this._api)
    : _generation = _api._sessionGeneration,
      account = _api.studentId,
      identifier = _api.userId;

  final ApiClient _api;
  final int _generation;
  final String? account;
  final String? identifier;
  late final cache = AccountCache(account);

  void check() {
    _api._checkGeneration(_generation);
    if (account != _api.studentId) {
      throw const SessionExpiredException();
    }
  }
}

class ApiClient {
  ApiClient._() {
    _dio = Dio(
      BaseOptions(
        extra: {_AuthInterceptor.generationKey: _sessionGeneration},
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          'Referer': 'https://jwch.fzu.edu.cn',
          'Origin': 'https://jwch.fzu.edu.cn',
          'X-Requested-With': 'XMLHttpRequest',
        },
        followRedirects: false,
        validateStatus: (_) => true,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    _cookies = CookieManager(CookieJar());
    _dio.interceptors.add(_cookies);
    _dio.interceptors.add(_AuthInterceptor(this));
  }

  static final instance = ApiClient._();

  /// 登录页的验证码和登录请求使用独立 Cookie，失败或取消不会修改当前账号。
  factory ApiClient.forLogin() => ApiClient._()..persistAcademicSession = false;

  late final Dio _dio;
  late CookieManager _cookies;
  bool _switching = false;
  Completer<bool>? _reloginCompleter;
  String? _userId;
  String? _studentId;
  int _sessionGeneration = 0;
  final usingCachedSession = ValueNotifier(false);

  /// Background refreshes use an ephemeral session so an in-flight login cannot
  /// restore credentials or cookies after the foreground account has logged out.
  bool persistAcademicSession = true;

  Dio get dio => _dio;
  CookieJar get cookieJar => _cookies.cookieJar;
  String? get userId => _userId;

  /// 稳定的登录学号，用于隔离账号的本地设置（identifier 会在重登后变化）。
  String? get studentId => _studentId;

  AcademicSessionGuard captureSession() => AcademicSessionGuard._(this);

  int _advanceSession() {
    _reloginCompleter = null;
    // Dio 创建请求时同步复制 extra，等待 Cookie 的请求也绑定发起时的账号。
    _dio.options.extra[_AuthInterceptor.generationKey] = ++_sessionGeneration;
    return _sessionGeneration;
  }

  void _checkGeneration(int generation) {
    if (_switching || generation != _sessionGeneration) {
      throw const SessionExpiredException();
    }
  }

  /// 仅供开发者工具模拟 Cookie 过期。
  ///
  /// 保留当前 identifier 和安全存储中的凭据，使下一个教务请求
  /// 收到未登录响应，从而完整验证自动重登与请求重试链路。
  Future<void> expireCookiesForDebug() => cookieJar.deleteAll();

  static const _urls = {
    'loginCheck': 'https://jwcjwxt2.fzu.edu.cn:82/logincheck.asp',
    'verifyCode': 'https://jwcjwxt2.fzu.edu.cn:82/plus/verifycode.asp',
    'ssoLogin': 'https://jwcjwxt2.fzu.edu.cn/Sfrz/SSOLogin',
    'loginCheckXs': 'https://jwcjwxt2.fzu.edu.cn:81/loginchk_xs.aspx',
    'studentInfo':
        'https://jwcjwxt2.fzu.edu.cn:81/jcxx/xsxx/StudentInformation.aspx',
  };

  // ─── 工具 ───

  String _md5_16(String s) =>
      md5.convert(utf8.encode(s)).toString().substring(8, 24);

  String _strip(String s) => s.replaceAll(RegExp(r'\s+'), '');

  /// 登录取证链路专用选项。
  ///
  /// 这些请求的职责本身就是重建会话，因此必须跳过
  /// "会话过期 → 重登 → 重试"：重登期间 [_reloginCompleter] 尚未完成，
  /// 若它们再触发 [refreshSession]，就会 await 自己所属的那次重登而永久挂起。
  static Options _loginFlowOptions({
    ResponseType responseType = ResponseType.json,
  }) => Options(
    responseType: responseType,
    extra: const {_AuthInterceptor.skipExpiryKey: true},
  );

  // ─── 登录 ───

  Future<(Uint8List, int?)> getCaptchaWithSolution() async {
    final response = await _dio.get<List<int>>(
      _urls['verifyCode']!,
      options: _loginFlowOptions(responseType: ResponseType.bytes),
    );
    final image = Uint8List.fromList(response.data!);
    return (image, CaptchaSolver.solve(image));
  }

  Future<void> login(String user, String pass, String captcha) =>
      _login(user, pass, captcha, generation: _advanceSession());

  Future<void> _login(
    String user,
    String pass,
    String captcha, {
    required int generation,
    bool automatic = false,
  }) async {
    _checkGeneration(generation);
    if (!automatic) _studentId = null;
    // 登录成功前不持有 identifier：残留的旧值会被 _refreshIdentifier
    // 当成有效 id 发出去，导致"未登录"守卫失效。
    _userId = null;

    // Step 1: loginCheck
    final checkResp = await _dio.post<List<int>>(
      _urls['loginCheck']!,
      data: {'muser': user, 'passwd': _md5_16(pass), 'Verifycode': captcha},
      options: _loginFlowOptions(responseType: ResponseType.bytes),
    );
    _checkGeneration(generation);

    if (checkResp.statusCode != 302) {
      throw Exception('登录失败');
    }

    final token = _redirectParam(checkResp, 'token');
    if (token == null) throw Exception('教务处未返回有效 Token');

    // Step 2: SSOLogin
    final ssoResp = await _dio.post(
      _urls['ssoLogin']!,
      data: {'token': token},
      options: _loginFlowOptions(),
    );
    _checkGeneration(generation);
    final ssoJson = ssoResp.data is String
        ? jsonDecode(_strip(ssoResp.data as String))
        : ssoResp.data;
    if (ssoJson['code'] != 200) {
      throw Exception('SSOLogin 失败');
    }

    // Step 3: finishLogin
    final id = _redirectParam(checkResp, 'id');
    final num = _redirectParam(checkResp, 'num');
    if (id == null || num == null) throw Exception('登录参数缺失');

    final finishUrl =
        '${_urls['loginCheckXs']}?id=$id&num=$num'
        '&ssourl=https://jwcjwxt2.fzu.edu.cn'
        '&hosturl=https://jwcjwxt2.fzu.edu.cn:81&ssologin=';

    final finishResp = await _dio.get<List<int>>(
      finishUrl,
      options: _loginFlowOptions(responseType: ResponseType.bytes),
    );
    _checkGeneration(generation);
    final userId = _redirectParam(finishResp, 'id');
    if (userId == null) throw Exception('用户 ID 获取失败');
    _userId = userId;

    await _verifySessionOwner(user, generation: generation);
    _checkGeneration(generation);
    _studentId = user;
    usingCachedSession.value = false;
    if (persistAcademicSession) {
      final session = await _sessionData();
      _checkGeneration(generation);
      await AuthStorage().saveAcademicSession(
        session,
        guard: () => _checkGeneration(generation),
      );
      _checkGeneration(generation);
    }
  }

  Future<Map<String, dynamic>> _sessionData() async {
    final cookies = await cookieJar.loadForRequest(
      Uri.parse(_urls['studentInfo']!),
    );
    return {
      'studentId': _studentId,
      'userId': _userId,
      'cookies': cookies.map((cookie) => cookie.toString()).toList(),
    };
  }

  /// 仅临时客户端可以尝试其他已保存账号。离线时只能恢复该账号本人的记录。
  Future<bool> trySavedAccount(AcademicCredentials credentials) async {
    if (identical(this, instance)) throw StateError('请先创建独立登录会话');
    final generation = _advanceSession();
    if (await _relogin(generation, credentials: credentials)) return true;
    return _restoreCachedSession(
      generation: generation,
      credentials: credentials,
    );
  }

  /// 仅恢复同一已保存账号的历史会话。旧 identifier 不用于网络请求。
  Future<bool> restoreCachedSession({String? username}) =>
      _restoreCachedSession(username: username, generation: _advanceSession());

  Future<bool> _restoreCachedSession({
    String? username,
    AcademicCredentials? credentials,
    required int generation,
  }) async {
    final auth = AuthStorage();
    final creds = credentials ?? await auth.loadCredentials();
    if (creds == null || (username != null && username != creds.username)) {
      return false;
    }
    final session = await auth.loadAcademicSession(username: creds.username);
    _checkGeneration(generation);
    if (session == null || session['studentId'] != creds.username) return false;
    try {
      final cookies = (session['cookies'] as List)
          .map((raw) => Cookie.fromSetCookieValue(raw as String))
          .toList();
      if (cookies.isEmpty || session['userId'] is! String) return false;
      final jar = cookieJar;
      await jar.deleteAll();
      _checkGeneration(generation);
      await jar.saveFromResponse(Uri.parse(_urls['studentInfo']!), cookies);
      _checkGeneration(generation);
    } on FormatException {
      return false;
    } on TypeError {
      return false;
    }
    _userId = null;
    _studentId = creds.username;
    usingCachedSession.value = true;
    return true;
  }

  /// 校验这次会话确实属于 [studentId]（防串号）。
  ///
  /// identifier 与 Cookie 绑定，两者不匹配时后续请求会读到别人的数据。
  /// jwch 的 CheckSession 同样拿 StudentInformation.aspx 上的学号做比对。
  /// 请求失败或页面结构变化导致取不到学号时不阻断登录，只做"能确认才拦"。
  Future<void> _verifySessionOwner(
    String studentId, {
    required int generation,
  }) async {
    final String? actual;
    try {
      final resp = await _dio.get<List<int>>(
        _urls['studentInfo']!,
        queryParameters: {'id': _userId},
        options: _loginFlowOptions(responseType: ResponseType.bytes),
      );
      _checkGeneration(generation);
      final doc = html_parser.parse(
        utf8.decode(resp.data ?? const [], allowMalformed: true),
      );
      actual = doc.getElementById('ContentPlaceHolder1_LB_xh')?.text.trim();
    } catch (_) {
      // 校验本身不是登录的硬门槛：拿不到学号就跳过，不把登录搞挂。
      return;
    }

    if (actual == null || actual.isEmpty || actual == studentId) return;

    _userId = null;
    throw Exception('登录会话与学号不一致，请重新登录');
  }

  /// 取 302 跳转目标里的查询参数。
  ///
  /// 教务处禁用了跟随重定向后，跳转目标既出现在 `Location` 头，也出现在
  /// ASP.NET 的 "Object moved" 页面链接里。Location 才是权威来源，
  /// body 只作兜底（jwch 也是从重定向串里取 token/id/num 的）。
  String? _redirectParam(Response<List<int>> response, String name) {
    final pattern = RegExp('$name=([^&]+)');

    final location = response.headers.value('Location');
    if (location != null) {
      final fromHeader = pattern.firstMatch(location);
      if (fromHeader != null) return _decodeParam(fromHeader.group(1));
    }

    final body = _strip(
      utf8.decode(response.data ?? const [], allowMalformed: true),
    );
    return _decodeParam(pattern.firstMatch(body)?.group(1));
  }

  /// 对跳转参数做一次 URL 解码；教务处生成的 token/id/num 都是安全字符，
  /// 即便遇到不规范的百分号编码也原样返回，不因此中断登录。
  static String? _decodeParam(String? value) {
    if (value == null) return null;
    try {
      return Uri.decodeComponent(value);
    } on FormatException {
      return value;
    }
  }

  /// 读取凭据 + 自动识别验证码 + 登录
  Future<bool> relogin() => _relogin(_advanceSession());

  Future<bool> _relogin(
    int generation, {
    bool automatic = false,
    String? account,
    AcademicCredentials? credentials,
  }) async {
    final creds = credentials ?? await AuthStorage().loadCredentials();
    _checkGeneration(generation);
    if (creds == null) return false;
    if (automatic && account != null && creds.username != account) return false;

    // identifier 只有登录成功后才存在。登录过程中保持 null，
    // 避免登录失败后把学号当成教务处 identifier 继续发请求。
    _userId = null;
    try {
      final (_, solution) = await getCaptchaWithSolution();
      _checkGeneration(generation);
      if (solution == null) return false;

      await _login(
        creds.username,
        creds.password,
        solution.toString(),
        generation: generation,
        automatic: automatic,
      );
      return true;
    } catch (_) {
      if (generation == _sessionGeneration) _userId = null;
      return false;
    } finally {
      if (generation == _sessionGeneration &&
          usingCachedSession.value &&
          _studentId == null) {
        _studentId = creds.username;
      }
    }
  }

  void _replaceCookies(CookieJar jar) {
    // 保持 Dio 实例和其他拦截器。已发送请求的响应只会写入旧 CookieJar。
    _advanceSession();
    final index = _dio.interceptors.indexOf(_cookies);
    _cookies = CookieManager(jar);
    _dio.interceptors[index] = _cookies;
  }

  Future<void> _pauseAccount() async {
    await Future.wait([
      AcademicChangesService.instance.clear(keepHistory: true),
      WidgetSyncService.instance.cancel(),
      CourseReminderService.instance.cancel(),
      NextCourseWidgetService.instance.clear(),
    ]);
  }

  Future<void> activateLogin(
    ApiClient candidate,
    AcademicCredentials credentials,
    AuthStorage auth, {
    required String? previous,
  }) async {
    if (identical(candidate, this) ||
        candidate.studentId != credentials.username ||
        (candidate.userId == null && !candidate.usingCachedSession.value)) {
      throw StateError('登录会话与账号不一致');
    }
    final guard = candidate.captureSession();
    final session = candidate.usingCachedSession.value
        ? null
        : await candidate._sessionData();
    guard.check();
    _switching = true;
    try {
      // 先提交凭据，存储失败时原账号的课表、动态和提醒仍然有效。
      await auth.saveCredentials(
        credentials.username,
        credentials.password,
        session: session,
      );
      if (previous != null) {
        await _pauseAccount();
        if (previous != credentials.username) {
          await CalendarSyncService.instance.disconnect();
        }
      }
      _replaceCookies(candidate.cookieJar);
      _userId = candidate.userId;
      _studentId = credentials.username;
      usingCachedSession.value = candidate.usingCachedSession.value;
    } finally {
      _switching = false;
    }
  }

  /// 退出登录只清除当前账号的本地缓存。
  Future<void> clearSession() async {
    _switching = true;
    try {
      final auth = AuthStorage();
      final account = _studentId ?? (await auth.loadCredentials())?.username;
      await _pauseAccount();
      await CalendarSyncService.instance.disconnect();
      await auth.clearAcademicSession(username: account);
      await AccountCache(account).clear();
      _replaceCookies(CookieJar());
      _studentId = null;
      _userId = null;
      usingCachedSession.value = false;
    } finally {
      _switching = false;
    }
  }

  // ─── 供拦截器调用 ───

  /// 同一时刻只执行一次重登，并让并发请求共用结果。
  Future<bool> refreshSession() async {
    if (_switching) return false;
    final pending = _reloginCompleter;
    if (pending != null) return pending.future;

    final completer = Completer<bool>();
    final generation = _sessionGeneration;
    final account = _studentId;
    _reloginCompleter = completer;
    try {
      final ok = await _relogin(generation, automatic: true, account: account);
      _checkGeneration(generation);
      if (!ok) {
        await _restoreCachedSession(username: account, generation: generation);
      }
      completer.complete(ok);
      return ok;
    } catch (_) {
      completer.complete(false);
      return false;
    } finally {
      if (identical(_reloginCompleter, completer)) {
        _reloginCompleter = null;
      }
    }
  }

  Future<Response<T>> retry<T>(RequestOptions options) {
    // Identifier 会在重登后变更，不能原样重放旧 id。
    _refreshIdentifier(options);
    options.extra = {
      ...options.extra,
      _AuthInterceptor.sessionRetriedKey: true,
    };
    return _dio.fetch(options);
  }

  Future<Response<T>> postOnce<T>(
    String url, {
    required AcademicSessionGuard session,
    required Map<String, String> data,
    Map<String, String> queryParameters = const {},
  }) {
    session.check();
    final identifier = session.identifier;
    if (identifier == null || identifier != _userId) {
      throw const SessionExpiredException();
    }
    return _dio.post<T>(
      url,
      queryParameters: {...queryParameters, 'id': identifier},
      data: data,
      options: Options(
        responseType: ResponseType.bytes,
        extra: {
          _AuthInterceptor.skipExpiryKey: true,
          _AuthInterceptor._guardKey: session,
          _AuthInterceptor._expectedIdentifierKey: identifier,
        },
      ),
    );
  }

  void _refreshIdentifier(RequestOptions options) {
    if (options.queryParameters.containsKey('id') && _userId != null) {
      options.queryParameters = {...options.queryParameters, 'id': _userId};
    }
  }
}

/// 检测 session 过期 → 自动重登 → 最多重试一次请求。
class _AuthInterceptor extends Interceptor {
  static const generationKey = '_academicGeneration';
  static const sessionRetriedKey = '_sessionRetried';

  /// 标记"正在重建会话"的请求（登录取证链路），使其跳过过期重登处理。
  static const skipExpiryKey = '_skipExpiryHandling';
  static const _guardKey = '_academicSessionGuard';
  static const _expectedIdentifierKey = '_expectedAcademicIdentifier';

  final ApiClient _api;
  _AuthInterceptor(this._api);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_needsSessionRetry(options)) {
      options.extra.putIfAbsent(_guardKey, _api.captureSession);
    }
    try {
      final generation = options.extra[generationKey] as int?;
      if (generation != null) _api._checkGeneration(generation);
      (options.extra[_guardKey] as AcademicSessionGuard?)?.check();
      final identifier = options.extra[_expectedIdentifierKey];
      if (identifier != null && identifier != _api.userId) {
        throw const SessionExpiredException();
      }
    } on SessionExpiredException catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
      return;
    }
    // 业务层可能在重登前已经构造了参数，发送前统一刷新 id。
    _api._refreshIdentifier(options);
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    try {
      (response.requestOptions.extra[_guardKey] as AcademicSessionGuard?)
          ?.check();
    } on SessionExpiredException catch (error) {
      handler.reject(
        DioException(requestOptions: response.requestOptions, error: error),
      );
      return;
    }
    if (!_needsSessionRetry(response.requestOptions) || !_isNologin(response)) {
      handler.next(response);
      return;
    }
    if (response.requestOptions.extra[sessionRetriedKey] == true) {
      handler.reject(_expiredError(response.requestOptions));
      return;
    }
    _handleExpired(response.requestOptions, handler.resolve, handler.reject);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    try {
      (err.requestOptions.extra[_guardKey] as AcademicSessionGuard?)?.check();
    } on SessionExpiredException catch (error) {
      handler.next(
        DioException(requestOptions: err.requestOptions, error: error),
      );
      return;
    }
    if (err.error is! SessionExpiredException ||
        !_needsSessionRetry(err.requestOptions)) {
      handler.next(err);
      return;
    }
    if (err.requestOptions.extra[sessionRetriedKey] == true) {
      handler.next(err);
      return;
    }
    _handleExpired(err.requestOptions, handler.resolve, handler.reject);
  }

  /// 登录链路的请求自带跳过标记：它们正在重建会话，
  /// 不能再回头 await 自己所属的那次重登。
  static bool _needsSessionRetry(RequestOptions options) =>
      options.extra[skipExpiryKey] != true;

  bool _isNologin(Response response) {
    try {
      if (SessionExpiryDetector.isRedirect(
        response.statusCode,
        response.headers.value('Location'),
      )) {
        return true;
      }
      return SessionExpiryDetector.isPayload(response.data);
    } catch (_) {}
    return false;
  }

  Future<void> _handleExpired(
    RequestOptions options,
    void Function(Response) resolve,
    void Function(DioException) reject,
  ) async {
    try {
      final guard = options.extra[_guardKey] as AcademicSessionGuard?;
      guard?.check();
      final ok = await _api.refreshSession();
      guard?.check();
      if (ok) {
        resolve(await _api.retry(options));
      } else {
        reject(_expiredError(options));
      }
    } catch (_) {
      reject(_expiredError(options));
    }
  }

  DioException _expiredError(RequestOptions options) => DioException(
    requestOptions: options,
    type: DioExceptionType.unknown,
    error: 'Session expired and re-login failed',
  );
}
