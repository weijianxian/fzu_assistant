import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/service/account_service.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures/lectures_fixture.dart';
import '../fixtures/reminder_channel.dart';

class _WriteFailure extends AuthStorage {
  @override
  Future<void> saveCredentials(
    String username,
    String password, {
    Map<String, dynamic>? session,
  }) async {
    throw StateError('storage unavailable');
  }
}

class _Login extends LecturesFixtureAdapter {
  _Login(this.student);
  final String student;
  bool offline = false;
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (path.endsWith('/held')) {
      started.complete();
      await release.future;
      return ResponseBody.fromString(
        'old',
        200,
        headers: {
          'set-cookie': ['ASP.NET_SessionId=stale; Path=/; HttpOnly'],
        },
      );
    }
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (path.endsWith('/verifycode.asp')) {
      return ResponseBody.fromBytes(
        File('test/fixtures/captcha/c1.gif').readAsBytesSync(),
        200,
      );
    }
    if (path.endsWith('/StudentInformation.aspx')) {
      return htmlResponse(
        '<span id="ContentPlaceHolder1_LB_xh">$student</span>',
      );
    }
    if (path.endsWith('/loginchk_xs.aspx')) {
      return ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['/index.aspx?id=session-$student'],
          'set-cookie': ['ASP.NET_SessionId=owner-$student; Path=/; HttpOnly'],
        },
      );
    }
    return super.fetch(options, requestStream, cancelFuture);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final auth = AuthStorage();
  final api = ApiClient.instance;
  final a = AccountCache('A');
  final b = AccountCache('B');
  late AccountService service;
  late SsoService sso;
  late _Login adapter;
  late HttpClientAdapter original;
  var webClears = 0;
  final uri = Uri.parse('https://jwcjwxt2.fzu.edu.cn:81/held');

  ApiClient candidate() =>
      ApiClient.forLogin()..dio.httpClientAdapter = adapter;

  Future<void> login(String name) async {
    final client = candidate();
    try {
      await service.login(
        client,
        username: name,
        password: 'pw-$name',
        captcha: '12',
        adding: true,
      );
    } finally {
      client.dio.close(force: true);
    }
  }

  Future<void> cacheCourse(AccountCache keys, String name) =>
      CacheHelper.saveForKey(keys.courses, '202601', {
        'courses': [
          {'name': name},
        ],
      });

  setUp(() async {
    mockReminderChannel();
    FlutterSecureStorage.setMockInitialValues({
      for (final owner in ['A', 'B'])
        for (final kind in ['cookie', 'campus_token', 'study_token'])
          'fzu_sso_${owner}_$kind': '$owner-$kind',
    });
    SharedPreferences.setMockInitialValues({});
    webClears = 0;
    sso = SsoService(
      clearWebViewCookies: () async {
        webClears++;
      },
    );
    service = AccountService(sso: sso, createLoginClient: candidate);
    original = api.dio.httpClientAdapter;
    adapter = _Login('A');
    api.dio.httpClientAdapter = adapter;
    await login('A');
    await cacheCourse(a, 'A-course');
  });
  tearDown(() async {
    await api.clearSession();
    api.dio.httpClientAdapter = original;
    sso.dio.close(force: true);
  });

  test('添加失败或账号不符时保留原账号、会话和课表', () async {
    final guard = api.captureSession();
    await expectLater(login('B'), throwsException);
    guard.check();
    expect(api.studentId, 'A');
    expect(api.userId, 'session-A');
    expect(await auth.savedAccounts(), ['A']);
    expect(await sso.loadStudyToken(), 'A-study_token');
    expect(webClears, 0);
    expect(
      (await CourseService().getCourses('202601')).single.name,
      'A-course',
    );
    expect(await CacheHelper.loadMap(b.courses), isEmpty);
  });

  test('凭据保存失败时保持原账号及其动态，允许重试添加', () async {
    final changes = AcademicChangesService.instance;
    final courses = await CourseService().getCourses('202601');
    await changes.observeCourses(changes.begin('A'), '202601', []);
    await changes.observeCourses(changes.begin('A'), '202601', courses);
    final guard = api.captureSession();
    adapter = _Login('B');
    service = AccountService(auth: _WriteFailure(), sso: sso);
    await expectLater(login('B'), throwsStateError);
    guard.check();
    expect(changes.unreadCount('A'), 1);
    expect(api.userId, 'session-A');
    expect((await api.cookieJar.loadForRequest(uri)).single.value, 'owner-A');
    expect(await auth.savedAccounts(), ['A']);
    expect(await sso.loadStudyToken(), 'A-study_token');
    service = AccountService(sso: sso, createLoginClient: candidate);
    await login('B');
    expect(await auth.savedAccounts(), ['A', 'B']);
  });

  test('在拦截器中等待的请求不能带上新账号的 identifier 发送', () async {
    final ready = Completer<void>();
    final resume = Completer<void>();
    final hold = InterceptorsWrapper(
      onRequest: (options, handler) async {
        ready.complete();
        await resume.future;
        handler.next(options);
      },
    );
    api.dio.interceptors.insert(0, hold);
    addTearDown(() => api.dio.interceptors.remove(hold));
    final response = expectLater(
      api.dio.getUri<String>(uri.replace(queryParameters: {'id': api.userId})),
      throwsA(isA<DioException>()),
    );
    await ready.future;
    final prior = adapter;
    adapter = _Login('B');
    await login('B');
    prior.release.complete();
    resume.complete();
    await response;
    expect(prior.started.isCompleted, isFalse);
  });

  test('保存的账号没有可用离线会话时回到手动登录，原账号仍可使用', () async {
    adapter = _Login('B');
    await login('B');
    await auth.clearAcademicSession(username: 'A');
    final guard = api.captureSession();
    adapter.offline = true;
    expect(await service.switchTo('A'), isFalse);
    guard.check();
    expect((await auth.loadCredentials())?.username, 'B');
    expect(api.userId, 'session-B');
    expect(await sso.loadStudyToken(), 'B-study_token');
  });

  test('切换隔离迟到的 Set-Cookie、教务响应和 SSO 令牌，离线切回只读原课表', () async {
    final token = await sso.captureCampusToken();
    final old = api.captureSession();
    final lateResponse = expectLater(
      api.dio.getUri<String>(uri),
      throwsA(isA<DioException>()),
    );
    await adapter.started.future;
    final held = adapter;
    adapter = _Login('B');
    await login('B');
    held.release.complete();
    await lateResponse;
    expect(old.check, throwsA(isA<SessionExpiredException>()));
    expect((await api.cookieJar.loadForRequest(uri)).single.value, 'owner-B');
    expect(await sso.loadCampusToken(), 'B-campus_token');
    await expectLater(
      sso.checkToken(token, invalidate: true),
      throwsA(isA<SsoLoginRequired>()),
    );
    expect((await auth.loadCredentials())?.username, 'B');
    expect(await CacheHelper.loadMap(b.courses), isEmpty);
    await cacheCourse(b, 'B-course');
    adapter.offline = true;
    expect(await service.switchTo('A'), isTrue);
    expect(api.studentId, 'A');
    expect(api.userId, isNull);
    expect(api.usingCachedSession.value, isTrue);
    expect(
      (await CourseService().getCourses('202601')).single.name,
      'A-course',
    );
    expect((await api.cookieJar.loadForRequest(uri)).single.value, 'owner-A');
    expect(await sso.loadWebViewCookie(), 'A-cookie');
    expect(await sso.loadCampusToken(), 'A-campus_token');
    expect(webClears, 2);
    await expectLater(sso.checkToken(token), throwsA(isA<SsoLoginRequired>()));
    adapter = _Login('B');
    expect(await service.switchTo('B'), isTrue);
    expect(api.userId, 'session-B');
    expect(api.usingCachedSession.value, isFalse);
    expect(
      (await CourseService().getCourses('202601')).single.name,
      'B-course',
    );
  });

  test('移除非当前账号清掉对应凭据、SSO 和缓存，保留活动会话', () async {
    adapter = _Login('B');
    await login('B');
    await cacheCourse(b, 'B-course');
    final guard = api.captureSession();
    await service.removeAccount('A');
    await service.removeAccount('A');
    guard.check();
    expect(await auth.savedAccounts(), ['B']);
    expect(await auth.loadAcademicSession(username: 'A'), isNull);
    expect(await CacheHelper.loadMap(a.courses), isEmpty);
    expect(await CacheHelper.loadMap(b.courses), isNotEmpty);
    expect(await sso.loadStudyToken(), 'B-study_token');
    final records = await const FlutterSecureStorage().readAll();
    expect(records.keys.where((key) => key.startsWith('fzu_sso_A_')), isEmpty);
    await expectLater(service.removeAccount('B'), throwsStateError);
  });

  test('当前账号退出后从登录页恢复另一个账号，学业动态和缓存独立保留', () async {
    final changes = AcademicChangesService.instance;
    await changes.observeCourses(changes.begin('A'), '202601', []);
    await changes.observeCourses(
      changes.begin('A'),
      '202601',
      await CourseService().getCourses('202601'),
    );
    expect(changes.unreadCount('A'), 1);
    adapter = _Login('B');
    await login('B');
    expect(changes.value, isEmpty);
    await cacheCourse(b, 'B-course');
    await service.logoutAcademic();
    expect(await auth.loadCredentials(), isNull);
    expect(await auth.savedAccounts(), ['A']);
    expect(await CacheHelper.loadMap(b.courses), isEmpty);
    expect(api.studentId, isNull);
    adapter.offline = true;
    expect(await service.switchTo('A'), isTrue);
    await changes.load('A');
    expect(changes.unreadCount('A'), 1);
    expect(await sso.loadStudyToken(), 'A-study_token');
  });
}
