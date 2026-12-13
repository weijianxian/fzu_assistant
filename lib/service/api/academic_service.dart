import 'dart:convert';
import 'dart:typed_data';

import 'package:charset/charset.dart';
import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/common/utils/html_utils.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/model/credit.dart';
import 'package:fzu_assistant/model/empty_room.dart';
import 'package:fzu_assistant/model/evaluation.dart';
import 'package:fzu_assistant/model/exam_room.dart';
import 'package:fzu_assistant/model/gpa.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/model/lecture.dart';
import 'package:fzu_assistant/model/mark.dart';
import 'package:fzu_assistant/model/notice.dart';
import 'package:fzu_assistant/model/unified_exam.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:fzu_assistant/service/api/html_helper.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';
import 'package:fzu_assistant/service/api/user_service.dart';

class AcademicService {
  static const cultivatePlanListUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/pyfa/pyjh/pyjh_list.aspx';
  static const lecturesUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/glbm/lecture/jxjt_cszt.aspx';

  /// Match the user's cohort/college/major using the official WebForms page.
  Future<String> getCultivatePlan() async {
    final student = await UserService().getUserInfo();
    final doc = await _fetch(cultivatePlanListUrl);
    String? option(Document page, String name, bool Function(String) match) =>
        page
            .querySelectorAll('select[id\$="$name"] option')
            .where((e) => match(e.text.trim()))
            .map((e) => e.attributes['value'])
            .whereType<String>()
            .firstOrNull;
    final college = option(
      doc,
      'xymcdpl',
      (name) =>
          name == student.college ||
          (student.college.contains('数学与计算机') &&
              (name.contains('计算机与大数据') || name.contains('数学与统计'))),
    );
    final selected = await _post(cultivatePlanListUrl, {
      for (final input in doc.querySelectorAll('input[type="hidden"][name]'))
        input.attributes['name']!: input.attributes['value'] ?? '',
      '__EVENTTARGET': college == null ? '' : 'ctl00\$njdpl',
      '__EVENTARGUMENT': '',
      'ctl00\$njdpl': student.grade,
      'ctl00\$xymcdpl': ?college,
      'ctl00\$dldpl': college == null ? '【全部】' : '<-全部->',
      'ctl00\$zymcdpl': college == null ? '【全部】' : '<-全部->',
      'ctl00\$zylbdpl': '本专业',
      'ctl00\$ContentPlaceHolder1\$DDL_syxw': college == null
          ? '【全部】'
          : '<-全部->',
      'ctl00\$ContentPlaceHolder1\$BT_submit': '确定',
    });
    final major = option(selected, 'zymcdpl', (name) => name == student.major);
    if (college != null && major != null) {
      return Uri.parse(cultivatePlanListUrl)
          .resolve('pyfa_bzy.aspx')
          .replace(
            queryParameters: {
              'nj': student.grade,
              'xyh': college,
              'zyh': major,
              'zylb': '本专业',
              ..._idParam,
            },
          )
          .toString();
    }
    final fallback = college == null
        ? selected
        : await _post(cultivatePlanListUrl, {
            for (final input in selected.querySelectorAll(
              'input[type="hidden"][name]',
            ))
              input.attributes['name']!: input.attributes['value'] ?? '',
            '__EVENTTARGET': '',
            '__EVENTARGUMENT': '',
            'ctl00\$njdpl': student.grade,
            'ctl00\$dldpl': '【全部】',
            'ctl00\$zymcdpl': '【全部】',
            'ctl00\$zylbdpl': '本专业',
            'ctl00\$ContentPlaceHolder1\$DDL_syxw': '【全部】',
            'ctl00\$ContentPlaceHolder1\$BT_submit': '确定',
          });
    final fallbackUrl = Uri.parse(
      parseCultivatePlanLink(fallback, student.major),
    );
    return fallbackUrl
        .replace(queryParameters: {...fallbackUrl.queryParameters, ..._idParam})
        .toString();
  }

  static String parseCultivatePlanLink(Document doc, String major) {
    if (major.isEmpty) throw Exception('教务处未返回专业，请在教务页面手动选择培养计划');
    for (final row in doc.querySelectorAll('tr')) {
      final matches = row
          .querySelectorAll('td')
          .any(
            (cell) =>
                cell.text.trim().replaceFirst(RegExp(r'^[（(].*?[）)]'), '') ==
                major,
          );
      if (!matches) continue;
      for (final link in row.querySelectorAll('a[href]')) {
        var href = link.attributes['href']!;
        if (href.startsWith('javascript:')) {
          href = RegExp(r"pop1\('([^']+)'\)").firstMatch(href)?.group(1) ?? '';
        }
        if (!href.contains('pyfa')) continue;
        final uri = Uri.parse(cultivatePlanListUrl).resolve(href);
        if (uri.origin == Uri.parse(cultivatePlanListUrl).origin &&
            uri.path.startsWith('/pyfa/')) {
          return uri.toString();
        }
      }
    }
    throw Exception('未找到当前年级和专业的培养计划，可在教务页面手动选择');
  }

  static const _gpaUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/xyzk/jdpm/GPA_sheet.aspx';
  static const _marksUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/xyzk/cjyl/score_sheet.aspx';
  static const _cetUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/glbm/cet/cet_cszt.aspx';
  static const _jsUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/glbm/computer/jsj_cszt.aspx';
  static const _creditUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/xyzk/xftj/CreditStatistics.aspx';
  static const _calendarUrl = 'https://jwcjwxt2.fzu.edu.cn:82/xl.asp';
  static const _emptyRoomUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/kkgl/kbcx/kbcx_kjs.aspx';
  static const _noticeUrl = 'https://jwch.fzu.edu.cn/jxtz.htm';
  static const _evalBaseUrl = 'https://jwcjwxt2.fzu.edu.cn:81';
  static const _evalTeacherListUrl = '$_evalBaseUrl/student/jscp/TeaList.aspx';
  static const _evalTeacherUrl =
      '$_evalBaseUrl/student/jscp/TeaEvaluation.aspx';
  static const _evalCaptchaUrl = '$_evalBaseUrl/student/jscp/ValidNums.aspx';

  // ─── 工具 ───

  Map<String, dynamic> get _idParam => {'id': ApiClient.instance.userId};

  /// 教务处偶尔用 `window.alert('…')` 代替页面内容（例如欠费不能查成绩），
  /// 命中时必须把提示原文透出，否则用户只会看到"未找到成绩表格"。
  static final _alertPattern = RegExp(
    r"""window\.alert\s*\(\s*['"]([^'"]*)['"]\s*\)""",
  );

  /// 从页面里取出 `window.alert` 的提示原文，没有则返回 null。
  static String? extractAlertMessage(Document doc) {
    for (final script in doc.querySelectorAll('script')) {
      final match = _alertPattern.firstMatch(script.text);
      if (match == null) continue;
      final message = match.group(1)!.trim();
      if (message.isNotEmpty) return message;
    }
    return null;
  }

