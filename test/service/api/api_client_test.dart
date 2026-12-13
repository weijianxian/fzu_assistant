import 'dart:async';

import '../../fixtures/reminder_channel.dart';

import 'dart:io';

import 'package:charset/charset.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 模拟教务处"会话已失效"的响应：410 + nologin 页面。
class _ExpiredSessionAdapter implements HttpClientAdapter {
  final List<String> requestedUrls = [];

  int get calls => requestedUrls.length;

  bool get requestedVerifyCode =>
      requestedUrls.any((url) => url.contains('verifycode.asp'));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestedUrls.add(options.uri.toString());
    return ResponseBody.fromString('nologin', 410);
  }

  @override
  void close({bool force = false}) {}
}

/// [_AuthInterceptor.skipExpiryKey] 的值（库内私有，这里按契约硬编码）。
const _skipExpiryKey = '_skipExpiryHandling';

/// 只在 302 的 `Location` 头里带参数、响应体为空的适配器。
/// 用于确认登录参数不依赖 body 里的 "Object moved" 链接。
class _RedirectOnlyAdapter implements HttpClientAdapter {
  _RedirectOnlyAdapter({
    this.studentIdOnPage = '20210001',
    this.failStudentInfo = false,
  });

  /// 学生信息页上 `#ContentPlaceHolder1_LB_xh` 显示的内容。
  final String studentIdOnPage;

  /// 模拟学生信息页请求抛错，验证登录不因此被阻断。
  final bool failStudentInfo;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final url = options.uri.toString();

    ResponseBody redirect(String location) => ResponseBody.fromString(
      '',
      302,
      headers: {
        'location': [location],
        'set-cookie': ['ASP.NET_SessionId=history; Path=/; HttpOnly'],
      },
    );

    if (url.contains('logincheck.asp')) {
      return redirect(
        'https://jwcjwxt2.fzu.edu.cn:81/loginchk_xs.aspx'
        '?token=t0ken&id=123&num=9',
      );
    }
    if (url.contains('SSOLogin')) {
      return ResponseBody.fromString(
        '{"code":200}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (url.contains('loginchk_xs.aspx')) {
      return redirect(
        'https://jwcjwxt2.fzu.edu.cn:81/index.aspx?id=IDENTIFIER&foo=1',
      );
    }
    if (url.contains('StudentInformation.aspx')) {
      if (failStudentInfo) {
        throw const SocketException('connection reset');
      }
      return ResponseBody.fromString(
        '<html><body><span id="ContentPlaceHolder1_LB_xh">'
        '$studentIdOnPage</span></body></html>',
        200,
        headers: {
          Headers.contentTypeHeader: ['text/html; charset=utf-8'],
        },
      );
    }
    return ResponseBody.fromString('', 404);
  }

  @override
  void close({bool force = false}) {}
}

