import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:fzu_assistant/model/lecture.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/html_helper.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';

mixin class LectureService {
  static const lecturesUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/glbm/lecture/jxjt_cszt.aspx';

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
    return HtmlHelper.fetchHtml(
      lecturesUrl,
      queryParameters: {'id': ApiClient.instance.userId},
      allowGbkFallback: true,
    );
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
    final body = HtmlHelper.formResponseBody(response);
    if (response.statusCode != 200 && response.statusCode != 302) {
      throw FormatException(unconfirmedMessage);
    }
    final refreshed = await getLectureSchedule();
    session.check();
    if (!confirmed(refreshed)) {
      final message = HtmlHelper.extractFormAlert(html_parser.parse(body));
      throw FormatException(message ?? unconfirmedMessage);
    }
    return refreshed;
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
    final alertMessage = HtmlHelper.extractAlertMessage(doc);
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
}
