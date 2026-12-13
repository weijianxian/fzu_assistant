import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/common/utils/course_sessions.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fixtures/lectures_fixture.dart';
import '../../fixtures/reminder_channel.dart';

class ExamAdapter extends LecturesFixtureAdapter {
  bool fail = false;
  String page = '''
    <table id="ContentPlaceHolder1_DataList_xxk">
      <tr><td colspan="12">选课结果</td></tr>
      <tr><td>类别</td><td>课程名称</td><td colspan="10">其他</td></tr>
      <tr style="background:white">
        <td>必修</td><td>高等数学</td><td></td><td></td><td><span>3</span></td>
        <td>必修</td><td>考试</td><td>李老师</td><td></td>
        <td>2026年11月6日14:00-16:00旗山 数计3-404</td><td></td><td></td>
      </tr>
    </table>
  ''';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!options.uri.path.endsWith('/xkjg_list.aspx')) {
      return super.fetch(options, requestStream, cancelFuture);
    }
    requests.add(options);
    if (fail) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'fixture failure',
      );
    }
    if (options.method == 'GET') {
      return htmlResponse('''
        <input id="__VIEWSTATE" name="__VIEWSTATE" value="fresh-view" />
        <input id="__EVENTVALIDATION" name="__EVENTVALIDATION" value="fresh-validation" />
        <select id="ContentPlaceHolder1_DDL_xnxq">
          <option value="202601">2026秋</option>
        </select>
      ''');
    }
    return htmlResponse(page);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient.instance;
  late HttpClientAdapter previousAdapter;
  late ExamAdapter adapter;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    mockReminderChannel();
    previousAdapter = api.dio.httpClientAdapter;
    adapter = ExamAdapter();
    api.dio.httpClientAdapter = adapter;
    await api.login('20230001', 'fixture-password', '1234');
    adapter.requests.clear();
  });
  tearDown(() async {
    await api.clearSession();
    api.dio.httpClientAdapter = previousAdapter;
  });

  test('考场仅请求选课页面，复用当前表单令牌、identifier 和 Cookie', () async {
    final service = AcademicService();
    final (term, exams) = await service.getExamRoomsForPreferredTerm(
      '202601',
      useCache: false,
    );
    expect(term, '202601');
    expect(exams.single.courseName, '高等数学');
    expect(exams.single.location, '旗山 数计3-404');
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.map((r) => r.method), ['GET', 'POST']);
    for (final request in adapter.requests) {
      expect(request.uri.path, endsWith('/wdxk/xkjg_list.aspx'));
      expect(request.queryParameters['id'], 'LECTURE-IDENTIFIER');
      expect(request.headers['cookie'], contains('lecture-fixture'));
    }
    final form = adapter.requests.last.data as Map;
    expect(form['__VIEWSTATE'], 'fresh-view');
    expect(form['__EVENTVALIDATION'], 'fresh-validation');
    expect(form['ctl00\$ContentPlaceHolder1\$DDL_xnxq'], '202601');

    adapter.fail = true;
    await expectLater(
      service.getExamRooms('202601', useCache: false),
      throwsA(isA<Exception>()),
    );
    api.usingCachedSession.value = true;
    expect(
      (await service.getExamRooms('202601')).single.location,
      exams.single.location,
    );
  });

  test('前台读无样式课程，拒绝残缺记录并持久化有效的空课表', () async {
    final service = CourseService();
    const term = '202601';
    final original = adapter.page;
    adapter.page = original.replaceAll(' style="background:white"', '');
    expect(
      (await service.getCourses(term, useCache: false)).single.name,
      '高等数学',
    );
    final saved = await CacheHelper.loadMap(AccountCache('20230001').courses);
    for (final invalid in [
      original.replaceFirst('<td></td><td></td>', '<td></td>'),
      original.replaceFirst('课程名称', '异常'),
      original.replaceFirst('高等数学', ''),
    ]) {
      adapter.page = invalid;
      await expectLater(
        service.getCourses(term, useCache: false),
        throwsStateError,
      );
      expect(
        await CacheHelper.loadMap(AccountCache('20230001').courses),
        saved,
      );
    }
    adapter.page = original.replaceFirst(
      RegExp('<tr style=.*?</tr>', dotAll: true),
      '',
    );
    expect(await service.getCourses(term, useCache: false), isEmpty);
    adapter.fail = true;
    expect(await service.getCourses(term), isEmpty);
    final cache = await CacheHelper.loadMap(AccountCache('20230001').courses);
    expect(cache[term]['updatedAt'], isA<int>());
  });

  test('连续排课附带说明或地点时，首页刷新和缓存均覆盖周末并止于结束日', () async {
    adapter.page = adapter.page
        .replaceFirst('高等数学', '课程设计')
        .replaceFirst(
          '<td>李老师</td><td></td>',
          '<td>李老师</td><td>'
              '13周  星期1  -  14周  星期5&nbsp;教学楼  实验中心<br>'
              '15周  星期1  -  17周  星期5&nbsp;具体安排详见指导书<br>   </td>',
        );
    final academic = AcademicService();
    final service = CourseService();
    for (final useCache in [false, true]) {
      final schedule = await academic.getSchedule(
        service,
        '202601',
        useCache: useCache,
        west2AdjustmentsEnabled: false,
      );
      expect(schedule.fromCache, useCache);
      List<CourseSession> sessions(int week, int weekday) =>
          CourseSessions.forDay(
            courses: schedule.courses,
            week: week,
            weekday: weekday,
            autoAdjust: true,
          );

      expect(sessions(14, 5).single.location, '教学楼 实验中心');
      expect(sessions(14, 6), isEmpty);
      final sunday = sessions(15, 7).single;
      expect(sunday.course.name, '课程设计');
      expect((sunday.startClass, sunday.endClass), (1, 8));
      expect(sunday.location, '具体安排详见指导书');
      expect(sessions(17, 5), hasLength(1));
      expect(sessions(17, 6), isEmpty);
    }
  });

  test('周次、连续排课和调课兼容不同连接符，保留地点原文', () async {
    final service = CourseService();
    adapter.page = adapter.page
        .replaceFirst(
          '<td>李老师</td><td></td>',
          '<td>李老师</td><td>1–18 星期1：1 － 2节 东1–101<br>'
              '15周 星期1 — 17周 星期5 指导书</td>',
        )
        .replaceFirst(
          RegExp(r'<td></td><td></td>\s*</tr>'),
          '<td></td><td>4周 星期1:1–2节 调至 5周 星期2:3～4节 西1</td></tr>',
        );
    for (final useCache in [false, true]) {
      final course = (await service.getCourses(
        '202601',
        useCache: useCache,
      )).single;
      expect(course.scheduleRules, hasLength(8));
      final first = course.scheduleRules.first;
      expect(
        (first.startWeek, first.endWeek, first.location),
        (1, 18, '东1–101'),
      );
      expect(course.adjustRules.single.newEndClass, 4);
    }
  });

  test('回显学期不符或排课缺行时，前台、夜间与考场均拒绝覆盖已保存的数据', () async {
    const term = '202601';
    final service = CourseService();
    final academic = AcademicService();
    final cache = api.captureSession().cache;
    final keys = [cache.courses, cache.exams, cache.changes];
    final original = adapter.page.replaceFirst(
      '<td>李老师</td><td></td>',
      '<td>李老师</td><td>1-18 星期1:1-2节 东1</td>',
    );
    const selector =
        '<select id="ContentPlaceHolder1_DDL_xnxq">'
        '<option value="202601" selected>秋季</option>'
        '<option value="202502">春季</option></select>';
    adapter.page = '$selector$original';
    Future<void> refresh() => academic.getSchedule(
      service,
      term,
      useCache: false,
      west2AdjustmentsEnabled: false,
    );
    await refresh();
    final saved = await CacheHelper.loadMaps(keys);
    for (final invalid in [
      selector
              .replaceFirst(' selected', '')
              .replaceFirst('202502"', '202502" selected') +
          original,
      original.replaceFirst('1-18 星期1:1-2节 东1', '未知排课'),
      original.replaceFirst('东1</td>', '东1<br>未知排课</td>'),
    ]) {
      adapter.page = invalid.replaceFirst('高等数学', '无效课程');
      await expectLater(refresh(), throwsStateError);
      await expectLater(
        service.getCourses(term, useCache: false, persistCache: false),
        throwsStateError,
      );
      await expectLater(
        academic.getExamRooms(term, useCache: false),
        throwsStateError,
      );
      expect(await CacheHelper.loadMaps(keys), saved);
    }
  });

  test('缺失有效课表报错，不把上次考场缓存清空', () async {
    final service = AcademicService();
    await service.getExamRooms('202601', useCache: false);
    adapter.page = '<html>unexpected response</html>';
    await expectLater(
      service.getExamRooms('202601', useCache: false),
      throwsStateError,
    );
    api.usingCachedSession.value = true;
    final exams = await service.getExamRooms('202601');
    expect(exams.single.courseName, '高等数学');
  });

  test('夜间课表更新后离线首页与考场都使用较新的考试时间，空学期也能覆盖旧安排', () async {
    final service = AcademicService();
    const term = '202601';
    final initial = await service.getExamRooms(term, useCache: false);
    expect(initial.single.time, '14:00-16:00');
    final history = AcademicChangesService.instance.value;
    api.usingCachedSession.value = true;
    adapter.requests.clear();
    final next = Course.fromJson({
      'name': '高等数学',
      'rawExamTime': '2026年11月6日15:00-17:00旗山 西2-102',
    });
    Future<void> sync(List<Course> courses) =>
        CacheHelper.saveForKey(AccountCache('20230001').courses, term, {
          'updatedAt': DateTime.now().millisecondsSinceEpoch + 60000,
          'courses': courses.map((course) => course.toJson()).toList(),
        });
    await sync([next]);
    final home = await service.getSchedule(
      CourseService(),
      term,
      useCache: true,
      west2AdjustmentsEnabled: false,
    );
    expect(home.exams.single.time, '15:00-17:00');
    expect((await service.getExamRooms(term)).single.time, '15:00-17:00');
    final (selected, rooms) = await service.getExamRoomsForPreferredTerm('');
    expect(selected, term);
    expect(rooms.single.location, '旗山 西2-102');
    await sync([]);
    expect(await service.getExamRooms(term), isEmpty);
    expect(adapter.requests, isEmpty);
    expect(AcademicChangesService.instance.value, history);
  });

  test('仅有课表的学期也能离线选择，独立考场刷新后按较新的考场缓存显示', () async {
    const term = '202601';
    final service = AcademicService();
    await CacheHelper.saveForKey(AccountCache('20230001').courses, term, {
      'updatedAt': 1,
      'courses': [
        {'name': '高等数学', 'rawExamTime': '2026年11月6日08:00-10:00旗山'},
      ],
    });
    await CacheHelper.saveForKey(AccountCache('20230001').exams, '202502', [
      {'courseName': '旧版考场', 'time': '12:00-13:00'},
    ]);
    api.usingCachedSession.value = true;
    final (selected, exams) = await service.getExamRoomsForPreferredTerm('');
    expect(selected, term);
    expect(service.cachedExamTerms, ['202601', '202502']);
    expect(exams.single.time, '08:00-10:00');
    expect((await service.getExamRooms('202502')).single.courseName, '旧版考场');
    expect(adapter.requests, isEmpty);
    api.usingCachedSession.value = false;
    await service.getExamRooms(term, useCache: false);
    api.usingCachedSession.value = true;
    final home = await service.getSchedule(
      CourseService(),
      term,
      useCache: true,
      west2AdjustmentsEnabled: false,
    );
    expect(home.exams.single.time, '14:00-16:00');
  });

  test('一份缓存行损坏时仍可离线读取另一份有效数据', () async {
    const term = '202601';
    final service = AcademicService();
    api.usingCachedSession.value = true;
    await CacheHelper.saveForKey(AccountCache('20230001').courses, term, {
      'courses': [null],
    });
    await CacheHelper.saveForKey(AccountCache('20230001').exams, term, [
      {'courseName': '旧版考试'},
    ]);
    expect((await service.getExamRooms(term)).single.courseName, '旧版考试');
    await CacheHelper.saveForKey(AccountCache('20230001').courses, term, {
      'courses': [
        {'name': '课表中的考试', 'rawExamTime': '2026年11月6日15:00-17:00'},
      ],
    });
    await CacheHelper.saveForKey(AccountCache('20230001').exams, term, {
      'rooms': [null],
      'updatedAt': 1,
    });
    expect((await service.getExamRooms(term)).single.courseName, '课表中的考试');
    expect(adapter.requests, isEmpty);
  });

  test('首页等待调休时考场先刷新，迟到的首页结果沿用新考场', () async {
    final service = AcademicService();
    final started = Completer<void>();
    final release = Completer<void>();
    final holiday = Dio();
    addTearDown(holiday.close);
    holiday.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          started.complete();
          await release.future;
          handler.resolve(
            Response(
              requestOptions: request,
              data: {'code': 10000, 'data': []},
            ),
          );
        },
      ),
    );
    final pending = service.getSchedule(
      CourseService(holidayClient: holiday),
      '202601',
      useCache: false,
      west2AdjustmentsEnabled: true,
    );
    await started.future;
    adapter.page = adapter.page.replaceFirst('14:00-16:00', '15:00-17:00');
    await service.getExamRooms('202601', useCache: false);
    release.complete();
    final schedule = await pending;
    expect(schedule.exams.single.time, '15:00-17:00');
    expect((await service.getExamRooms('202601')).single.time, '15:00-17:00');
    expect(AcademicChangesService.instance.value, isEmpty);
  });
}