/// Returns a transport timeout without any HTTP response.
class _TransportTimeoutAdapter implements HttpClientAdapter {
  final requestedUrls = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestedUrls.add(options.uri.toString());
    throw DioException.connectionTimeout(
      requestOptions: options,
      timeout: options.connectTimeout ?? const Duration(seconds: 10),
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Returns an ordinary non-expiry HTTP failure.
class _UnexpectedHttpAdapter implements HttpClientAdapter {
  final requestedUrls = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestedUrls.add(options.uri.toString());
    return ResponseBody.fromString(
      'temporary server failure',
      503,
      headers: {
        Headers.contentTypeHeader: ['text/html; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Expires every protected-page request, including the one post-login retry.
class _RetryStillExpiredAdapter extends _RedirectOnlyAdapter {
  final requests = <RequestOptions>[];
  int businessCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final path = options.uri.path;
    if (path.endsWith('/verifycode.asp')) {
      return ResponseBody.fromBytes(
        File('test/fixtures/captcha/c1.gif').readAsBytesSync(),
        200,
      );
    }
    if (path.endsWith('/retry-still-expired.aspx')) {
      businessCalls++;
      return ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['/error.asp?id=300'],
        },
      );
    }
    return super.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}

const _secureStorageChannel = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

class _EvaluationAdapter extends _RedirectOnlyAdapter {
  final requests = <RequestOptions>[];
  String? listRedirect;
  String? evaluationHtml;
  String submitResponse = "<script>alert('评议成功！');</script>";
  ResponseBody Function()? submitResult;
  int listStatus = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.uri.path.endsWith('/TeaList.aspx')) {
      if (listRedirect case final location?) {
        return ResponseBody.fromString(
          '',
          302,
          headers: {
            'location': [location],
          },
        );
      }
      if (evaluationHtml case final html?) {
        return ResponseBody.fromString(html, listStatus);
      }
      return ResponseBody.fromString('''
        <html><body><a href="/login.aspx">重新登录</a>
        <script>function check(info) {
          if (info === 'nologin') { alert('请重新登录'); }
        }</script>
        <a href="TeaEvaluation.aspx?id=OLD&amp;kcmc=数学&amp;jsxm=张老师">评议</a>
        </body></html>
      ''', 200);
    }
    if (options.uri.path.endsWith('/xqxk_cszt.aspx')) {
      return ResponseBody.fromString('<p>学期选课</p>', 200);
    }
    if (options.uri.path.endsWith('/TeaEvaluation.aspx') ||
        options.uri.path.endsWith('/JCEvaluation.aspx')) {
      if (options.method == 'POST') {
        return submitResult?.call() ??
            ResponseBody.fromString(submitResponse, 200);
      }
      return ResponseBody.fromString('''
        <input id="__VIEWSTATE" value="state">
        <input id="__VIEWSTATEGENERATOR" value="generator">
        <input id="__EVENTVALIDATION" value="validation">
      ''', 200);
    }
    return super.fetch(options, requestStream, cancelFuture);
  }
}

void _mockStoredCredentials() {
  final values = <String, String>{
    'fzu_username': 'mocked',
    'fzu_password': 'mocked',
  };
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_secureStorageChannel, (call) async {
        final key = call.arguments['key'] as String?;
        if (call.method == 'read') return values[key];
        if (call.method == 'write') {
          values[key!] = call.arguments['value'] as String;
        }
        if (call.method == 'delete') values.remove(key);
        return null;
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'expireCookiesForDebug clears cookies but keeps the client usable',
    () async {
      final api = ApiClient.instance;
      final uri = Uri.parse('https://jwcjwxt2.fzu.edu.cn:81/');
      await api.cookieJar.saveFromResponse(uri, [Cookie('session', 'value')]);

      expect(await api.cookieJar.loadForRequest(uri), isNotEmpty);

      await api.expireCookiesForDebug();

      expect(await api.cookieJar.loadForRequest(uri), isEmpty);
    },
  );

  group('会话失效重登', () {
    late _ExpiredSessionAdapter adapter;
    late HttpClientAdapter originalAdapter;

    setUp(() {
      mockReminderChannel();
      _mockStoredCredentials();
      // clearSession() 会清理 SharedPreferences 里的业务缓存。
      SharedPreferences.setMockInitialValues({});
      adapter = _ExpiredSessionAdapter();
      originalAdapter = ApiClient.instance.dio.httpClientAdapter;
      ApiClient.instance.dio.httpClientAdapter = adapter;
    });

    tearDown(() async {
      await ApiClient.instance.clearSession();
      ApiClient.instance.dio.httpClientAdapter = originalAdapter;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_secureStorageChannel, null);
    });

    Future<void> saveHistoricalSession() async {
      ApiClient.instance.dio.httpClientAdapter = _RedirectOnlyAdapter();
      await ApiClient.instance.login('20210001', 'secret', '12');
      await AuthStorage().saveCredentials('20210001', 'secret');
      ApiClient.instance.dio.httpClientAdapter = adapter;
      await ApiClient.instance.expireCookiesForDebug();
    }

    test('登录失败可恢复同账号历史会话，强制刷新仍读取缓存', () async {
      final api = ApiClient.instance;
      await saveHistoricalSession();
      expect(await api.relogin(), isFalse);
      expect(await api.restoreCachedSession(), isTrue);
      expect(api.usingCachedSession.value, isTrue);
      expect(api.studentId, '20210001');
      expect(api.userId, isNull);
      final calls = adapter.calls;
      SharedPreferences.setMockInitialValues({
        AccountCache('20210001').courses: '{"202601":{"courses":[]}}',
        AccountCache('20210001').exams: '{"202601":[]}',
      });
      expect(
        await CourseService().getCourses('202601', useCache: false),
        isEmpty,
      );
      expect(
        await AcademicService().getExamRooms('202601', useCache: false),
        isEmpty,
      );
      final (term, rooms) = await AcademicService()
          .getExamRoomsForPreferredTerm('202601');
      expect(term, '202601');
      expect(rooms, isEmpty);
      expect(adapter.calls, calls);
      expect(await api.refreshSession(), isFalse);
      expect(api.studentId, '20210001');
    });

    test('历史会话不允许换号恢复，登出后不能再恢复', () async {
      final api = ApiClient.instance;
      await saveHistoricalSession();
      expect(await api.restoreCachedSession(username: '20210002'), isFalse);
      await AuthStorage().saveCredentials('20210002', 'other');
      expect(await api.restoreCachedSession(), isFalse);
      await AuthStorage().saveCredentials('20210001', 'secret');
      await api.clearSession();
      expect(await api.restoreCachedSession(), isFalse);
    });

    test('重试登录成功退出缓存模式', () async {
      final api = ApiClient.instance;
      await saveHistoricalSession();
      expect(await api.restoreCachedSession(), isTrue);
      api.dio.httpClientAdapter = _RedirectOnlyAdapter();
      await api.login('20210001', 'secret', '12');
      expect(api.usingCachedSession.value, isFalse);
      expect(api.userId, 'IDENTIFIER');
    });

    test('登录取证请求不受会话过期逻辑拦截，原响应直接返回', () async {
      final response = await ApiClient.instance.dio.get<String>(
        'https://jwcjwxt2.fzu.edu.cn:82/plus/verifycode.asp',
        options: Options(
          responseType: ResponseType.plain,
          extra: const {_skipExpiryKey: true},
        ),
      );

      expect(response.statusCode, 410);
      expect(adapter.calls, 1, reason: '带跳过标记的请求不应触发重登');
    });

    test('重登过程中自身请求再次过期时不会自等待（修复前永久挂起）', () async {
      // 业务请求遇到会话失效 → 触发重登 → 重登内部的取验证码请求同样返回失效。
      // 修复前：该请求会回过头 await 自己所属的那次重登 → 死锁（超时而非报错）。
      await expectLater(
        ApiClient.instance.dio
            .get<String>(
              'https://jwcjwxt2.fzu.edu.cn:81/student/xyzk/jdpm/GPA_sheet.aspx',
              options: Options(responseType: ResponseType.plain),
            )
            .timeout(const Duration(seconds: 10)),
        throwsA(isA<DioException>()),
      );

      expect(
        adapter.requestedVerifyCode,
        isTrue,
        reason: '重登应确实跑到取验证码这一步，而不是因缺少凭据提前退出',
      );
    });

    test('会话请求的传输超时不会触发重登或重试', () async {
      final timeoutAdapter = _TransportTimeoutAdapter();
      ApiClient.instance.dio.httpClientAdapter = timeoutAdapter;

      await expectLater(
        ApiClient.instance.dio.get<String>(
          'https://jwcjwxt2.fzu.edu.cn:81/session-timeout.aspx',
          options: Options(responseType: ResponseType.plain),
        ),
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.connectionTimeout,
          ),
        ),
      );

      expect(timeoutAdapter.requestedUrls, hasLength(1));
      expect(
        timeoutAdapter.requestedUrls.any(
          (url) => url.contains('verifycode.asp'),
        ),
        isFalse,
      );
    });

    test('非会话失效的异常 HTTP 状态原样返回且不重登', () async {
      final httpAdapter = _UnexpectedHttpAdapter();
      ApiClient.instance.dio.httpClientAdapter = httpAdapter;

      final response = await ApiClient.instance.dio.get<String>(
        'https://jwcjwxt2.fzu.edu.cn:81/unexpected-status.aspx',
        options: Options(responseType: ResponseType.plain),
      );

      expect(response.statusCode, 503);
      expect(response.data, 'temporary server failure');
      expect(httpAdapter.requestedUrls, hasLength(1));
      expect(
        httpAdapter.requestedUrls.any((url) => url.contains('verifycode.asp')),
        isFalse,
      );
    });

    test('重登后的重试仍然过期时只重试一次并失败', () async {
      final retryAdapter = _RetryStillExpiredAdapter();
      final api = ApiClient.instance;
      api.dio.httpClientAdapter = retryAdapter;
      await AuthStorage().saveCredentials('20210001', 'secret');
      await api.login('20210001', 'secret', '12');
      retryAdapter.requests.clear();

      await expectLater(
        api.dio.get<String>(
          'https://jwcjwxt2.fzu.edu.cn:81/retry-still-expired.aspx',
          options: Options(responseType: ResponseType.plain),
        ),
        throwsA(isA<DioException>()),
      );

      expect(retryAdapter.businessCalls, 2);
      expect(
        retryAdapter.requests
            .where(
              (request) =>
                  request.uri.path.endsWith('/retry-still-expired.aspx'),
            )
            .length,
        2,
      );
      expect(
        retryAdapter.requests
            .where((request) => request.uri.path.endsWith('/logincheck.asp'))
            .length,
        1,
      );
      expect(
        retryAdapter.requests
            .where((request) => request.uri.path.endsWith('/verifycode.asp'))
            .length,
        1,
      );
    });

    test('重登失败后不残留 identifier（不能把学号当成 id 用）', () async {
      // 验证码识别失败 → 重登返回 false。修复前 _userId 已被写成学号，
      // 会让 AcademicService 的"未登录"守卫失效并发出 id=学号 的错误请求。
      expect(await ApiClient.instance.relogin(), isFalse);
      expect(ApiClient.instance.userId, isNull);
    });

    test('clearSession 清空 Cookie 与本地会话状态', () async {
      final api = ApiClient.instance;
      final uri = Uri.parse('https://jwcjwxt2.fzu.edu.cn:81/');
      await api.cookieJar.saveFromResponse(uri, [Cookie('session', 'value')]);
      expect(await api.cookieJar.loadForRequest(uri), isNotEmpty);

      await api.clearSession();

      expect(await api.cookieJar.loadForRequest(uri), isEmpty);
      expect(api.userId, isNull);
    });

    test('登录参数优先从 302 的 Location 头解析', () async {
      // 这个适配器的响应体是空的，body 兜底不可能命中，
      // 因此能取到 identifier 就说明走的是 Location 头。
      ApiClient.instance.dio.httpClientAdapter = _RedirectOnlyAdapter();

      await ApiClient.instance.login('20210001', 'secret', '12');

      expect(ApiClient.instance.userId, 'IDENTIFIER');
    });

    test('两类评议列表携带 id 和 bj，正常页面不触发重登', () async {
      final evaluationAdapter = _EvaluationAdapter();
      ApiClient.instance.dio.httpClientAdapter = evaluationAdapter;
      await ApiClient.instance.login('20210001', 'secret', '12');
      evaluationAdapter.requests.clear();

      for (final type in ['xqxk', 'score']) {
        final teachers = await AcademicService().getEvaluationTeachers(type);
        expect(teachers.single.courseName, '数学');
        expect(teachers.single.teacherName, '张老师');
        expect(evaluationAdapter.requests.last.uri.queryParameters, {
          'id': 'IDENTIFIER',
          'bj': type,
        });
      }
      expect(evaluationAdapter.requests, hasLength(2));
    });

    test('评议列表跳回选课页时仅发送目的地址的参数', () async {
      final adapter = _EvaluationAdapter();
      final api = ApiClient.instance;
      api.dio.httpClientAdapter = adapter;
      await api.login('20210001', 'secret', '12');
      const path = '/student/glxk/xqxk/xqxk_cszt.aspx';
      for (final location in [
        '$path?id=IDENTIFIER',
        '../glxk/xqxk/xqxk_cszt.aspx?id=IDENTIFIER&tag=a%2Bb&tag=c',
        '$path?id=other',
        path,
      ]) {
        adapter.listRedirect = location;
        adapter.requests.clear();
        expect(await AcademicService().getEvaluationTeachers('xqxk'), isEmpty);
        expect(adapter.requests, hasLength(2));
        final redirected = adapter.requests.last.uri;
        expect(redirected.path, path);
        expect(
          redirected.queryParametersAll,
          Uri.parse(location).queryParametersAll,
        );
      }
    });

    test('教材独立于教师待评列表，保留课程参数并使用打开时的会话', () async {
      final adapter = _EvaluationAdapter();
      ApiClient.instance.dio.httpClientAdapter = adapter;
      await ApiClient.instance.login('20210001', 'secret', '12');
      const textbookLinks = '''
        <a href="./JCEvaluation.aspx?id=OLD&amp;kcdm=A1&amp;kcmc=材料学&amp;kkxq=202601&amp;bj=score">开始评议</a>
        <a href="https://other.invalid/student/jscp/JCEvaluation.aspx?kcmc=其他">忽略</a>
      ''';
      for (final hasTeacher in [false, true]) {
        adapter.evaluationHtml =
            textbookLinks +
            (hasTeacher
                ? '<a href="TeaEvaluation.aspx?kcmc=数学&amp;jsxm=教师">评议教师</a>'
                : '');
        final pending = await AcademicService().getPendingEvaluations('score');
        expect(
          pending.teachers.map((teacher) => teacher.courseName),
          hasTeacher ? ['数学'] : isEmpty,
        );
        final textbook = pending.textbooks.single;
        expect(textbook.courseName, '材料学');
        expect(textbook.form.origin, 'https://jwcjwxt2.fzu.edu.cn:81');
        expect(textbook.form.path, '/student/jscp/JCEvaluation.aspx');
        expect(textbook.form.queryParameters, {
          'kcdm': 'A1',
          'kcmc': '材料学',
          'kkxq': '202601',
          'bj': 'score',
        });
      }
    });

    test('教材按官方题号发送中文选项，五项必填、建议可空', () async {
      final adapter = _EvaluationAdapter();
      ApiClient.instance.dio.httpClientAdapter = adapter;
      await ApiClient.instance.login('20210001', 'secret', '12');
      adapter.requests.clear();
      final service = AcademicService();
      final textbook = (
        courseName: '材料学',
        form: Uri(
          queryParameters: {
            'id': 'OLD',
            'kcdm': 'A1',
            'kcmc': '材料学',
            'kkxq': '202601',
            'bj': 'score',
          },
        ),
      );
      const feedback = TextbookFeedback(
        ratings: {
          TextbookDimension.overall: TextbookRating.satisfied,
          TextbookDimension.price: TextbookRating.dissatisfied,
          TextbookDimension.editing: TextbookRating.mostlySatisfied,
          TextbookDimension.suitability: TextbookRating.satisfied,
          TextbookDimension.alignment: TextbookRating.verySatisfied,
        },
      );
      expect(
        () => service.submitTextbookEvaluation(
          textbook,
          const TextbookFeedback(),
          '12',
        ),
        throwsArgumentError,
      );
      expect(adapter.requests, isEmpty);
      expect(
        await service.submitTextbookEvaluation(textbook, feedback, '12'),
        isTrue,
      );
      expect(adapter.requests.map((request) => request.method), [
        'GET',
        'POST',
      ]);
      for (final request in adapter.requests) {
        expect(request.uri.origin, 'https://jwcjwxt2.fzu.edu.cn:81');
        expect(request.uri.path, '/student/jscp/JCEvaluation.aspx');
        expect(request.uri.queryParameters, {
          ...textbook.form.queryParameters,
          'id': 'IDENTIFIER',
        });
      }
      const prefix = r'ctl00$ContentPlaceHolder1$';
      expect(adapter.requests.last.data, {
        '__VIEWSTATE': 'state',
        '__VIEWSTATEGENERATOR': 'generator',
        '__EVENTVALIDATION': 'validation',
        '${prefix}RadioButtonList1': '非常满意',
        '${prefix}RadioButtonList2': '满意',
        '${prefix}RadioButtonList3': '基本满意',
        '${prefix}RadioButtonList4': '不满意',
        '${prefix}RadioButtonList5': '满意',
        '${prefix}TB_pj': '',
        '${prefix}verifycode': '12',
        '${prefix}Button_xk': '确定',
      });
      adapter.submitResponse = "<script>alert('验证码校验错误');</script>";
      expect(
        await service.submitTextbookEvaluation(textbook, feedback, '0'),
        isFalse,
      );
    });

    test('评议 GET/POST 使用当前 id 和表单令牌，透出服务器拒绝原因', () async {
      final evaluationAdapter = _EvaluationAdapter();
      ApiClient.instance.dio.httpClientAdapter = evaluationAdapter;
      await ApiClient.instance.login('20210001', 'secret', '12');
      evaluationAdapter.requests.clear();
      final service = AcademicService();
      const params = {'id': 'OLD', 'kcmc': '数学', 'jsxm': '张老师'};

      expect(await service.submitEvaluation(params, '90', '评语', '12'), isTrue);
      for (final request in evaluationAdapter.requests) {
        expect(request.uri.queryParameters['id'], 'IDENTIFIER');
        expect(request.uri.queryParameters['kcmc'], '数学');
      }
      expect(evaluationAdapter.requests.last.data['__VIEWSTATE'], 'state');
      expect(
        evaluationAdapter.requests.last.data['__EVENTVALIDATION'],
        'validation',
      );

      evaluationAdapter.submitResponse = "<script>alert('验证码校验错误');</script>";
      expect(await service.submitEvaluation(params, '90', '评语', '12'), isFalse);
      evaluationAdapter.submitResponse = "<script>alert('评语不能少于20字');</script>";
      await expectLater(
        service.submitEvaluation(params, '90', '评语', '12'),
        throwsA(predicate((error) => error.toString().contains('评语不能少于20字'))),
      );
    });

    test('评议提交遇到过期或错误响应时只发送一次，不自动重登或报告成功', () async {
      final adapter = _EvaluationAdapter();
      final api = ApiClient.instance;
      api.dio.httpClientAdapter = adapter;
      await api.login('20210001', 'secret', '12');
      final service = AcademicService();
      for (final expired in [true, false]) {
        adapter.requests.clear();
        adapter.submitResult = () => expired
            ? ResponseBody.fromString('nologin', 410)
            : ResponseBody.fromString('<p>系统繁忙，提交失败，请稍后再试</p>', 200);
        await expectLater(
          service.submitEvaluation({}, '80', '评语', '12'),
          throwsA(expired ? isA<SessionExpiredException>() : isFormatException),
        );
        expect(adapter.requests.map((request) => request.method), [
          'GET',
          'POST',
        ]);
      }
      adapter.submitResult = () => ResponseBody.fromBytes(
        gbk.encode("<script>alert('验证码校验错误');</script>"),
        200,
      );
      expect(await service.submitEvaluation({}, '80', '评语', '12'), isFalse);
    });

    test('评议空白回执按原标签回查，仍在列表、异常页和无关跳转均不算成功', () async {
      final adapter = _EvaluationAdapter();
      ApiClient.instance.dio.httpClientAdapter = adapter;
      await ApiClient.instance.login('20210001', 'secret', '12');
      final service = AcademicService();
      final teacher = (await service.getEvaluationTeachers('xqxk')).single;
      Future<bool> submit() =>
          service.submitEvaluation(teacher.params, '80', '评语', '12');
      adapter.submitResponse = '';
      await expectLater(submit(), throwsFormatException);
      expect(adapter.requests.last.uri.queryParameters['bj'], 'xqxk');
      adapter.evaluationHtml = '<p>服务维护</p>';
      await expectLater(submit(), throwsFormatException);
      adapter.evaluationHtml = '<p>暂无待评议课程</p>';
      adapter.listStatus = 503;
      await expectLater(submit(), throwsFormatException);
      adapter.listStatus = 200;
      expect(await submit(), isTrue);
      adapter.submitResult = () => ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['/error.aspx'],
        },
      );
      await expectLater(submit(), throwsFormatException);
      adapter.submitResult = () => ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['TeaList.aspx?bj=xqxk'],
        },
      );
      adapter.evaluationHtml =
          '<a href="TeaEvaluation.aspx?kcmc=数学&amp;jsxm=另一位老师">评议</a>';
      expect(await submit(), isTrue);
    });

    test('页面上的学号与登录学号不一致时拒绝这次会话', () async {
      ApiClient.instance.dio.httpClientAdapter = _RedirectOnlyAdapter(
        studentIdOnPage: '20200000',
      );

      await expectLater(
        ApiClient.instance.login('20210001', 'secret', '12'),
        throwsA(isA<Exception>()),
      );

      expect(ApiClient.instance.userId, isNull);
    });

    test('页面取不到学号时不阻断登录', () async {
      ApiClient.instance.dio.httpClientAdapter = _RedirectOnlyAdapter(
        studentIdOnPage: '',
      );

      await ApiClient.instance.login('20210001', 'secret', '12');

      expect(ApiClient.instance.userId, 'IDENTIFIER');
    });

    test('学生信息页请求失败时不阻断登录', () async {
      ApiClient.instance.dio.httpClientAdapter = _RedirectOnlyAdapter(
        failStudentInfo: true,
      );

      await ApiClient.instance.login('20210001', 'secret', '12');

      expect(ApiClient.instance.userId, 'IDENTIFIER');
    });
  });
}
