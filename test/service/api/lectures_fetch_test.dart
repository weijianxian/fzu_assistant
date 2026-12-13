import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fixtures/lectures_fixture.dart';
import '../../fixtures/reminder_channel.dart';

/// Fails the registration write with a transport timeout after the form load.
class _LecturePostTimeoutAdapter extends LecturesFixtureAdapter {
  int postCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'POST' &&
        options.uri.path.endsWith('/jxjt_cszt.aspx')) {
      requests.add(options);
      postCalls++;
      throw DioException.connectionTimeout(
        requestOptions: options,
        timeout: options.connectTimeout ?? const Duration(seconds: 10),
      );
    }
    return super.fetch(options, requestStream, cancelFuture);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient.instance;
  late HttpClientAdapter previousAdapter;
  late LecturesFixtureAdapter adapter;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    mockReminderChannel();
    previousAdapter = api.dio.httpClientAdapter;
    adapter = LecturesFixtureAdapter();
    api.dio.httpClientAdapter = adapter;
    await api.login('20230001', 'fixture-password', '1234');
    adapter.requests.clear();
  });

  tearDown(() async {
    await api.clearSession();
    api.dio.httpClientAdapter = previousAdapter;
  });

  test(
    'GET uses the official URL, live identifier, cookie and shared parser',
    () async {
      final lectures = await AcademicService().getLectures();
      expect(lectures, hasLength(1));
      expect(lectures.single.title, '人工智能与校园生活');
      expect(lectures.single.startTime, DateTime.utc(2026, 11, 5, 11, 30));
      expect(adapter.lectureRequests, hasLength(1));
      final request = adapter.lectureRequests.single;
      expect(request.method, 'GET');
      expect(
        request.uri,
        Uri.parse(AcademicService.lecturesUrl)
            .replace(queryParameters: {'id': 'LECTURE-IDENTIFIER'}),
      );
      expect(request.queryParameters, {'id': 'LECTURE-IDENTIFIER'});
      expect(
        request.headers['cookie'],
        contains('ASP.NET_SessionId=lecture-fixture'),
      );
      expect(request.responseType, ResponseType.bytes);
    },
  );

  test('reads earned credits and attendance bands with the schedule', () async {
    adapter.lecturesHtml =
        LecturesFixtureAdapter.cancellableHtml() +
        LecturesFixtureAdapter.creditsHtml.replaceFirst(
          '请留意登记时间。',
          '请留意<br>登记时间。<script>hidden()</script>',
        );
    final schedule = await AcademicService().getLectureSchedule();
    expect(adapter.lectureRequests.single.method, 'GET');
    expect(schedule.cancellable.single, schedule.registered.single);
    final credits = schedule.credits!;
    expect(credits.earned!.single.category, '示例讲坛');
    expect(credits.earned!.single.fields, [
      ('报名次数', '5'),
      ('缺勤次数', '1'),
      ('听取次数', '4'),
      ('获得学分', '0.5'),
    ]);
    expect(credits.rules!.single.fields, [
      ('1至3次', '0'),
      ('4至7次', '0.5'),
      ('认定类型', '任意类'),
    ]);
    expect(credits.note, '请留意 登记时间。');
  });

  test('isolates incomplete credit tables and recognizes empty rows', () async {
    final service = AcademicService();
    const page =
        LecturesFixtureAdapter.registrationHtml +
        LecturesFixtureAdapter.creditsHtml;
    adapter.lecturesHtml = page.replaceFirst('<td>4至7次</td>', '');
    final schedule = await service.getLectureSchedule();
    expect(schedule.available.single.canRegister, isTrue);
    expect(schedule.credits!.earned, hasLength(1));
    expect(schedule.credits!.rules, isNull);

    const row = '<td>示例讲坛</td><td>5</td><td>1</td><td>4</td><td>0.5</td>';
    adapter.lecturesHtml = page.replaceFirst(row, '<td>示例讲坛</td>');
    final partial = await service.getLectureSchedule();
    expect(partial.credits!.earned, isNull);
    expect(partial.credits!.rules, hasLength(1));

    adapter.lecturesHtml = page.replaceFirst(row, '<td colspan="5">暂无记录</td>');
    final empty = await service.getLectureSchedule();
    expect(empty.credits!.earned, isEmpty);
    expect(empty.credits!.rules, hasLength(1));
    expect(adapter.lectureRequests.map((request) => request.method), [
      'GET',
      'GET',
      'GET',
    ]);
  });

  test('GBK fallback retains the shared authenticated request path', () async {
    adapter.encodeGbk = true;
    final lectures = await AcademicService().getLectures();
    expect(lectures.single.category, '科技');
    expect(lectures.single.title, '人工智能与校园生活');
    expect(lectures.single.speaker, '李老师');
    expect(lectures.single.location, '旗山校区图书馆报告厅');
    expect(lectures.single.attendanceStatus, '已听取');
    expect(adapter.lectureRequests, hasLength(2));
    for (final request in adapter.lectureRequests) {
      expect(request.queryParameters['id'], 'LECTURE-IDENTIFIER');
      expect(
        request.headers['cookie'],
        contains('ASP.NET_SessionId=lecture-fixture'),
      );
    }
  });

  test('logged-out calls fail before issuing a lecture request', () async {
    await api.clearSession();
    await expectLater(
      AcademicService().getLectures(),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('未登录'),
        ),
      ),
    );
    expect(adapter.lectureRequests, isEmpty);
  });

  test(
    'cache-only sessions do not send a stale identifier or empty request',
    () async {
      api.usingCachedSession.value = true;
      await expectLater(
        AcademicService().getLectures(),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('缓存模式'),
          ),
        ),
      );
      expect(adapter.lectureRequests, isEmpty);
    },
  );

  test('an authenticated empty table is a successful empty result', () async {
    adapter.lecturesHtml =
        '<table id="ContentPlaceHolder1_DataList_xxk">'
        '<tr><td colspan="7">暂无报名记录</td></tr></table>';
    expect(await AcademicService().getLectures(), isEmpty);
  });

  test('missing tables and transport failures remain failed queries', () async {
    adapter.lecturesHtml = '<html><body>暂时无法提供服务</body></html>';
    await expectLater(
      AcademicService().getLectures(),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('未找到已报名讲座表格'),
        ),
      ),
    );
    adapter.failLectureRequests = true;
    await expectLater(
      AcademicService().getLectures(),
      throwsA(isA<DioException>()),
    );
  });

  test(
    'a login form with HTTP 200 cannot be treated as no registrations',
    () async {
      adapter.lecturesHtml =
          '<form><input type="password" name="password"></form>';
      await expectLater(
        AcademicService().getLectures(),
        throwsA(isA<SessionExpiredException>()),
      );
    },
  );

  test(
    'shared session-expiry handling rejects nologin instead of parsing it',
    () async {
      adapter.lecturesHtml = 'nologin';
      await expectLater(
        AcademicService().getLectures(),
        throwsA(isA<DioException>()),
      );
      expect(adapter.lectureRequests, hasLength(1));
    },
  );

  test('a GBK session-expiry page also remains an error', () async {
    adapter.encodeGbk = true;
    adapter.lecturesHtml = '<p>请重新登录后再查询</p>';
    await expectLater(
      AcademicService().getLectures(),
      throwsA(isA<SessionExpiredException>()),
    );
    expect(adapter.lectureRequests, hasLength(2));
  });

  test(
    'registration reloads the form and submits the fresh matching button',
    () async {
      final service = AcademicService();
      adapter.lecturesHtml = LecturesFixtureAdapter.registrationHtml;
      final entry = (await service.getLectureSchedule()).available.single;
      expect(entry.canRegister, isTrue);
      expect(entry.remainingSeats, 20);
      expect(entry.registrationTime, '2026-11-01 12:00');
      final newButton = LecturesFixtureAdapter.registrationButton.replaceFirst(
        'ctl02',
        'ctl04',
      );
      adapter.lecturesHtml = adapter.lecturesHtml.replaceAll(
        LecturesFixtureAdapter.registrationButton,
        newButton,
      );
      adapter.lecturePostHtml = '<script>alert("报名成功");</script>';
      adapter.lecturesHtmlAfterPost = LecturesFixtureAdapter.registeredHtml;
      adapter.requests.clear();

      final result = await service.registerLecture(entry.lecture);

      expect(result.registered.single.title, entry.lecture.title);
      expect(adapter.lectureRequests.map((request) => request.method), [
        'GET',
        'POST',
        'GET',
      ]);
      expect(adapter.lectureRequests[1].data, {
        '__VIEWSTATE': 'fixture-state',
        '__EVENTVALIDATION': 'fixture-validation',
        '__VIEWSTATEGENERATOR': 'fixture-generator',
        newButton: '确定报名',
      });
    },
  );

  test(
    'a stale or already registered lecture does not submit a POST',
    () async {
      final service = AcademicService();
      adapter.lecturesHtml = LecturesFixtureAdapter.registrationHtml;
      final lecture =
          (await service.getLectureSchedule()).available.single.lecture;
      adapter.lecturesHtml = adapter.lecturesHtml.replaceFirst(
        'value="确定报名"',
        'value="确定报名" disabled',
      );
      await expectLater(
        service.registerLecture(lecture),
        throwsFormatException,
      );
      adapter.lecturesHtml = LecturesFixtureAdapter.registeredHtml;
      expect((await service.registerLecture(lecture)).registered, hasLength(1));
      expect(
        adapter.lectureRequests.every((request) => request.method == 'GET'),
        isTrue,
      );
    },
  );

  test(
    'does not replay expired registration or claim an unverified success',
    () async {
      final service = AcademicService();
      adapter.lecturesHtml = LecturesFixtureAdapter.registrationHtml;
      final lecture =
          (await service.getLectureSchedule()).available.single.lecture;
      adapter.lecturePostHtml = 'nologin';
      adapter.requests.clear();
      await expectLater(
        service.registerLecture(lecture),
        throwsA(isA<SessionExpiredException>()),
      );
      expect(adapter.requests.map((request) => request.method), [
        'GET',
        'POST',
      ]);
      expect(
        adapter.lectureRequests.where((request) => request.method == 'POST'),
        hasLength(1),
        reason: 'a write must never be replayed after an expiry signal',
      );
      expect(
        adapter.requests.any(
          (request) => request.uri.path.endsWith('/logincheck.asp'),
        ),
        isFalse,
        reason: 'postOnce must not trigger an automatic re-login',
      );

      adapter.lecturePostHtml = '<script>alert("名额已满");</script>';
      await expectLater(
        service.registerLecture(lecture),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            '名额已满',
          ),
        ),
      );
    },
  );

  test('a timed-out registration POST is never replayed', () async {
    final timeoutAdapter = _LecturePostTimeoutAdapter()
      ..lecturesHtml = LecturesFixtureAdapter.registrationHtml;
    api.dio.httpClientAdapter = timeoutAdapter;
    final lecture =
        (await AcademicService().getLectureSchedule()).available.single.lecture;
    timeoutAdapter.requests.clear();

    await expectLater(
      AcademicService().registerLecture(lecture),
      throwsA(
        isA<DioException>().having(
          (error) => error.type,
          'type',
          DioExceptionType.connectionTimeout,
        ),
      ),
    );

    expect(timeoutAdapter.requests.map((request) => request.method), [
      'GET',
      'POST',
    ]);
    expect(timeoutAdapter.postCalls, 1);
    expect(
      timeoutAdapter.requests.any(
        (request) => request.uri.path.endsWith('/logincheck.asp'),
      ),
      isFalse,
      reason: 'a transport failure must not trigger a write replay or re-login',
    );
  });

  test(
    'cancellation is exposed only for a unique registered same-form action',
    () async {
      final service = AcademicService();
      adapter.lecturesHtml = LecturesFixtureAdapter.cancellableHtml();
      final schedule = await service.getLectureSchedule();
      expect(schedule.registered.single.title, '人工智能与校园生活');
      expect(schedule.cancellable, hasLength(1));

      adapter.lecturesHtml = LecturesFixtureAdapter.cancellableHtml(
        action: './other.aspx',
      );
      expect((await service.getLectureSchedule()).cancellable, isEmpty);

      adapter.lecturesHtml = LecturesFixtureAdapter.cancellableHtml()
          .replaceFirst('value="取消报名"', 'value="取消"');
      expect((await service.getLectureSchedule()).cancellable, isEmpty);

      adapter.lecturesHtml = LecturesFixtureAdapter.cancellableHtml();
      adapter.lecturePostHtml = '<script>alert("取消报名成功");</script>';
      adapter.lecturesHtmlAfterPost = LecturesFixtureAdapter.registeredHtml
          .replaceAll('人工智能与校园生活', '已取消的讲座');
      adapter.requests.clear();

      final lecture = schedule.registered.single;
      final result = await service.cancelLecture(lecture);

      expect(result.registered.map((entry) => entry.title), ['已取消的讲座']);
      expect(adapter.lectureRequests.map((request) => request.method), [
        'GET',
        'POST',
        'GET',
      ]);
      expect(adapter.lectureRequests[1].data, {
        '__VIEWSTATE': 'fixture-state',
        '__EVENTVALIDATION': 'fixture-validation',
        '__VIEWSTATEGENERATOR': 'fixture-generator',
        LecturesFixtureAdapter.cancellationButton: '取消报名',
      });
    },
  );

  test('取消前后都拒绝截断的出勤记录与残留的取消按钮', () async {
    final service = AcademicService();
    final original = LecturesFixtureAdapter.cancellableHtml();
    adapter.lecturesHtml = original;
    final lecture = (await service.getLectureSchedule()).cancellable.single;
    final partial = original.replaceFirst('<td>未听取</td>', '');
    adapter.lecturesHtml = partial;
    await expectLater(service.cancelLecture(lecture), throwsFormatException);
    adapter.lecturesHtml = original.replaceFirst(
      RegExp(
        r'(<table id="ContentPlaceHolder1_DataList_xxk">).*?</table>',
        dotAll: true,
      ),
      '<table id="ContentPlaceHolder1_DataList_xxk"></table>',
    );
    await expectLater(service.cancelLecture(lecture), throwsFormatException);
    expect(adapter.lectureRequests.every((r) => r.method == 'GET'), isTrue);
    adapter.requests.clear();
    adapter.lecturesHtml = original;
    adapter.lecturePostHtml = '<script>alert("取消报名成功");</script>';
    adapter.lecturesHtmlAfterPost = partial;
    await expectLater(service.cancelLecture(lecture), throwsFormatException);
    expect(adapter.lectureRequests.map((r) => r.method), [
      'GET',
      'POST',
      'GET',
    ]);
  });

  test(
    'cancellation refuses an invalid form without submitting a POST',
    () async {
      final service = AcademicService();
      adapter.lecturesHtml = LecturesFixtureAdapter.cancellableHtml(
        action: './other.aspx',
      );
      final lecture = (await service.getLectureSchedule()).registered.single;
      adapter.requests.clear();
      await expectLater(service.cancelLecture(lecture), throwsFormatException);
      expect(adapter.lectureRequests.map((request) => request.method), ['GET']);
    },
  );
}