  Future<Document> _fetch(String url, {bool allowGbkFallback = false}) async {
    final doc = await HtmlHelper.fetchHtml(url, queryParameters: _idParam);
    if (allowGbkFallback && doc.outerHtml.contains('\uFFFD')) {
      // ASP.NET normally serves UTF-8; older deployments may still send GBK.
      // Keep the shared session-expiry and evaluation checks on both paths.
      final (gbkDoc, _) = await HtmlHelper.fetchHtmlGbk(
        url,
        queryParameters: _idParam,
      );
      return gbkDoc;
    }
    return doc;
  }

  Future<Document> _post(String url, Map<String, dynamic> data) {
    return HtmlHelper.postHtml(url, data: data, queryParameters: _idParam);
  }

  // ─── 嘉锡讲坛：报名、出勤与学分 ───

  Future<List<Lecture>> getLectures() async =>
      parseLectures(await _fetchLecturePage());

  Future<LectureSchedule> getLectureSchedule() async {
    final doc = await _fetchLecturePage();
    return _parseLectureSchedule(doc);
  }

  Future<Document> _fetchLecturePage() {
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，请重新登录后查询已报名讲座');
    }
    if (ApiClient.instance.userId == null) throw Exception('未登录');
    return _fetch(lecturesUrl, allowGbkFallback: true);
  }

  Future<LectureSchedule> registerLecture(Lecture lecture) async {
    return _submitLectureForm(
      lecture,
      actionLabel: '确定报名',
      canSubmit: (row) => row.entry.canRegister,
      invalidFormMessage: '未找到有效的教务报名表单，请刷新后重试',
      unconfirmedMessage: '教务系统未确认报名结果，请刷新后查看',
      confirmed: (schedule) => schedule.registered.any(lecture.matches),
    );
  }

  Future<LectureSchedule> cancelLecture(Lecture lecture) async {
    return _submitLectureForm(
      lecture,
      actionLabel: _lectureCancelLabel,
      canSubmit: (_) => true,
      invalidFormMessage: '未找到有效的教务取消报名表单，请刷新后重试',
      unconfirmedMessage: '教务系统未确认取消报名结果，请刷新后查看',
      confirmed: (schedule) => !schedule.registered.any(lecture.matches),
    );
  }

  Future<LectureSchedule> _submitLectureForm(
    Lecture lecture, {
    required String actionLabel,
    required bool Function(({LectureRegistration entry, Element? button}) row)
    canSubmit,
    required String invalidFormMessage,
    required String unconfirmedMessage,
    required bool Function(LectureSchedule schedule) confirmed,
  }) async {
    final api = ApiClient.instance;
    final initialSession = api.captureSession();
    final doc = await _fetchLecturePage();
    initialSession.check();
    final session = api.captureSession();
    final schedule = _parseLectureSchedule(doc);
    if (confirmed(schedule)) return schedule;

    final matching = _lectureRegistrationRows(doc)
        .where((row) => lecture.matches(row.entry.lecture));
    if (matching.length != 1 || !canSubmit(matching.single)) {
      throw FormatException(invalidFormMessage);
    }
    final button = matching.single.button;
    final form = _lectureActionForm(doc, button, actionLabel);
    if (form == null) {
      throw FormatException(invalidFormMessage);
    }
    final fields = <String, String>{
      for (final input in form.querySelectorAll('input[type="hidden"][name]'))
        if (_lectureStateFields.contains(input.attributes['name']) &&
            !input.attributes.containsKey('disabled'))
          input.attributes['name']!: input.attributes['value'] ?? '',
    };
    if ((fields['__VIEWSTATE'] ?? '').isEmpty ||
        (fields['__EVENTVALIDATION'] ?? '').isEmpty) {
      throw FormatException(invalidFormMessage);
    }
    final response = await api.postOnce<List<int>>(
      lecturesUrl,
      session: session,
      data: {...fields, button!.attributes['name']!: actionLabel},
    );
    session.check();
    final body = _formResponseBody(response);
    if (response.statusCode != 200 && response.statusCode != 302) {
      throw FormatException(unconfirmedMessage);
    }
    final refreshed = await getLectureSchedule();
    session.check();
    if (!confirmed(refreshed)) {
      final message = _extractFormAlert(html_parser.parse(body));
      throw FormatException(message ?? unconfirmedMessage);
    }
    return refreshed;
  }

  static String _formResponseBody(Response<List<int>> response) {
    final bytes = response.data ?? [];
    final utf8Body = utf8.decode(bytes, allowMalformed: true);
    final body = utf8Body.contains('\uFFFD')
        ? gbk.decode(bytes, allowMalformed: true)
        : utf8Body;
    if (SessionExpiryDetector.isRedirect(
          response.statusCode,
          response.headers.value('Location'),
        ) ||
        SessionExpiryDetector.isHtml(body)) {
      throw const SessionExpiredException();
    }
    return body;
  }

  static LectureSchedule _parseLectureSchedule(Document doc) {
    final registered = parseLectures(doc, requireCompleteRows: true);
    final rows = _lectureRegistrationRows(doc);
    for (final row in rows) {
      if (row.button?.attributes['value'] == _lectureCancelLabel &&
          !registered.any(row.entry.lecture.matches)) {
        throw const FormatException('讲座报名状态与出勤记录不一致，请刷新后查看');
      }
    }
    final cancellable = <Lecture>{};
    for (final lecture in registered) {
      final matching = rows.where((row) => lecture.matches(row.entry.lecture));
      if (matching.length == 1 &&
          _lectureActionForm(
                doc,
                matching.single.button,
                _lectureCancelLabel,
              ) !=
              null) {
        cancellable.add(lecture);
      }
    }
    return (
      registered: registered,
      available: rows.map((row) => row.entry).toList(),
      cancellable: cancellable,
      credits: _parseLectureCredits(doc),
    );
  }

  static LectureCredits? _parseLectureCredits(Document doc) {
    final earnedTable = doc.getElementById('ContentPlaceHolder1_DataList_xxk1');
    List<LectureCreditRow>? earned;
    if (earnedTable != null) {
      final rows = _lectureRows(earnedTable).toList();
      for (var index = 0; index < rows.length; index++) {
        final headers = rows[index].map(_lectureCellText).toList();
        if (headers.first == '讲座类别' && headers.contains('获得学分')) {
          earned = _lectureCreditRows(headers, rows.skip(index + 1));
          break;
        }
      }
    }
    for (final table in doc.querySelectorAll('table')) {
      if (table.querySelector('table') != null) continue;
      final geometry = _lectureRows(table).toList();
      if (geometry.length < 4 ||
          geometry.first.length != 1 ||
          !_lectureCellText(geometry.first.single).contains('讲座学分认定方式')) {
        continue;
      }
      final group = geometry[1];
      if (group.length != 3 ||
          _lectureCellText(group.first) != '讲座类别' ||
          _lectureCellText(group.last) != '认定类型') {
        continue;
      }
      final bands = geometry[2].map(_lectureCellText).toList();
      if (bands.isEmpty ||
          int.tryParse(group[1].attributes['colspan'] ?? '') != bands.length) {
        continue;
      }
      final headers = [
        _lectureCellText(group.first),
        ...bands,
        _lectureCellText(group.last),
      ];
      final body = geometry.skip(3);
      bool isNote(List<Element> cells) =>
          cells.length == 1 &&
          cells.single.attributes['colspan'] == '${headers.length}';
      final rules = _lectureCreditRows(
        headers,
        body.where((row) => !isNote(row)),
      );
      final note = body
          .where(isNote)
          .map((cells) => _lectureCellText(cells.single))
          .where((text) => text.isNotEmpty)
          .join('\n');
      if (rules != null && rules.isNotEmpty) {
        return LectureCredits(earned: earned, rules: rules, note: note);
      }
    }
    return earned == null ? null : LectureCredits(earned: earned);
  }

  static List<LectureCreditRow>? _lectureCreditRows(
    List<String> headers,
    Iterable<List<Element>> rows,
  ) {
    if (headers.any((label) => label.isEmpty)) return null;
    final records = <LectureCreditRow>[];
    for (final cells in rows) {
      final row = cells.map(_lectureCellText).toList();
      if (row.every((text) => text.isEmpty)) continue;
      if (row.length == 1 &&
          cells.single.attributes.containsKey('colspan') &&
          row.single.startsWith('暂无')) {
        continue;
      }
      if (row.length != headers.length || row.first.isEmpty) return null;
      records.add((
        category: row.first,
        fields: [
          for (var index = 1; index < headers.length; index++)
            (headers[index], row[index]),
        ],
      ));
    }
    return records;
  }

  static String _lectureCellText(Element cell) {
    final text = StringBuffer();
    void collect(Node node) {
      if (node is Text) {
        text.write(node.data);
      } else if (node is Element) {
        if (node.localName == 'br') text.write(' ');
        if (const {'script', 'style', 'input'}.contains(node.localName)) return;
        for (final child in node.nodes) {
          collect(child);
        }
      }
    }

    collect(cell);
    return _lectureText(text.toString());
  }

  static const _lectureCancelLabel = '取消报名';

  static const _lectureStateFields = {
    '__VIEWSTATE',
    '__VIEWSTATEGENERATOR',
    '__EVENTVALIDATION',
    '__EVENTTARGET',
    '__EVENTARGUMENT',
    '__LASTFOCUS',
  };

  static Element? _lectureActionForm(
    Document doc,
    Element? button,
    String label,
  ) {
    final form = doc.getElementById('form1');
    if (form == null || form.localName != 'form' || button == null) return null;
    final official = Uri.parse(lecturesUrl);
    final action = Uri.tryParse(form.attributes['action'] ?? '');
    final target = action == null ? null : official.resolveUri(action);
    final name = button.attributes['name'];
    if (target?.scheme != official.scheme ||
        target?.authority != official.authority ||
        target?.path != official.path ||
        name == null ||
        name.isEmpty ||
        _lectureStateFields.contains(name) ||
        button.attributes['value'] != label ||
        button.attributes.containsKey('disabled') ||
        !form.querySelectorAll('input').contains(button)) {
      return null;
    }
    return form;
  }

  static List<({LectureRegistration entry, Element? button})>
  _lectureRegistrationRows(Document doc) {
    final table = doc.getElementById('ContentPlaceHolder1_DataList_mt');
    if (table == null) return [];
    final rows = <({LectureRegistration entry, Element? button})>[];
    final registrationName = RegExp(
      r'^ctl00\$ContentPlaceHolder1\$DataList_mt\$ctl\d+\$Button_bm$',
    );
    for (final cells in _lectureRows(table)) {
      if (cells.length != 9) continue;
      final values = cells.map((cell) => _lectureText(cell.text)).toList();
      final issue = int.tryParse(values[2]);
      if (issue == null || values[3].isEmpty) continue;
      final button = cells.first.querySelector('input[type="submit"][name]');
      final remainingSeats = int.tryParse(values[8]);
      final canRegister =
          button != null &&
          registrationName.hasMatch(button.attributes['name']!) &&
          button.attributes['value'] == '确定报名' &&
          !button.attributes.containsKey('disabled') &&
          (remainingSeats == null || remainingSeats > 0);
      rows.add((
        entry: LectureRegistration(
          lecture: Lecture(
            category: values[1],
            issueNumber: issue,
            title: values[3],
            speaker: values[4],
            startTime: parseLectureDateTime(values[5]),
            rawDateTime: values[5],
            location: values[6],
            attendanceStatus: '',
          ),
          registrationTime: values[7],
          remainingSeats: remainingSeats,
          canRegister: canRegister,
        ),
        button: button,
      ));
    }
    return rows;
  }

  /// Parse the official seven-column table without relying on inline styles or
  /// an exact number of spacer/title rows. A missing table is a failed query,
  /// whereas a present table with no registrations is a valid empty result.
  static List<Lecture> parseLectures(
    Document doc, {
    bool requireCompleteRows = false,
  }) {
    if (SessionExpiryDetector.isHtml(doc.outerHtml) ||
        doc.querySelector('input[type="password"]') != null) {
      throw const SessionExpiredException();
    }
    final alertMessage = extractAlertMessage(doc);
    if (alertMessage != null) throw Exception(alertMessage);
    final table = doc.getElementById('ContentPlaceHolder1_DataList_xxk');
    if (table == null) {
      throw Exception('未找到已报名讲座表格，请在教务页面手动查看');
    }

    final lectures = <Lecture>[];
    for (final cells in _lectureRows(table)) {
      final values = cells.map((cell) => _lectureText(cell.text)).toList();
      if (values.every((value) => value.isEmpty)) continue;
      if (cells.every((cell) => cell.localName == 'th')) continue;
      if (cells.length < 7) {
        if (requireCompleteRows &&
            !(cells.length == 1 && cells.single.attributes['colspan'] == '7')) {
          throw const FormatException('已报名讲座记录不完整，请刷新后查看');
        }
        continue;
      }
      if (values[1].contains('期') &&
          (values[0].contains('类别') ||
              values[0].contains('分类') ||
              (values[2].contains('题目') && values[3].contains('主讲')))) {
        continue;
      }
      if (requireCompleteRows &&
          (values[0].isEmpty || values[1].isEmpty || values[2].isEmpty)) {
        throw const FormatException('已报名讲座记录不完整，请刷新后查看');
      }
      lectures.add(
        Lecture(
          category: values[0],
          issueNumber: int.tryParse(values[1]),
          title: values[2],
          speaker: values[3],
          startTime: parseLectureDateTime(values[4]),
          rawDateTime: values[4],
          location: values[5],
          attendanceStatus: values[6],
        ),
      );
    }
    return lectures;
  }

  static Iterable<List<Element>> _lectureRows(Element table) sync* {
    for (final row in table.querySelectorAll('tr')) {
      var owner = row.parent;
      while (owner != null && owner.localName != 'table') {
        owner = owner.parent;
      }
      if (owner != table) continue;
      final cells = row.children
          .where((cell) => cell.localName == 'td' || cell.localName == 'th')
          .toList();
      if (cells.isNotEmpty) yield cells;
    }
  }

  static String _lectureText(String text) =>
      text.replaceAll(RegExp(r'[\s\u00a0\u3000]+'), ' ').trim();

  /// Server dates have no zone suffix and always mean UTC+8. Validate every
  /// component because DateTime otherwise normalizes dates such as February 30.
  static DateTime? parseLectureDateTime(String raw) {
    final match = RegExp(
      r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})[ T]+'
      r'(\d{1,2})[:：](\d{2})(?:[:：](\d{2}))?$',
    ).firstMatch(_lectureText(raw));
    if (match == null) return null;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final hour = int.parse(match[4]!);
    final minute = int.parse(match[5]!);
    final second = int.parse(match[6] ?? '0');
    if (year < 1 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }
    final wallClock = DateTime.utc(year, month, day, hour, minute, second);
    if (wallClock.year != year ||
        wallClock.month != month ||
        wallClock.day != day) {
      return null;
    }
    return wallClock.subtract(const Duration(hours: 8));
  }

  // ─── GPA ───

  Future<GPABean> getGPA() async {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');

    final doc = await _fetch(_gpaUrl);

    // 更新时间
    final timeEl = doc.getElementById('ContentPlaceHolder1_Label1');
    final time = timeEl?.text.trim() ?? '';

    // GPA 表格
    final table = doc.getElementById('ContentPlaceHolder1_DataList_xxk');
    if (table == null) throw Exception('未找到绩点表格');

    // 表头行（有特定 background style）
    final titleRow = table.querySelector('tr[style*="background:#efefef"]');
    if (titleRow == null) throw Exception('未找到表头行');

    final headerCells = titleRow.querySelectorAll('td[align="center"]');
    final width = headerCells.length;
    final headers = headerCells.map((e) => e.text.trim()).toList();

    // 所有 align=center 的 td
    final allCells = table.querySelectorAll('td[align="center"]');
    if (allCells.isEmpty) throw Exception('未找到绩点数据');

    final height = allCells.length ~/ width - 1;
    final data = <GPAData>[];

    for (var h = 1; h <= height; h++) {
      for (var w = 0; w < width; w++) {
        data.add(
          GPAData(type: headers[w], value: allCells[width * h + w].text.trim()),
        );
      }
    }

    return GPABean(time: time, data: data);
  }

  // ─── 成绩 ───

  Future<List<Mark>> getMarks() async {
    final session = ApiClient.instance.captureSession();
    if (session.identifier == null) throw Exception('未登录');
    final observation = AcademicChangesService.instance.begin(
      session.account ?? '',
    );

    final doc = await _fetch(_marksUrl);

    final alertMessage = extractAlertMessage(doc);
    if (alertMessage != null) throw Exception(alertMessage);

    final table = doc.getElementById('ContentPlaceHolder1_DataList_xxk');
    if (table == null) throw Exception('未找到成绩表格');

    final rows = table.querySelectorAll('tbody > tr');
    final marks = <Mark>[];
    for (var i = 2; i < rows.length; i++) {
      final row = rows[i];
      if ((row.attributes['style'] ?? '').isEmpty) continue;

      final cells = row.querySelectorAll('td');
      if (cells.length < 12) continue;

      marks.add(
        Mark(
          type: cells[0].text.trim(),
          semester: cells[1].text.trim(),
          name: cells[2].text.trim(),
          credits: extractText(cells[3], 'span'),
          score: extractText(cells[4], 'font'),
          gpa: cells[5].text.trim(),
          earnedCredits: cells[6].text.trim(),
          electiveType: chineseOnly(cells[7].text.trim()),
          examType: chineseOnly(cells[8].text.trim()),
          teacher: cells[9].text.trim(),
          classroom: cells[10].text.trim(),
          examTime: cells[11].text.trim(),
        ),
      );
    }
    session.check();
    try {
      await AcademicChangesService.instance.observeMarks(observation, marks);
    } catch (_) {
      // Local change history must not turn a successful query into a failure.
    }
    session.check();
    return marks;
  }

  // ─── 统考成绩（CET / 省计算机） ───

  Future<List<UnifiedExam>> getCET() => _getUnifiedExam(_cetUrl);
  Future<List<UnifiedExam>> getJS() => _getUnifiedExam(_jsUrl);

  Future<List<UnifiedExam>> _getUnifiedExam(String url) async {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');

    final doc = await _fetch(url);

    final table = doc.getElementById('ContentPlaceHolder1_DataList_xxk');
    if (table == null) return [];

    final rows = table.querySelectorAll('tr[onmouseover]');
    final exams = <UnifiedExam>[];
    for (final row in rows) {
      final cells = row.querySelectorAll('td');
      if (cells.length < 3) continue;
      exams.add(
        UnifiedExam(
          name: cells[0].text.trim(),
          term: cells[1].text.trim(),
          score: cells[2].text.trim(),
        ),
      );
    }
    return exams;
  }

  // ─── 考场 ───

  List<String> _cachedExamTerms = [];

  /// 最近一次 getExamRooms 内部获取的学期列表。
  List<String> get cachedExamTerms => _cachedExamTerms;

  Future<bool> hasCachedExamRooms(String term) async {
    final map = await CacheHelper.loadMap(SpKeys.cacheExamRoomsMap);
    return map.containsKey(term);
  }

  Future<(String, List<ExamRoomInfo>)> getExamRoomsForPreferredTerm(
    String preferredTerm, {
    bool useCache = true,
  }) async {
    final session = ApiClient.instance.captureSession();
    final observation = AcademicChangesService.instance.begin(
      session.account ?? '',
    );
    if (ApiClient.instance.usingCachedSession.value) {
      final map = await CacheHelper.loadMap(SpKeys.cacheExamRoomsMap);
      final target = preferredTerm.isNotEmpty
          ? preferredTerm
          : (map.keys.toList()..sort()).lastOrNull ?? '';
      final cached = await _loadCachedExamRooms(target);
      session.check();
      if (cached != null) return (target, cached);
      throw Exception('当前为缓存模式，该学期暂无考场缓存');
    }
    final termInfo = await _fetchExamTermInfo();
    session.check();
    final targetTerm =
        preferredTerm.isNotEmpty && termInfo.terms.contains(preferredTerm)
        ? preferredTerm
        : termInfo.terms.firstOrNull ?? '';

    if (targetTerm.isEmpty) return ('', <ExamRoomInfo>[]);

    if (useCache) {
      final cached = await _loadCachedExamRooms(targetTerm);
      session.check();
      if (cached != null) return (targetTerm, cached);
    }

    final rooms = await _fetchExamRooms(
      targetTerm,
      termInfo,
      observation,
      session,
    );
    return (targetTerm, rooms);
  }

  Future<List<ExamRoomInfo>?> _loadCachedExamRooms(String term) {
    return CacheHelper.loadForKey<List<ExamRoomInfo>>(
      SpKeys.cacheExamRoomsMap,
      term,
      (json) => (json as List).map((r) => ExamRoomInfo.fromJson(r)).toList(),
    );
  }

  Future<TermInfo> _fetchExamTermInfo() async {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');

    final termInfo = await CourseService().getTerms();
    _cachedExamTerms = termInfo.terms;
    return termInfo;
  }

  Future<List<ExamRoomInfo>> getExamRooms(
    String term, {
    bool useCache = true,
  }) async {
    if (term.isEmpty) return [];
    final session = ApiClient.instance.captureSession();
    final observation = AcademicChangesService.instance.begin(
      session.account ?? '',
    );

    // 先尝试缓存
    if (useCache || ApiClient.instance.usingCachedSession.value) {
      final cached = await _loadCachedExamRooms(term);
      session.check();
      if (cached != null) return cached;
    }
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，该学期暂无考场缓存');
    }

    final termInfo = await _fetchExamTermInfo();
    session.check();
    return _fetchExamRooms(term, termInfo, observation, session);
  }

  Future<List<ExamRoomInfo>> _fetchExamRooms(
    String term,
    TermInfo termInfo,
    AcademicObservation observation,
    AcademicSessionGuard session,
  ) async {
    if (!termInfo.terms.contains(term)) return [];

    final courses = await CourseService().getCourses(
      term,
      useCache: false,
      persistCache: false,
      requireCompleteRows: true,
      termInfo: termInfo,
    );
    session.check();
    if (!AcademicChangesService.instance.accepts(observation, 'exams:$term')) {
      throw const SessionExpiredException();
    }
    final rooms = courses.map(ExamRoomInfo.fromCourse).toList();

    // 写入缓存
    await CacheHelper.saveForKey(
      SpKeys.cacheExamRoomsMap,
      term,
      rooms.map((r) => r.toJson()).toList(),
      guard: session.check,
    );
    session.check();
    try {
      await AcademicChangesService.instance.observeExams(
        observation,
        term,
        rooms,
      );
    } catch (_) {
      // Retain the successful official data if local history cannot be saved.
    }

    session.check();
    return rooms;
  }

  // ─── 学分统计 ───

  Future<List<CreditStatistics>> getCredit() async {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');

    final doc = await _fetch(_creditUrl);

    final spanNode = doc.getElementById('ContentPlaceHolder1_LB_kb');
    if (spanNode == null) throw Exception('未找到学分统计');

    final tables = spanNode.querySelectorAll('table');
    if (tables.isEmpty) throw Exception('未找到学分表格');

    final result = <CreditStatistics>[];
    // 去掉最后一个表格
    final validTables = tables.sublist(0, tables.length - 1);

    for (final table in validTables) {
      final rows = table.querySelectorAll('tr');
      // 临时存储三列数据
      final temp = <List<String>>[[], [], []];

      for (var i = 0; i < rows.length; i++) {
        final cells = rows[i].querySelectorAll('td');
        for (final cell in cells) {
          final text = cell.text.trim();
          if (text != '查') {
            temp[i].add(text);
          }
        }
      }

      // 构建 CreditStatistics
      for (var i = 0; i < temp[0].length; i++) {
        if (temp[0][i].isNotEmpty && !temp[0][i].contains('情况')) {
          result.add(
            CreditStatistics(
              type: temp[0][i],
              total: temp[1][i],
              gain: temp[2][i],
            ),
          );
        }
      }
    }

    return result;
  }

  // ─── 校历 ───

  /// 从缓存加载校历，缓存未命中时走网络并写入缓存。
  Future<SchoolCalendar> loadOrFetchCalendar({bool useCache = true}) async {
    final session = ApiClient.instance.captureSession();
    if (useCache || ApiClient.instance.usingCachedSession.value) {
      final map = await CacheHelper.loadMap(SpKeys.cacheSchoolCalendar);
      session.check();
      if (map.isNotEmpty) return SchoolCalendar.fromJson(map);
    }
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，暂无校历缓存');
    }
    final cal = await getSchoolCalendar();
    session.check();
    await CacheHelper.saveMap(
      SpKeys.cacheSchoolCalendar,
      cal.toJson(),
      guard: session.check,
    );
    session.check();
    return cal;
  }

  /// 根据校历推算当前学期：找 startDate <= today <= endDate 的学期。
  static String getCurrentTermFromCalendar(SchoolCalendar cal) {
    final today = DateTime.now();
    for (final t in cal.terms) {
      final start = DateTime.tryParse(t.startDate);
      final end = DateTime.tryParse(t.endDate);
      if (start == null || end == null) continue;
      if (!today.isBefore(start) && !today.isAfter(end)) return t.term;
    }
    // 没有匹配则返回 startDate 最大的学期
    CalTerm? latest;
    for (final t in cal.terms) {
      if (latest == null || t.startDate.compareTo(latest.startDate) > 0) {
        latest = t;
      }
    }
    return latest?.term ?? '';
  }

  Future<SchoolCalendar> getSchoolCalendar() async {
    final session = ApiClient.instance.captureSession();
    if (session.identifier == null) throw Exception('未登录');

    final (doc, html) = await HtmlHelper.fetchHtmlGbk(
      _calendarUrl,
      queryParameters: {'id': session.identifier},
    );
    session.check();

    // 当前学期
    final curTermMatch = RegExp(r'当前学期：(\d{6})').firstMatch(html);
    final currentTerm = curTermMatch?.group(1) ?? '';

    // 学期列表
    final options = doc.querySelectorAll('select[name="xq"] option');
    final terms = <CalTerm>[];
    for (final opt in options) {
      final raw = opt.attributes['value'] ?? '';
      if (raw.length < 22) continue;
      if (terms.length >= 16) break;

      final startRaw = raw.substring(6, 14); // YYYYMMDD
      final endRaw = raw.substring(14, 22); // YYYYMMDD

      terms.add(
        CalTerm(
          termId: raw,
          schoolYear: raw.substring(0, 4),
          term: raw.substring(0, 6),
          startDate:
              '${startRaw.substring(0, 4)}-${startRaw.substring(4, 6)}-${startRaw.substring(6, 8)}',
          endDate:
              '${endRaw.substring(0, 4)}-${endRaw.substring(4, 6)}-${endRaw.substring(6, 8)}',
        ),
      );
    }

    return SchoolCalendar(currentTerm: currentTerm, terms: terms);
  }

  /// 从缓存加载指定学期的校历事件，缓存未命中时走网络并写入缓存。
  Future<CalTermEvents> loadOrFetchTermEvents(
    String termId, {
    bool useCache = true,
  }) async {
    final session = ApiClient.instance.captureSession();
    if (useCache || ApiClient.instance.usingCachedSession.value) {
      final cached = await CacheHelper.loadForKey<CalTermEvents>(
        SpKeys.cacheTermEventsMap,
        termId,
        (json) =>
            CalTermEvents.fromJson(Map<String, dynamic>.from(json as Map)),
      );
      session.check();
      if (cached != null) return cached;
    }
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，暂无校历事件缓存');
    }

    final result = await getTermEvents(termId);
    session.check();
    await CacheHelper.saveForKey(
      SpKeys.cacheTermEventsMap,
      termId,
      result.toJson(),
      guard: session.check,
    );
    session.check();
    return result;
  }

  /// 从教务系统获取指定学期的校历事件。
  Future<CalTermEvents> getTermEvents(String termId) async {
    final session = ApiClient.instance.captureSession();
    if (session.identifier == null) throw Exception('未登录');

    final (doc, _) = await HtmlHelper.postHtmlGbk(
      _calendarUrl,
      data: {'xq': termId, 'submit': '提交'},
      queryParameters: {'id': session.identifier},
    );
    session.check();

    final table = doc.querySelectorAll('table');
    if (table.length < 2) {
      return CalTermEvents(termId: termId, events: []);
    }

    final tr = table[1].querySelector('tbody > tr');
    if (tr == null) {
      return CalTermEvents(termId: termId, events: []);
    }

    final raw = tr.text.replaceAll(' ', ' ');
    final parts = raw.split('；');
    final events = <CalTermEvent>[];

    for (final part in parts) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;

      final splitted = trimmed.split('为');
      if (splitted.length < 2) {
        events.add(CalTermEvent(name: trimmed, startDate: '', endDate: ''));
        continue;
      }

      final dateStr = splitted[0].trim();
      final name = splitted.sublist(1).join('为').trim();
      final dateParts = dateStr.split('至');

      if (dateParts.length >= 2) {
        events.add(
          CalTermEvent(
            name: name,
            startDate: dateParts[0].trim(),
            endDate: dateParts[1].trim(),
          ),
        );
      } else {
        final date = dateParts[0].trim();
        events.add(CalTermEvent(name: name, startDate: date, endDate: date));
      }
    }

    return CalTermEvents(termId: termId, events: events);
  }

  // ─── 空教室查询 ───

  /// `#xqdpl` 里可能带一个"请选择…"占位项，它不是有效校区。
  static final _campusPlaceholderPattern = RegExp(r'请选择|^-+$|^全部$');

  /// 空教室页面提供的校区下拉项。
  ///
  /// 校区列表是随教务系统变化的（例如泉港校区、厦门工艺美院），
  /// 硬编码会漏掉或给出无效值，这里直接以页面为准。
  Future<List<String>> getEmptyRoomCampuses() async {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');

    return parseEmptyRoomCampuses(await _fetch(_emptyRoomUrl));
  }

  /// 解析 `#xqdpl` 的校区选项。
  static List<String> parseEmptyRoomCampuses(Document doc) {
    return doc
        .querySelectorAll('#xqdpl option')
        .map((option) => option.text.trim())
        .where((name) => name.isNotEmpty)
        .where((name) => !_campusPlaceholderPattern.hasMatch(name))
        .toList();
  }

  Future<List<EmptyRoom>> getEmptyRooms(
    String date,
    String startPeriod,
    String endPeriod,
    String campus,
  ) async {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');

    final getDoc = await _fetch(_emptyRoomUrl);
    final baseFields = <String, String>{
      'ctl00\$TB_rq': date,
      'ctl00\$qsjdpl': startPeriod,
      'ctl00\$zzjdpl': endPeriod,
      'ctl00\$xqdpl': campus,
      'ctl00\$xz1': '>=',
      'ctl00\$jsrldpl': '0',
      'ctl00\$xz2': '>=',
      'ctl00\$ksrldpl': '0',
      'ctl00\$ContentPlaceHolder1\$BT_search': '查询',
    };
    Map<String, String> state(Document doc) => {
      '__VIEWSTATE':
          doc.getElementById('__VIEWSTATE')?.attributes['value'] ?? '',
      '__EVENTVALIDATION':
          doc.getElementById('__EVENTVALIDATION')?.attributes['value'] ?? '',
    };

    // 旗山按教学楼查询，避免不指定楼栋时遗漏教室（与 jwch 一致）。
    final buildings = campus.contains('旗山')
        ? <String>[
            '公共教学楼东1',
            '公共教学楼东2',
            '公共教学楼东3',
            '公共教学楼文科楼',
            '公共教学楼西1',
            '公共教学楼西2',
            '公共教学楼西3',
            '公共教学楼中楼',
          ]
        : <String>[''];
    final names = <String>{};
    for (final building in buildings) {
      final fields = {
        ...baseFields,
        if (building.isNotEmpty) 'ctl00\$jxldpl': building,
      };
      final typeDoc = await _post(_emptyRoomUrl, {...state(getDoc), ...fields});
      final roomTypes = typeDoc
          .querySelectorAll('#jslxdpl option')
          .map((e) => e.text.trim())
          .where((e) => e.isNotEmpty)
          .toSet();
      for (final roomType in roomTypes) {
        final roomDoc = await _post(_emptyRoomUrl, {
          ...state(typeDoc),
          ...fields,
          'ctl00\$jslxdpl': roomType,
        });
        for (final opt in roomDoc.querySelectorAll('#jsdpl option')) {
          final name = opt.text.trim();
          if (name.isNotEmpty) names.add(name);
        }
      }
    }
    return names.map((name) => EmptyRoom(name: name)).toList();
  }

  // ─── 教务通知 ───

  int? _cachedNoticeTotalPages;

  Future<(List<NoticeInfo>, int)> getNotices(int pageNum) async {
    // 网站分页是反序的：jxtz.htm=最新，jxtz/1.htm=最旧
    // 用户视角：pageNum 1=最新，pageNum N=最旧
    // pageNum 1 直接爬取首页（最新），pageNum > 1 用反向公式

    if (pageNum == 1) {
      final doc = await HtmlHelper.fetchHtml(_noticeUrl);

      // 首次加载时获取总页数
      _cachedNoticeTotalPages ??= _parseTotalPages(doc);
      return (_parseNoticeList(doc), _cachedNoticeTotalPages!);
    }

    _cachedNoticeTotalPages ??= await _fetchNoticeTotalPages();
    final totalPages = _cachedNoticeTotalPages!;

    final websitePage = totalPages - pageNum + 1;
    if (websitePage < 1) return (<NoticeInfo>[], totalPages);

    final doc = await HtmlHelper.fetchHtml(
      'https://jwch.fzu.edu.cn/jxtz/$websitePage.htm',
    );

    return (_parseNoticeList(doc), totalPages);
  }

  /// 从页面中解析总页数（用户视角，含 jxtz.htm 这一页）
  int _parseTotalPages(Document doc) {
    int maxWebsitePage = 0;
    for (final el in doc.querySelectorAll('.p_pages a, span.p_pages a')) {
      final n = int.tryParse(el.text.trim());
      if (n != null && n > maxWebsitePage) maxWebsitePage = n;
    }
    if (maxWebsitePage == 0) {
      for (final el in doc.querySelectorAll('.p_pages, span.p_pages')) {
        for (final m in RegExp(r'\d+').allMatches(el.text)) {
          final n = int.tryParse(m.group(0)!);
          if (n != null && n > maxWebsitePage) maxWebsitePage = n;
        }
      }
    }
    return maxWebsitePage > 0 ? maxWebsitePage : 1;
  }

  Future<int> _fetchNoticeTotalPages() async {
    for (final tryPage in [2, 3, 1]) {
      final url = 'https://jwch.fzu.edu.cn/jxtz/$tryPage.htm';
      try {
        final doc = await HtmlHelper.fetchHtml(url);

        int maxWebsitePage = 0;
        // 策略1: p_pages 链接文字
        final pagesSpans = doc.querySelectorAll(
          '.p_pages, span.p_pages, div.p_pages',
        );
        for (final span in pagesSpans) {
          for (final link in span.querySelectorAll('a')) {
            final n = int.tryParse(link.text.trim());
            if (n != null && n > maxWebsitePage) maxWebsitePage = n;
          }
        }
        // 策略2: href 中的 jxtz/{n}.htm
        if (maxWebsitePage == 0) {
          for (final a in doc.querySelectorAll('a[href]')) {
            final href = a.attributes['href'] ?? '';
            final m = RegExp(r'jxtz/(\d+)\.htm').firstMatch(href);
            if (m != null) {
              final n = int.tryParse(m.group(1)!);
              if (n != null && n > maxWebsitePage) maxWebsitePage = n;
            }
          }
        }
        if (maxWebsitePage > 0) return maxWebsitePage;
      } catch (_) {}
    }
    return 2;
  }

  List<NoticeInfo> _parseNoticeList(Document doc) {
    final container = doc.querySelector('div.box-gl.clearfix');
    if (container == null) return [];

    final items = container.querySelectorAll('ul.list-gl li');
    final notices = <NoticeInfo>[];

    for (final item in items) {
      final dateEl = item.querySelector('span.doclist_time');
      final linkEl = item.querySelector('a');
      if (dateEl == null || linkEl == null) continue;

      final date = dateEl.text.trim();
      final title = (linkEl.attributes['title'] ?? '').trim();
      final rawHref = (linkEl.attributes['href'] ?? '').trim();

      // 部门信息在 </span> 和 <a> 之间的文本节点，格式为 【xxx】
      String department = '';
      for (final node in item.nodes) {
        if (node.nodeType == 3) {
          final text = node.text?.trim() ?? '';
          final m = RegExp(r'【(.+?)】').firstMatch(text);
          if (m != null) {
            department = m.group(1)!;
            break;
          }
        }
      }

      final (convertedUrl, wbTreeId, wbNewsId) = _convertNoticeUrl(rawHref);

      notices.add(
        NoticeInfo(
          title: title,
          url: convertedUrl,
          date: date,
          department: department,
          wbTreeId: wbTreeId,
          wbNewsId: wbNewsId,
        ),
      );
    }

    return notices;
  }

  static (String, String, String) _convertNoticeUrl(String raw) {
    var cleaned = raw.replaceAll('../', '');
    if (!cleaned.startsWith('http')) {
      cleaned = 'https://jwch.fzu.edu.cn/$cleaned';
    }

    // info/TREE/NEWS.htm 格式
    final match = RegExp(r'info/(\d+)/(\d+)\.htm').firstMatch(cleaned);
    if (match != null) {
      final treeId = match.group(1)!;
      final newsId = match.group(2)!;
      final url =
          'https://jwch.fzu.edu.cn/content.jsp?urltype=news.NewsContentUrl&wbtreeid=$treeId&wbnewsid=$newsId';
      return (url, treeId, newsId);
    }

    // 已经是 content.jsp 格式
    final treeMatch = RegExp(r'wbtreeid=(\d+)').firstMatch(cleaned);
    final newsMatch = RegExp(r'wbnewsid=(\d+)').firstMatch(cleaned);
    if (treeMatch != null && newsMatch != null) {
      return (cleaned, treeMatch.group(1)!, newsMatch.group(1)!);
    }

    return (cleaned, '', '');
  }

  // ─── 一键评议 ───

  /// 获取待评议的教师列表。
  /// [type] 为 'xqxk'（学期选课）或 'score'（成绩查询）。
  Future<List<EvaluationTeacher>> getEvaluationTeachers(String type) async =>
      (await getPendingEvaluations(type)).teachers;

  Future<Document> _fetchEvaluationList(String type) {
    final id = ApiClient.instance.userId;
    if (id == null) throw Exception('未登录');
    return HtmlHelper.fetchHtml(
      _evalTeacherListUrl,
      queryParameters: {..._idParam, 'bj': type},
    );
  }

  Future<PendingEvaluations> getPendingEvaluations(String type) async =>
      _parseEvaluationList(await _fetchEvaluationList(type), type);

  static PendingEvaluations _parseEvaluationList(Document doc, String type) {
    final base = Uri.parse(_evalTeacherListUrl);
    final teacherForm = Uri.parse(_evalTeacherUrl);
    final textbookForm = base.resolve('JCEvaluation.aspx');
    final teachers = <EvaluationTeacher>[];
    final textbooks = <TextbookEvaluation>[];
    // 成绩评议可能只剩教材。缺少 TeaEvaluation 链接不代表本页没有待评项目。
    for (final anchor in doc.querySelectorAll('a[href]')) {
      final link = Uri.tryParse(anchor.attributes['href']!);
      if (link == null) continue;
      final uri = base.resolveUri(link);
      if (uri.scheme != base.scheme || uri.authority != base.authority) {
        continue;
      }
      final params = uri.queryParameters;
      if (uri.path == teacherForm.path) {
        teachers.add(
          EvaluationTeacher(
            courseName: params['kcmc'] ?? '',
            teacherName: params['jsxm'] ?? '',
            params: {'bj': type, ...params},
          ),
        );
      } else if (uri.path == textbookForm.path) {
        final courseName = params['kcmc']?.trim() ?? '';
        textbooks.add((
          courseName: courseName,
          form: textbookForm.replace(
            queryParameters: {'bj': type, ...uri.queryParametersAll}
              ..remove('id'),
          ),
        ));
      }
    }

    return (teachers: teachers, textbooks: textbooks);
  }

  /// 获取评议验证码图片。
  Future<Uint8List> getEvaluationCaptcha() async {
    final resp = await ApiClient.instance.dio.get<List<int>>(
      _evalCaptchaUrl,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(resp.data!);
  }

  /// 提交单个教师的评议。
  /// 返回 true 表示成功，false 表示验证码错误。
  Future<bool> submitEvaluation(
    Map<String, String> teacherParams,
    String score,
    String comment,
    String captcha,
  ) => _submitEvaluationForm(_evalTeacherUrl, teacherParams, {
    r'ctl00$ContentPlaceHolder1$TB_zf': score,
    r'ctl00$ContentPlaceHolder1$TB_pj': comment,
  }, captcha);

  Future<bool> submitTextbookEvaluation(
    TextbookEvaluation textbook,
    TextbookFeedback feedback,
    String captcha,
  ) {
    if (!feedback.complete) throw ArgumentError('请完成五项教材评议');
    return _submitEvaluationForm(
      '$_evalBaseUrl/student/jscp/JCEvaluation.aspx',
      textbook.form.queryParameters,
      {
        // 教务按固定题号和中文选项值收表。调整界面顺序或翻译时须保留这两者。
        for (final dimension in TextbookDimension.values)
          'ctl00\$ContentPlaceHolder1\$RadioButtonList${dimension.fieldNumber}':
              feedback.ratings[dimension]!.formValue,
        r'ctl00$ContentPlaceHolder1$TB_pj': feedback.suggestion.trim(),
      },
      captcha,
    );
  }

  Future<bool> _submitEvaluationForm(
    String url,
    Map<String, String> courseParams,
    Map<String, String> fields,
    String captcha,
  ) async {
    // Step 1: GET 获取 ASP.NET 表单令牌
    final session = ApiClient.instance.captureSession();
    if (session.identifier == null) throw Exception('未登录');
    final params = {...courseParams, ..._idParam};
    final getDoc = await HtmlHelper.fetchHtml(url, queryParameters: params);
    session.check();

    final viewState =
        getDoc.getElementById('__VIEWSTATE')?.attributes['value'] ?? '';
    final viewStateGenerator =
        getDoc.getElementById('__VIEWSTATEGENERATOR')?.attributes['value'] ??
        '';
    final eventValidation =
        getDoc.getElementById('__EVENTVALIDATION')?.attributes['value'] ?? '';
    if (viewState.isEmpty || eventValidation.isEmpty) {
      final message = _extractFormAlert(getDoc);
      throw Exception(message ?? '未获取到评议表单，请刷新待评议课程后重试');
    }

    // Step 2: POST 提交评议
    final resp = await ApiClient.instance.postOnce<List<int>>(
      url,
      session: session,
      queryParameters: courseParams,
      data: {
        '__VIEWSTATE': viewState,
        '__VIEWSTATEGENERATOR': viewStateGenerator,
        '__EVENTVALIDATION': eventValidation,
        ...fields,
        'ctl00\$ContentPlaceHolder1\$verifycode': captcha,
        'ctl00\$ContentPlaceHolder1\$Button_xk': '确定',
      },
    );

    session.check();
    final body = _formResponseBody(resp);
    if (resp.statusCode != 200 && resp.statusCode != 302) {
      throw Exception('评议提交失败（HTTP ${resp.statusCode}）');
    }
    final doc = html_parser.parse(body);
    final message = _extractFormAlert(doc);
    if (message?.contains('验证码校验错误') == true) return false;
    doc.querySelectorAll('script, style').forEach((node) => node.remove());
    final text = message ?? doc.body?.text.trim() ?? '';
    if (resp.statusCode == 200 &&
        RegExp(r'^(?:评议|评价|提交)成功[！!。]?$').hasMatch(text)) {
      return true;
    }
    if (message != null) throw Exception(message);

    // 部分 WebForms 只返回空白页或跳转。只读回查原入口，绝不重发评议。
    const unconfirmed = FormatException('教务系统未确认评议结果，请刷新待评议课程后查看');
    final type = courseParams['bj'];
    if (type == null ||
        (type != 'score' && type != 'xqxk') ||
        RegExp('失败|出错|繁忙|异常').hasMatch(text)) {
      throw unconfirmed;
    }
    if (resp.statusCode == 302) {
      final location = resp.headers.value('Location');
      final target = location == null ? null : Uri.parse(url).resolve(location);
      if (target == null ||
          target.origin != _evalBaseUrl ||
          !{
            Uri.parse(_evalTeacherListUrl).path,
            if (type == 'score') Uri.parse(_marksUrl).path,
            if (type == 'xqxk') '/student/glxk/xqxk/xqxk_cszt.aspx',
          }.contains(target.path)) {
        throw unconfirmed;
      }
    }
    final list = await _fetchEvaluationList(type);
    session.check();
    list.querySelectorAll('script, style').forEach((node) => node.remove());
    final pending = _parseEvaluationList(list, type);
    if (pending.teachers.isEmpty && pending.textbooks.isEmpty) {
      // 完成最后一项后，教务会跳回成绩或选课页。空响应不能证明已完成。
      if (list.querySelector('#ContentPlaceHolder1_DataList_xxk tr') == null &&
          !RegExp('暂无待评议|没有待评议|已完成全部评议').hasMatch(list.body?.text ?? '')) {
        throw unconfirmed;
      }
      return true;
    }
    final teacher = url == _evalTeacherUrl;
    final remaining = teacher
        ? pending.teachers.map((item) => item.params)
        : pending.textbooks.map((item) => item.form.queryParameters);
    for (final item in remaining) {
      // 仅凭缺失字段不能排除同一门课。忽略每次续期都会变化的 id。
      final keys = ['kkxq', 'kcdm', 'kcmc', if (teacher) 'jsxm'];
      final different = keys.any((key) {
        final before = courseParams[key]?.trim() ?? '';
        final after = item[key]?.trim() ?? '';
        return before.isNotEmpty && after.isNotEmpty && before != after;
      });
      if (!different) throw unconfirmed;
    }
    return true;
  }

  static String? _extractFormAlert(Document doc) {
    final pattern = RegExp(
      r'''^\s*(?:window\.)?alert\s*\(\s*['"]([^'"]*)['"]\s*\)''',
    );
    for (final script in doc.querySelectorAll('script')) {
      final message = pattern.firstMatch(script.text)?.group(1)?.trim();
      if (message != null && message.isNotEmpty) return message;
    }
    return null;
  }
}
