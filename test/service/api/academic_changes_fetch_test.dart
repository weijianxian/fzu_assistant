import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/model/academic_change.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fixtures/reminder_channel.dart';
import 'exam_rooms_fetch_test.dart' show ExamAdapter;

class ChangesAdapter extends ExamAdapter {
  String score = '成绩尚未录入';
  bool invalidMarks = false;
  String marksFooter = '';
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!options.uri.path.endsWith('/score_sheet.aspx')) {
      return super.fetch(options, requestStream, cancelFuture);
    }
    requests.add(options);
    return htmlResponse(
      invalidMarks
          ? '<html>invalid</html>'
          : '''
      <table id="ContentPlaceHolder1_DataList_xxk">
        <tr><td colspan="12">成绩单</td></tr>
        <tr><td>类别</td><td>学期</td><td>课程名称</td><td colspan="9">其他</td></tr>
        <tr>
          <td>主修</td><td>202601</td><td>高等数学</td><td><span>3</span></td>
          <td><font>$score</font></td><td>3</td><td>3</td><td>必修</td>
          <td>期末</td><td>李老师</td><td>旗山</td><td></td>
        </tr>
        $marksFooter
      </table>
    ''',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient.instance;
  final changes = AcademicChangesService.instance;
  late HttpClientAdapter previousAdapter;
  late ChangesAdapter adapter;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    mockReminderChannel();
    await changes.clear();
    previousAdapter = api.dio.httpClientAdapter;
    adapter = ChangesAdapter();
    api.dio.httpClientAdapter = adapter;
    await api.login('20230001', 'test-only', '1234');
    adapter.requests.clear();
  });
  tearDown(() async {
    await api.clearSession();
    api.dio.httpClientAdapter = previousAdapter;
  });

  test('真实成绩查询路径建立基线、识别出分，失败不改变基线，退出清理', () async {
    final academic = AcademicService();
    await academic.getMarks();
    expect(changes.value, isEmpty);
    adapter.score = '92';
    await academic.getMarks();
    expect(changes.value.single.type, AcademicChangeType.gradeAdded);
    adapter.invalidMarks = true;
    await expectLater(academic.getMarks(), throwsA(isA<Exception>()));
    adapter.invalidMarks = false;
    await academic.getMarks();
    expect(changes.value, hasLength(1));
    await api.clearSession();
    expect(changes.value, isEmpty);
    expect(
      (await SharedPreferences.getInstance()).getString(
        AcademicChangesService.storageKey('20230001'),
      ),
      isNull,
    );
  });

  test('成绩单末尾的空行和成绩注释不算课程，残缺的成绩行仍然报错', () async {
    final academic = AcademicService();
    const note = '<tr><td colspan="12">注：成绩后**表示作弊或违纪。</td></tr>';
    adapter.marksFooter = '<tr><td colspan="2"></td></tr>$note';
    expect((await academic.getMarks()).single.name, '高等数学');
    adapter.score = '90';
    for (final badRow in [
      '<tr><td colspan="2">残缺课程</td></tr>$note',
      '<tr><td colspan="2"></td></tr>',
      '<tr><td colspan="12">未识别内容</td></tr>',
      '<tr><td colspan="12">注：成绩<a href="#">详情</a></td></tr>',
      '$note<tr><td></td></tr>',
    ]) {
      adapter.marksFooter = badRow;
      await expectLater(academic.getMarks(), throwsStateError, reason: badRow);
      expect(changes.value, isEmpty);
    }
    adapter.marksFooter = note;
    expect((await academic.getMarks()).single.score, '90');
    expect(changes.value.single.type, AcademicChangeType.gradeAdded);
  });

  test('课表只比对完整的官方数据，识别教师、教室、调课、撤课和新增', () async {
    final service = CourseService();
    const term = '202601';
    Future<void> refresh() async {
      await service.getCourses(term, useCache: false);
    }

    const first = '01-16 星期1:1-2节 西1-101';
    const second = '01-15 星期3:3-4节(单) 东2-202';
    final original = adapter.page;
    String page(String schedule) => original.replaceFirst(
      '<td>李老师</td><td></td>',
      '<td>李老师</td><td>$schedule</td>',
    );
    adapter.page = page('$first<br>$second');
    await refresh();
    adapter.page = page('$second<br>$first<br>$first');
    await refresh();
    expect(changes.value, isEmpty);
    adapter.page = page('$first<br>无法识别');
    await expectLater(refresh(), throwsStateError);
    expect((await service.getCourses(term)).single.scheduleRules, hasLength(3));
    expect(changes.value, isEmpty);
    adapter.page = page('$first<br>$second').replaceFirst('西1-101', '西1-102');
    await refresh();
    expect(changes.value.single.type, AcademicChangeType.courseChanged);
    expect(changes.value.single.before, contains('西1-101'));
    expect(changes.value.single.after, contains('西1-102'));
    adapter.page = adapter.page.replaceFirst('李老师', '张老师');
    await service.getCourses(term);
    expect(changes.value, hasLength(1));
    await refresh();
    expect(changes.value.first.after, contains('张老师'));
    adapter.page = adapter.page.replaceFirst(
      RegExp(r'<td></td><td></td>\s*</tr>'),
      '<td></td><td>06周 星期3:3-4节 调至 09周 星期1:7-8节 旗山西1-206</td>\n      </tr>',
    );
    await refresh();
    expect(changes.value.first.after, contains('旗山西1-206'));
    final valid = adapter.page;
    adapter.page = valid.replaceFirst('<td></td><td></td>', '<td></td>');
    await expectLater(refresh(), throwsStateError);
    expect(changes.value, hasLength(3));
    adapter.page = original.replaceFirst(
      RegExp('<tr style=.*?</tr>', dotAll: true),
      '',
    );
    await refresh();
    expect(changes.value.first.type, AcademicChangeType.courseRemoved);
    adapter.page = valid;
    await refresh();
    expect(changes.value.first.type, AcademicChangeType.courseAdded);
    expect(changes.value, hasLength(5));
  });

  test('连续多日安排不能掩盖坏行，异常周次、节次和调课不推进基线', () async {
    final service = CourseService();
    final original = adapter.page;
    Future<void> refresh(String schedule, {String adjustment = ''}) async {
      adapter.page = original
          .replaceFirst(
            '<td>李老师</td><td></td>',
            '<td>李老师</td><td>$schedule</td>',
          )
          .replaceFirst(
            RegExp(r'<td></td><td></td>\s*</tr>'),
            '<td></td><td>$adjustment</td></tr>',
          );
      await service.getCourses('202601', useCache: false);
    }

    const first = '01-16 星期2:1-2节 旗山 西1-101';
    const range = '03周 星期1 - 04周 星期7';
    await refresh(first);
    for (final line in [
      '未能识别',
      '00-16 星期1:1-2节',
      '16-01 星期1:1-2节',
      '01-16 星期8:1-2节',
      '01-16 星期1:3-2节',
      '01-16 星期1:1-12节',
      '05周 星期4 - 05周 星期1',
    ]) {
      await expectLater(refresh('$range<br>$line'), throwsStateError);
      expect(changes.value, isEmpty, reason: line);
    }
    await expectLater(
      refresh(range, adjustment: '4 周 星期2:3-4节 调至 05周 星期2:0-8节'),
      throwsStateError,
    );
    final saved = (await service.getCourses('202601')).single;
    expect(saved.scheduleRules.single.location, '旗山 西1-101');
    expect(saved.adjustRules, isEmpty);
    expect(changes.value, isEmpty);
    await refresh(
      '$range<br>01-15 星期3:5-6节（单）',
      adjustment: '4 周 星期2:3-4节 调至 05周 星期2:7-8节 旗山 东3-101',
    );
    final change = changes.value.single;
    expect(change.before, contains('旗山 西1-101'));
    expect(change.after, contains('旗山 东3-101'));
    final course = (await service.getCourses('202601')).single;
    expect(course.scheduleRules, hasLength(8));
    expect(course.scheduleRules.last.double, isFalse);
    expect(course.scheduleRules.last.location, isEmpty);
    expect(course.adjustRules.single.oldWeek, 4);
  });

  test('考试查询识别时间变动，缓存读取不产生变化，坏页面不误报撤回', () async {
    final academic = AcademicService();
    await academic.getExamRooms('202601', useCache: false);
    expect(changes.value, isEmpty);
    adapter.page = adapter.page.replaceAll('14:00-16:00', '15:00-17:00');
    await academic.getExamRooms('202601', useCache: false);
    expect(changes.value.single.type, AcademicChangeType.examChanged);
    expect(changes.value.single.after, contains('15:00-17:00'));
    adapter.page = '<html>invalid</html>';
    await expectLater(
      academic.getExamRooms('202601', useCache: false),
      throwsStateError,
    );
    api.usingCachedSession.value = true;
    await academic.getExamRooms('202601', useCache: false);
    expect(changes.value, hasLength(1));
  });

  test('考试查询不因缺少样式或截断课程行而误报撤回', () async {
    final academic = AcademicService();
    await academic.getExamRooms('202601', useCache: false);
    adapter.page = adapter.page.replaceAll(' style="background:white"', '');
    await academic.getExamRooms('202601', useCache: false);
    expect(changes.value, isEmpty);
    adapter.page = adapter.page.replaceFirst('<td></td><td></td>', '<td></td>');
    await expectLater(
      academic.getExamRooms('202601', useCache: false),
      throwsStateError,
    );
    expect(changes.value, isEmpty);
    api.usingCachedSession.value = true;
    expect((await academic.getExamRooms('202601')).single.courseName, '高等数学');
  });

  test('官方空白分隔行不使完整课表校验失败', () async {
    final academic = AcademicService();
    adapter.page = adapter.page.replaceFirst(
      '</table>',
      '<tr><td></td></tr><tr><td colspan="12">&nbsp;</td></tr></table>',
    );
    expect(
      (await academic.getExamRooms(
        '202601',
        useCache: false,
      )).single.courseName,
      '高等数学',
    );
    adapter.page = adapter.page.replaceFirst(
      '<tr><td></td></tr>',
      '<tr style="background:white"><td></td></tr>',
    );
    await expectLater(
      academic.getExamRooms('202601', useCache: false),
      throwsStateError,
    );
  });
}
