import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';

class _SsoAdapter implements HttpClientAdapter {
  bool sms = false;
  int smsSendStatus = 200;
  String smsSendBody = '{"code":200}';
  bool reject = false;
  bool expire = false;
  bool foreignRedirect = false;
  Completer<void>? pause;
  Completer<void>? pauseLogin;
  final loginPaused = Completer<void>();
  final paused = Completer<void>();
  final requests = <RequestOptions>[];
  final bodies = <RequestOptions, String>{};
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (requestStream != null) {
      bodies[options] = utf8.decode(
        await requestStream.expand((part) => part).toList(),
      );
    }
    final path = options.uri.path;
    if (pause != null &&
        (path == '/oauth2.0/authorize' ||
            options.uri.queryParameters.containsKey('service'))) {
      if (!paused.isCompleted) paused.complete();
      await pause!.future;
    }
    ResponseBody response(
      String body, {
      int status = 200,
      String? location,
      String? cookie,
      bool json = false,
    }) => ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [
          json ? Headers.jsonContentType : 'text/html; charset=utf-8',
        ],
        if (location != null) 'location': [location],
        if (cookie != null) 'set-cookie': [cookie],
      },
    );
    if (path == '/login' && options.method == 'GET') {
      if (options.uri.queryParameters.containsKey('service')) {
        if (expire) return response('<form>Login required</form>');
        return response(
          '',
          status: 302,
          location: foreignRedirect ? 'https://example.com/steal' : 'https://xcx.fzu.edu.cn/berserker-auth/cas/login/ruiJie?ticket=ST-test',
        );
      }
      return response(
        '<p id="login-croypto">MDEyMzQ1Njc4OWFiY2RlZg==</p><p id="login-page-flowkey">flow1</p>',
        cookie: 'SESSION=session1; Path=/; Secure; HttpOnly',
      );
    }
    if (path == '/login' && options.method == 'POST') {
      if (pauseLogin != null) {
        loginPaused.complete();
        await pauseLogin!.future;
      }
      final body = Uri.splitQueryString(bodies[options]!);
      if (reject) return response('<div id="msg">账号或密码错误</div>');
      if (sms && body['type'] != 'smsLogin') {
        return response(
          '<p id="current-login-type">smsLogin</p><p id="phone-number">13800000000</p><p id="second-auth-tip">手机验证</p><p id="login-page-flowkey">flow2</p>',
        );
      }
      return response(
        '',
        status: 302,
        location: 'https://sso.fzu.edu.cn/',
        cookie: 'SOURCEID_TGC=fake-ticket; Path=/; Secure; HttpOnly',
      );
    }
    if (path.endsWith('/sendSmsCode')) {
      return response(smsSendBody, status: smsSendStatus, json: true);
    }
    if (path.endsWith('/checkToken')) {
      return response('{"code":200}', json: true);
    }
    if (path == '/oauth2.0/authorize') {
      if (expire) return response('<form>Login required</form>');
      return response(
        '',
        status: 302,
        location: foreignRedirect
            ? 'https://example.com/steal'
            : '/oauth2.0/continue',
        cookie: 'SESSION=oauth-session; Path=/; Secure',
      );
    }
    if (path == '/oauth2.0/continue') {
      return response(
        '',
        status: 302,
        location:
            'http://aiot.fzu.edu.cn/api/admin/sso/getIbsToken?code=fake-code',
      );
    }
    if (path == '/api/admin/sso/getIbsToken') {
      return response(
        '',
        status: 302,
        location: '/ibs/#/?token=fake-study-token&userId=123',
      );
    }
    if (path == '/berserker-auth/cas/login/ruiJie') {
      return response(
        '',
        status: 302,
        location: '/plat/pay?synjones-auth=fake-campus-token',
      );
    }
    return response('', status: 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _SsoAdapter adapter;
  late SsoService service;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await AuthStorage().saveCredentials('academic-a', 'academic-password');
    adapter = _SsoAdapter();
    service = SsoService(dio: Dio()..httpClientAdapter = adapter);
  });
  tearDown(() => service.dio.close(force: true));

  Future<void> login() => service.login(
    'sso-user',
    'password',
    onSmsRequired: (_, _, _) async => null,
  );
  for (final campus in [true, false]) {
    test(
      'logout rejects an in-flight ${campus ? 'campus' : 'study'} authorization response',
      () async {
        await login();
        adapter.pause = Completer<void>();
        final request = campus
            ? service.getCampusToken()
            : service.getStudyToken();
        final rejected = expectLater(request, throwsA(isA<SsoLoginRequired>()));
        await adapter.paused.future;
        await service.logout();
        adapter.pause!.complete();
        await rejected;
        expect(await service.loadCampusToken(), isNull);
        expect(await service.loadStudyToken(), isNull);
      },
    );
  }

  test('AES ECB PKCS7 matches independently computed .NET ciphertext', () {
    expect(
      SsoService.encrypt('password', 'MDEyMzQ1Njc4OWFiY2RlZg=='),
      'R4lDIBO/32oRLZSjtsPrGQ==',
    );
  });
  test(
    'general SSO login publishes a reusable ticket without business tokens',
    () async {
      final revision = service.sessionRevision.value;
      await service.login(
        'sso-user',
        'password',
        loadStudyToken: false,
        onSmsRequired: (_, _, _) async => null,
      );
      expect(service.sessionRevision.value, greaterThan(revision));
      expect(await service.hasSession(), isTrue);
      expect(await service.loadWebViewCookie(), 'fake-ticket');
      expect(await service.loadStudyToken(), isNull);
      expect(await service.loadCampusToken(), isNull);
      expect(adapter.requests, hasLength(2));
      expect(
        adapter.requests.every(
          (request) => request.headers['User-Agent'] == SsoService.userAgent,
        ),
        isTrue,
      );
      await service.logout();
      await expectLater(
        service.loadWebViewCookie(),
        throwsA(isA<SsoLoginRequired>()),
      );
    },
  );
  for (final logout in [true, false]) {
    test(
      'a late SSO login cannot restore a ${logout ? 'logged out' : 'different account'} session',
      () async {
        adapter.pauseLogin = Completer<void>();
        final pending = service.login(
          'sso-user',
          'password',
          loadStudyToken: false,
          onSmsRequired: (_, _, _) async => null,
        );
        final rejected = expectLater(pending, throwsA(isA<SsoLoginRequired>()));
        await adapter.loginPaused.future;
        if (logout) {
          await service.logout();
        } else {
          await AuthStorage().saveCredentials('academic-b', 'password-b');
        }
        adapter.pauseLogin!.complete();
        await rejected;
        await expectLater(
          service.loadWebViewCookie(),
          throwsA(isA<SsoLoginRequired>()),
        );
      },
    );
  }
  test('campus login skips learning center and isolates CAS cookies and account tokens', () async {
    await service.login(
      'sso-user',
      'password',
      loadStudyToken: false,
      onSmsRequired: (_, _, _) async => null,
    );
    expect(await service.loadStudyToken(), isNull);
    expect(
      adapter.requests.any((r) => r.uri.host == 'aiot.fzu.edu.cn'),
      isFalse,
    );
    expect(await service.getCampusToken(), 'fake-campus-token');
    expect(await service.loadCampusToken(), 'fake-campus-token');
    final cas = adapter.requests.firstWhere(
      (r) => r.uri.host == 'xcx.fzu.edu.cn',
    );
    expect(cas.headers['cookie'] ?? '', isNot(contains('SOURCEID_TGC')));
    final request = adapter.requests.firstWhere(
      (r) => r.uri.queryParameters.containsKey('service'),
    );
    final callback = Uri.parse(request.uri.queryParameters['service']!);
    expect(callback.path, '/berserker-auth/cas/login/ruiJie');
    expect(Uri.parse(callback.queryParameters['targetUrl']!).queryParameters, {
      'appId': '16',
      'nodeId': '15',
      'type': 'app',
    });
    await AuthStorage().saveCredentials('academic-b', 'other-password');
    expect(await service.loadCampusToken(), isNull);
    await expectLater(
      service.getCampusToken(),
      throwsA(isA<SsoLoginRequired>()),
    );
    await AuthStorage().saveCredentials('academic-a', 'academic-password');
    await service.logout();
    expect(await service.loadCampusToken(), isNull);
    await expectLater(
      service.getCampusToken(),
      throwsA(isA<SsoLoginRequired>()),
    );
  });
  test('campus CAS rejects foreign redirects before requesting them', () async {
    await login();
    adapter.foreignRedirect = true;
    await expectLater(service.getCampusToken(), throwsException);
    expect(adapter.requests.any((r) => r.uri.host == 'example.com'), isFalse);
  });
  test('CSRF header follows the reference concatenation and MD5 algorithm', () {
    final headers = SsoService.csrfHeaders();
    final key = headers['Csrf-Key']!;
    expect(key, matches(RegExp(r'^[A-Za-z0-9]{32}$')));
    final base64 = base64Encode(utf8.encode(key));
    final half = base64.length ~/ 2;
    expect(
      headers['Csrf-Value'],
      md5
          .convert(
            utf8.encode(
              '${base64.substring(0, half)}$base64${base64.substring(half)}',
            ),
          )
          .toString(),
    );
  });
  test('login encrypts password, follows relative redirects and parses fragment token', () async {
    await login();
    expect(await service.loadStudyToken(), 'fake-study-token');
    final post = adapter.requests.firstWhere((r) => r.method == 'POST');
    final data = Uri.splitQueryString(adapter.bodies[post]!);
    expect(data['password'], 'R4lDIBO/32oRLZSjtsPrGQ==');
    expect(data['execution'], 'flow1');
    expect(post.headers['cookie'], contains('SESSION=session1'));
    final callback = adapter.requests.firstWhere(
      (r) => r.uri.host == 'aiot.fzu.edu.cn',
    );
    expect(callback.headers['cookie'] ?? '', isNot(contains('SOURCEID_TGC')));
    expect(
      adapter.requests.any((r) => r.uri.fragment.contains('token')),
      isFalse,
    );
    expect(
      (await AuthStorage().loadCredentials())?.password,
      'academic-password',
    );
  });
  test(
    'SMS sends and verifies code with CSRF, then submits updated execution',
    () async {
      adapter.sms = true;
      await service.login(
        'sso-user',
        'password',
        onSmsRequired: (phone, tip, send) async {
          expect(phone, '13800000000');
          await send();
          return '123456';
        },
      );
      expect(await service.loadStudyToken(), 'fake-study-token');
      final sending = adapter.requests.singleWhere(
        (request) => request.uri.path.endsWith('/sendSmsCode'),
      );
      expect(sending.headers['cookie'], contains('SESSION=session1'));
      expect(sending.headers['Csrf-Key'], isNotEmpty);
      expect(jsonDecode(adapter.bodies[sending]!), {
        'businessNo': '0008',
        'phone': '13800000000',
      });
      final verification = adapter.requests.firstWhere(
        (r) => r.uri.path.endsWith('/checkToken'),
      );
      expect(verification.headers['Csrf-Key'], isNotEmpty);
      final lastPost = adapter.requests.lastWhere(
        (r) => r.uri.path == '/login' && r.method == 'POST',
      );
      final data = Uri.splitQueryString(adapter.bodies[lastPost]!);
      expect(data['execution'], 'flow2');
      expect(data['type'], 'smsLogin');
      expect(data['password'], '123456');
    },
  );
  for (final (status, body) in [
    (200, '{"code":412}'),
    (200, '{"code":"412","msg":"rate limited"}'),
    (412, 'Request rejected'),
  ]) {
    test('SMS rate limit at HTTP $status with $body', () async {
      adapter
        ..sms = true
        ..smsSendStatus = status
        ..smsSendBody = body;
      await expectLater(
        service.login(
          'sso-user',
          'password',
          onSmsRequired: (_, _, send) async {
            await send();
            return '123456';
          },
        ),
        throwsA(isA<SsoSmsRateLimited>()),
      );
      expect(
        adapter.requests.where(
          (request) => request.uri.path.endsWith('/sendSmsCode'),
        ),
        hasLength(1),
      );
      expect(
        adapter.requests.where(
          (request) => request.uri.path.endsWith('/checkToken'),
        ),
        isEmpty,
      );
    });
  }
  test('cancelled SMS verification does not obtain a study token', () async {
    adapter.sms = true;
    await expectLater(login(), throwsException);
    expect(await service.loadStudyToken(), isNull);
  });
  test('wrong password preserves academic credentials', () async {
    adapter.reject = true;
    await expectLater(login(), throwsException);
    expect(await service.loadStudyToken(), isNull);
    expect((await AuthStorage().loadCredentials())?.username, 'academic-a');
  });
  test(
    'stored SSO cookie renews study token and reports expired login',
    () async {
      await login();
      await service.clearStudyToken();
      expect(await service.getStudyToken(), 'fake-study-token');
      adapter.expire = true;
      await expectLater(
        service.getStudyToken(),
        throwsA(isA<SsoLoginRequired>()),
      );
    },
  );
  test('OAuth rejects foreign-host redirects', () async {
    adapter.foreignRedirect = true;
    await expectLater(login(), throwsException);
    expect(adapter.requests.any((r) => r.uri.host == 'example.com'), isFalse);
  });
  test('study token and SSO cookie are isolated by academic account and cleared on logout', () async {
    await login();
    await AuthStorage().saveCredentials('academic-b', 'other-password');
    expect(await service.loadStudyToken(), isNull);
    await expectLater(
      service.getStudyToken(),
      throwsA(isA<SsoLoginRequired>()),
    );
    await AuthStorage().saveCredentials('academic-a', 'academic-password');
    expect(await service.loadStudyToken(), 'fake-study-token');
    await service.logout();
    expect(await service.loadStudyToken(), isNull);
    await expectLater(
      service.getStudyToken(),
      throwsA(isA<SsoLoginRequired>()),
    );
  });
}
