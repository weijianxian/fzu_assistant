import 'package:html/dom.dart';
import 'package:fzu_assistant/common/utils/html_utils.dart';
import 'package:fzu_assistant/model/credit.dart';
import 'package:fzu_assistant/model/empty_room.dart';
import 'package:fzu_assistant/model/gpa.dart';
import 'package:fzu_assistant/model/mark.dart';
import 'package:fzu_assistant/model/notice.dart';
import 'package:fzu_assistant/model/unified_exam.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/html_helper.dart';
import 'package:fzu_assistant/service/api/user_service.dart';
import 'package:fzu_assistant/service/api/academic_calendar_service.dart';
import 'package:fzu_assistant/service/api/evaluation_service.dart';
import 'package:fzu_assistant/service/api/exam_room_service.dart';
import 'package:fzu_assistant/service/api/lecture_service.dart';

/// 保留已有调用入口，各业务模块也可以独立使用。
class AcademicService
    with
        AcademicCalendarService,
        ExamRoomService,
        LectureService,
        EvaluationService {
  static const lecturesUrl = LectureService.lecturesUrl;
  static const parseLectures = LectureService.parseLectures;
  static const parseLectureDateTime = LectureService.parseLectureDateTime;
  static const getCurrentTermFromCalendar =
      AcademicCalendarService.getCurrentTermFromCalendar;
  static const extractAlertMessage = HtmlHelper.extractAlertMessage;
  static const cultivatePlanListUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/pyfa/pyjh/pyjh_list.aspx';
  static final _planList = Uri.parse(cultivatePlanListUrl);
  static final _planDetail = _planList.resolve('pyfa_bzy.aspx');

  /// Match the user's cohort/college/major using the official WebForms page.
  Future<String> getCultivatePlan() async {
    final session = ApiClient.instance.captureSession();
    final student = await UserService().getUserInfo();
    session.check();
    if (student.grade.isEmpty || student.major.isEmpty) {
      throw Exception('教务处未返回年级或专业，请手动选择培养计划');
    }
    var page = await _fetch(cultivatePlanListUrl);
    session.check();

    List<Element> options(String name) =>
        page.querySelectorAll('select[id\$="$name"] option');

    String? code(Iterable<Element> matches) => matches
        .map((option) => option.attributes['value']?.trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .toSet()
        .singleOrNull;

    final colleges = options('xymcdpl');
    var college = student.college.isEmpty
        ? null
        : code(colleges.where((e) => e.text.trim() == student.college));
    if (college == null && student.college.contains('数学与计算机')) {
      college = code(
        colleges.where(
          (e) => e.text.contains('计算机与大数据') || e.text.contains('数学与统计'),
        ),
      );
    }

    if (college != null) {
      String? majorCode({required bool initial}) {
        final grades = options('njdpl');
        final collegeOptions = options('xymcdpl');
        final selectedCollege = _selectedPlanOption(collegeOptions);
        // 首屏的专业列表由当前学院和年级决定。回发后可能只返回专业列表。
        if ((initial || grades.isNotEmpty) &&
            !_matchesPlanGrade(grades, student.grade)) {
          return null;
        }
        if ((initial || collegeOptions.isNotEmpty) &&
            selectedCollege?.attributes['value'] != college) {
          return null;
        }
        if (initial && selectedCollege?.text.trim() != student.college) {
          return null;
        }
        return code(
          options('zymcdpl').where((e) => e.text.trim() == student.major),
        );
      }

      var major = majorCode(initial: true);
      if (major == null) {
        page = await _queryCultivatePlan(page, student.grade, college: college);
        session.check();
        major = majorCode(initial: false);
      }
      if (major != null) {
        return _planDetail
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
    }
    page = await _queryCultivatePlan(page, student.grade);
    session.check();
    final fallbackUrl = Uri.parse(
      parseCultivatePlanLink(
        page,
        student.major,
        grade: student.grade,
        college: college,
      ),
    );
    return fallbackUrl
        .replace(queryParameters: {...fallbackUrl.queryParameters, ..._idParam})
        .toString();
  }

  Future<Document> _queryCultivatePlan(
    Document page,
    String grade, {
    String? college,
  }) {
    final fields = {
      for (final input in page.querySelectorAll('input[type="hidden"][name]'))
        input.attributes['name']!: input.attributes['value'] ?? '',
    };
    if ((fields['__VIEWSTATE'] ?? '').isEmpty ||
        (fields['__EVENTVALIDATION'] ?? '').isEmpty) {
      throw Exception('培养计划查询表单不完整，请重试');
    }
    final all = college == null ? '【全部】' : '<-全部->';
    return _post(cultivatePlanListUrl, {
      ...fields,
      '__EVENTTARGET': college == null ? '' : 'ctl00\$njdpl',
      '__EVENTARGUMENT': '',
      'ctl00\$njdpl': grade,
      'ctl00\$xymcdpl': ?college,
      'ctl00\$dldpl': all,
      'ctl00\$zymcdpl': all,
      'ctl00\$zylbdpl': '本专业',
      'ctl00\$ContentPlaceHolder1\$DDL_syxw': all,
      'ctl00\$ContentPlaceHolder1\$BT_submit': '确定',
    });
  }

  static Element? _selectedPlanOption(List<Element> options) {
    final selected = options.where((e) => e.attributes.containsKey('selected'));
    return selected.isEmpty ? options.firstOrNull : selected.singleOrNull;
  }

  static bool _matchesPlanGrade(List<Element> options, String grade) {
    final selected = _selectedPlanOption(options);
    if (selected == null) return false;
    bool matches(Element option) =>
        option.text.trim() == grade && option.attributes['value'] == grade;
    // 默认选中“全部”时，仍须在同一选项上核实本人的年级文字和提交值。
    const all = {'全部', '【全部】', '<-全部->'};
    if (all.contains(selected.text.trim())) return options.any(matches);
    return matches(selected);
  }

  static String parseCultivatePlanLink(
    Document doc,
    String major, {
    String? grade,
    String? college,
  }) {
    if (major.isEmpty) throw Exception('教务处未返回专业，请在教务页面手动选择培养计划');
    final prefix = RegExp(r'^[（(].*?[）)]');
    for (final row in doc.querySelectorAll('tr')) {
      // 外层布局表格可能把整张结果表包在同一个单元格里。
      final cells = row.children.where(
        (cell) => cell.localName == 'td' && cell.querySelector('table') == null,
      );
      final matches = cells.any(
        (cell) => cell.text.trim().replaceFirst(prefix, '').trim() == major,
      );
      if (!matches) continue;
      for (final link in cells.expand(
        (cell) => cell.querySelectorAll('a[href]'),
      )) {
        var href = link.attributes['href']!;
        if (href.startsWith('javascript:')) {
          href = RegExp(r"pop1\('([^']+)'\)").firstMatch(href)?.group(1) ?? '';
        }
        final target = Uri.tryParse(href);
        if (target == null) continue;
        final uri = _planList.resolveUri(target);
        if (uri.scheme != _planDetail.scheme ||
            uri.authority != _planDetail.authority ||
            uri.path != _planDetail.path) {
          continue;
        }
        final params = uri.queryParameters;
        if (grade != null && params['nj'] != grade) continue;
        if (college != null &&
            params.containsKey('xyh') &&
            params['xyh'] != college) {
          continue;
        }
        if ((params['zyh'] ?? '').trim().isEmpty) continue;
        return uri.toString();
      }
    }
    throw Exception('未找到当前年级和专业的培养计划，可在教务页面手动选择');
  }

  static const _gpaUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/xyzk/jdpm/GPA_sheet.aspx';
  static const _cetUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/glbm/cet/cet_cszt.aspx';
  static const _jsUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/glbm/computer/jsj_cszt.aspx';
  static const _creditUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/xyzk/xftj/CreditStatistics.aspx';
  static const _emptyRoomUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/kkgl/kbcx/kbcx_kjs.aspx';
  static const _noticeUrl = 'https://jwch.fzu.edu.cn/jxtz.htm';

  // ─── 工具 ───

  Map<String, dynamic> get _idParam => {'id': ApiClient.instance.userId};

  Future<Document> _fetch(String url) =>
      HtmlHelper.fetchHtml(url, queryParameters: _idParam);

  Future<Document> _post(String url, Map<String, dynamic> data) {
    return HtmlHelper.postHtml(url, data: data, queryParameters: _idParam);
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

    final doc = await _fetch(EvaluationService.marksUrl);

    final alertMessage = extractAlertMessage(doc);
    if (alertMessage != null) throw Exception(alertMessage);

    final table = doc.getElementById('ContentPlaceHolder1_DataList_xxk');
    if (table == null) throw Exception('未找到成绩表格');

    final marks = <Mark>[];
    for (final cells in HtmlHelper.courseRows(table, '成绩')) {
      if (cells[1].text.trim().isEmpty || cells[2].text.trim().isEmpty) {
        throw StateError('教务处成绩缺少学期或课程名称，请稍后重试');
      }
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
    String campus, {
    bool Function()? isCurrent,
  }) async {
    final session = ApiClient.instance.captureSession();
    if (session.identifier == null) throw Exception('未登录');
    final start = int.tryParse(startPeriod), end = int.tryParse(endPeriod);
    if (start == null || end == null || start < 1 || end > 11 || start > end) {
      throw ArgumentError('无效的查询节次');
    }

    bool active() {
      session.check();
      return isCurrent?.call() ?? true;
    }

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
      if (!active()) return [];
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
        if (!active()) return [];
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
    session.check();
    return names.map((name) => EmptyRoom(name: name)).toList();
  }

  // ─── 教务通知 ───

  int? _cachedNoticeTotalPages;

  Future<(List<NoticeInfo>, int)> getNotices(int pageNum) async {
    // 网站分页是反序的：jxtz.htm=最新，jxtz/1.htm=最旧
    // 用户视角：pageNum 1=最新，pageNum N=最旧
    // pageNum 1 直接爬取首页（最新），pageNum > 1 用反向公式

    if (pageNum < 1) throw RangeError.value(pageNum, 'pageNum');
    if (pageNum == 1 || _cachedNoticeTotalPages == null) {
      final doc = await HtmlHelper.fetchHtml(_noticeUrl);
      final list = _parseNoticeList(doc, Uri.parse(_noticeUrl));
      final total = _parseTotalPages(doc);
      _cachedNoticeTotalPages = total;
      if (pageNum == 1) return (list, total);
    }

    final totalPages = _cachedNoticeTotalPages!;

    final websitePage = totalPages - pageNum + 1;
    if (websitePage < 1) return (<NoticeInfo>[], totalPages);

    final page = Uri.parse(_noticeUrl).resolve('jxtz/$websitePage.htm');
    final doc = await HtmlHelper.fetchHtml(page.toString());

    return (_parseNoticeList(doc, page), totalPages);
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

  List<NoticeInfo> _parseNoticeList(Document doc, Uri page) {
    final container = doc.querySelector('div.box-gl.clearfix');
    if (container == null && doc.querySelector('.p_pages') == null) {
      throw const FormatException('未找到教务通知列表');
    }

    final items =
        container?.querySelectorAll('ul.list-gl li') ?? const <Element>[];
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

      final notice = NoticeInfo.fromListLink(
        page: page,
        href: rawHref,
        title: title.isEmpty ? linkEl.text.trim() : title,
        date: date,
        department: department,
      );
      if (notice != null) notices.add(notice);
    }

    return notices;
  }
}
