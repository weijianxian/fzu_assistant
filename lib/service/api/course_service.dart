import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/common/utils/course_sessions.dart';
import 'package:fzu_assistant/common/utils/html_utils.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/academic_calendar_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/html_helper.dart';

typedef CourseLoadResult = ({
  List<Course> courses,
  bool fromCache,
  int? updatedAt,
});

class CourseService {
  final Dio _holidayClient;

  CourseService({Dio? holidayClient})
    : _holidayClient =
          holidayClient ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5),
            ),
          );

  Future<List<Course>> _withHolidayAdjustments(
    String term,
    List<Course> courses,
    bool useCache,
    AcademicSessionGuard session,
  ) async {
    final cached = await CacheHelper.loadForKey<List<dynamic>>(
      SpKeys.cacheHolidayAdjustmentsMap,
      term,
      (json) => json as List,
    );
    session.check();
    var holidays = cached ?? <dynamic>[];
    if (!useCache || cached == null) {
      try {
        // 公开服务使用独立客户端，不携带教务处登录信息。
        final response = await _holidayClient.get<Map<String, dynamic>>(
          'https://fzuhelper.west2.online/api/v1/course/adjust/list',
          queryParameters: {'term': term},
        );
        final body = response.data!;
        if (body['code'].toString() != '10000') {
          throw Exception('获取调休数据失败');
        }
        holidays = body['data'] as List;
        session.check();
        await CacheHelper.saveForKey(
          SpKeys.cacheHolidayAdjustmentsMap,
          term,
          holidays,
          guard: session.check,
        );
      } catch (_) {
        // 公共服务不可用时使用缓存，不阻断个人课表。
      }
    }
    session.check();
    return applyHolidayAdjustments(courses, holidays);
  }

  static List<Course> applyHolidayAdjustments(
    List<Course> courses,
    List<dynamic> holidays,
  ) => courses.map((course) {
    final adjustments = [...course.adjustRules];
    for (final holiday in holidays) {
      if (holiday is! Map || holiday['enabled'] != true) continue;
      final week = holiday['from_week'];
      final day = holiday['from_weekday'];
      if (week is! int || week < 1 || day is! int || day < 1 || day > 7) {
        continue;
      }
      final canceled = holiday['to_date'] == null || holiday['to_date'] == '';
      final newWeek = holiday['to_week'];
      final newDay = holiday['to_weekday'];
      if (!canceled &&
          (newWeek is! int ||
              newWeek < 1 ||
              newDay is! int ||
              newDay < 1 ||
              newDay > 7)) {
        continue;
      }
      for (final rule in course.scheduleRules) {
        if (rule.weekday != day ||
            week < rule.startWeek ||
            week > rule.endWeek) {
          continue;
        }
        if (rule.single && !rule.double && week.isEven) continue;
        if (rule.double && !rule.single && week.isOdd) continue;
        // 个人调课优先，防止同一节课被重复移动。
        if (adjustments.any(
          (a) =>
              a.oldWeek == week &&
              a.oldWeekday == day &&
              a.oldStartClass == rule.startClass &&
              a.oldEndClass == rule.endClass,
        )) {
          continue;
        }
        adjustments.add(
          CourseAdjustRule(
            oldWeek: week,
            oldWeekday: day,
            oldStartClass: rule.startClass,
            oldEndClass: rule.endClass,
            canceled: canceled,
            newWeek: canceled ? 0 : newWeek as int,
            newWeekday: canceled ? 0 : newDay as int,
            newStartClass: rule.startClass,
            newEndClass: rule.endClass,
            newLocation: rule.location,
          ),
        );
      }
    }
    return Course.fromJson(
      course.toJson()
        ..['adjustRules'] = adjustments.map((a) => a.toJson()).toList(),
    );
  }).toList();

  static const totalScheduleWeeks = 19;

  static const _courseUrl =
      'https://jwcjwxt2.fzu.edu.cn:81/student/xkjg/wdxk/xkjg_list.aspx';

  List<String> _cachedTerms = [];

  /// 最近一次 getCourses 内部获取的学期列表。
  List<String> get cachedTerms => _cachedTerms;

  // ─── 按学期缓存课程 ───

  Future<void> _saveCourseCache(
    String term,
    List<Course> courses,
    int updatedAt,
    AcademicSessionGuard session,
  ) {
    return CacheHelper.saveForKey(session.cache.courses, term, {
      'courses': courses.map((c) => c.toJson()).toList(),
      'updatedAt': updatedAt,
    }, guard: session.check);
  }

  // ─── 按学期推算 firstMonday ───

  /// 从校历推算指定学期的 firstMonday（学期第一天所在的周一）。
  Future<DateTime?> getFirstMondayForTerm(String term) async {
    final cal = await AcademicCalendarService().loadOrFetchCalendar();
    final match = cal.terms.where((t) => t.term == term);
    if (match.isEmpty) return null;

    return getFirstMondayFromTerm(match.first);
  }

  static DateTime? getFirstMondayFromTerm(CalTerm term) {
    final startDate = DateTime.tryParse(term.startDate);
    if (startDate == null) return null;

    final offset = (startDate.weekday + 6) % 7;
    return startDate.subtract(Duration(days: offset));
  }

  /// 由 firstMonday 计算指定日期是第几周，缺省为今天。
  static int getWeekFromFirstMonday(DateTime firstMonday, [DateTime? date]) {
    final dayOffset = _dayOffset(firstMonday, date ?? DateTime.now());
    final week = _weekFromDayOffset(dayOffset);
    return week.clamp(1, totalScheduleWeeks);
  }

  /// 将日期映射到课表周。首周之前或课表范围之后返回 null，避免把范围外日期
  /// 夹到第 1 周或最后一周而重复显示课程。
  static int? getScheduleWeekForDate(DateTime firstMonday, DateTime date) {
    final dayOffset = _dayOffset(firstMonday, date);
    if (dayOffset < 0) return null;

    final week = _weekFromDayOffset(dayOffset);
    return week <= totalScheduleWeeks ? week : null;
  }

  static int _dayOffset(DateTime firstMonday, DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final normalizedMonday = DateTime(
      firstMonday.year,
      firstMonday.month,
      firstMonday.day,
    );
    return normalizedDate.difference(normalizedMonday).inDays;
  }

  static int _weekFromDayOffset(int dayOffset) => (dayOffset / 7).floor() + 1;

  // ─── 学期列表 ───

  Future<TermInfo> getTerms() async {
    final session = ApiClient.instance.captureSession();
    final doc = await HtmlHelper.fetchHtml(
      _courseUrl,
      queryParameters: {'id': session.identifier},
    );

    session.check();
    return HtmlHelper.parseTermInfo(doc);
  }

  // ─── 课程列表 ───

  /// 获取指定学期的课程列表。
  /// [useCache] 为 true 时优先返回缓存数据。
  /// 前台、夜间同步和考场查询使用同一套完整性校验。
  Future<List<Course>> getCourses(
    String term, {
    bool useCache = true,
    bool west2AdjustmentsEnabled = false,
    bool persistCache = true,
    TermInfo? termInfo,
  }) async => (await loadCourses(
    term,
    useCache: useCache,
    west2AdjustmentsEnabled: west2AdjustmentsEnabled,
    persistCache: persistCache,
    termInfo: termInfo,
  )).courses;

  /// 只有完整网络结果可以参与变更比对，缓存命中不能推进基线。
  Future<CourseLoadResult> loadCourses(
    String term, {
    bool useCache = true,
    bool west2AdjustmentsEnabled = false,
    bool persistCache = true,
    TermInfo? termInfo,
  }) async {
    final session = ApiClient.instance.captureSession();
    // 以发起时间对齐独立考场查询，避免迟到的旧课表被当成最新考试。
    final updatedAt = DateTime.now().millisecondsSinceEpoch;
    final changes = AcademicChangesService.instance;
    final observation = persistCache && session.account != null
        ? changes.begin(session.account!)
        : null;
    Future<CourseLoadResult?> readCache() async {
      final map = await CacheHelper.loadMap(session.cache.courses);
      session.check();
      final cached = Course.cachedTerm(map[term]);
      if (cached == null) return null;
      return (
        courses: west2AdjustmentsEnabled
            ? await _withHolidayAdjustments(term, cached.courses, true, session)
            : cached.courses,
        fromCache: true,
        updatedAt: cached.updatedAt,
      );
    }

    if (useCache || ApiClient.instance.usingCachedSession.value) {
      final cached = await readCache();
      if (cached != null) return cached;
    }
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，该学期暂无课表缓存');
    }

    // 获取表单状态（并缓存供页面使用）
    termInfo ??= await getTerms();
    session.check();
    _cachedTerms = termInfo.terms;
    if (!termInfo.terms.contains(term)) {
      throw StateError('教务处未提供该学期的选课结果');
    }

    // 网络请求
    final doc = await HtmlHelper.postHtml(
      _courseUrl,
      queryParameters: {'id': session.identifier},
      data: {
        'ctl00\$ContentPlaceHolder1\$DDL_xnxq': term,
        'ctl00\$ContentPlaceHolder1\$BT_submit': '确定',
        '__VIEWSTATE': termInfo.viewState,
        '__EVENTVALIDATION': termInfo.eventValidation,
      },
    );
    session.check();

    final table = doc.getElementById('ContentPlaceHolder1_DataList_xxk');
    if (table == null) throw StateError('教务处未返回有效课表，请稍后重试');

    final courses = <Course>[];
    final uncertain = <String>{};
    for (final cells in HtmlHelper.courseRows(table, '课表')) {
      if (cells[1].text.trim().isEmpty) {
        throw StateError('教务处课表缺少课程名称，请稍后重试');
      }
      final (course, complete) = _parseCourse(cells);
      courses.add(course);
      if (!complete) uncertain.add(course.name);
    }

    if (observation != null) {
      final saved = await changes.saveIfCurrent(
        observation,
        'courses:$term',
        () => _saveCourseCache(term, courses, updatedAt, session),
      );
      session.check();
      if (!saved) {
        final latest = await readCache();
        if (latest != null) return latest;
        throw StateError('课表缓存已清除，请重新查询');
      }
      try {
        await changes.observeCourses(
          observation,
          term,
          courses,
          uncertain: uncertain,
        );
      } catch (_) {
        // 本地动态存储异常时仍返回查询到的课表。
      }
    } else if (persistCache) {
      await _saveCourseCache(term, courses, updatedAt, session);
    }
    session.check();
    return (
      courses: west2AdjustmentsEnabled
          ? await _withHolidayAdjustments(term, courses, false, session)
          : courses,
      fromCache: false,
      updatedAt: updatedAt,
    );
  }

  (Course, bool) _parseCourse(List<Element> cells) {
    final scheduleRules = <CourseScheduleRule>[];
    var complete = true;
    for (final line in _lines(cells[8])) {
      // 军训等连续多日安排一行能展开多条规则，必须逐行核对。
      final rules = _parseScheduleLine(line);
      if (rules.isEmpty) complete = false;
      scheduleRules.addAll(rules);
    }
    final adjustments = _lines(cells[11]);
    final adjustRules = _parseAdjustRules(adjustments);
    final links = extractLinks(cells[2]);

    final course = Course(
      type: _innerText(cells[0]),
      name: _innerText(cells[1]),
      credits: extractText(cells[4], 'span'),
      electiveType: chineseOnly(_innerText(cells[5])),
      examType: chineseOnly(_innerText(cells[6])),
      teacher: _innerText(cells[7]),
      scheduleRules: scheduleRules,
      adjustRules: adjustRules,
      rawExamTime: _innerText(cells[9]).trim(),
      remark: _innerText(cells[10]).trim(),
      syllabus: links.isNotEmpty ? links[0] : '',
      lessonplan: links.length > 1 ? links[1] : '',
    );
    return (course, complete && adjustRules.length == adjustments.length);
  }

  /// 保留课程参数，去掉会话 id，打开页面时注入当前登录标识。
  static List<String> extractLinks(Element cell) {
    final links = <String>[];
    final anchors = cell.querySelectorAll('a');
    final regex = RegExp(r"javascript:pop1\('([^']*)'");

    for (final a in anchors) {
      final href = a.attributes['href'] ?? '';
      final match = regex.firstMatch(href);
      if (match != null) {
        final uri = Uri.parse(_courseUrl).resolve(match.group(1)!);
        final parameters = {...uri.queryParameters}..remove('id');
        final url = uri.replace(queryParameters: parameters).toString();
        links.add(url);
      }
    }
    return links;
  }

  static final _dateRange = RegExp(
    r'^(\d{1,2})\s*周\s*星期([1-7])\s*-\s*(\d{1,2})\s*周\s*星期([1-7])$',
  );
  static final _weeklySlot = RegExp(
    r'^(\d{1,2})-(\d{1,2})\s+星期([1-7])[:：](\d{1,2})-(\d{1,2})节'
    r'(?:\s*[(（]([单双])[)）])?(?:\s+(.+))?$',
  );

  static bool _validPeriods(int start, int end) =>
      start >= 1 && start <= end && end <= maxCoursePeriod;

  List<CourseScheduleRule> _parseScheduleLine(String line) {
    final range = _dateRange.firstMatch(line);
    if (range != null) {
      final startWeek = int.parse(range[1]!);
      final startDay = int.parse(range[2]!);
      final endWeek = int.parse(range[3]!);
      final endDay = int.parse(range[4]!);
      if (startWeek < 1) return [];
      final rules = <CourseScheduleRule>[];
      for (var day = 1; day <= 7; day++) {
        final first = day < startDay ? startWeek + 1 : startWeek;
        final last = day > endDay ? endWeek - 1 : endWeek;
        if (first > last) continue;
        rules.add(
          CourseScheduleRule(
            location: '',
            startClass: 1,
            endClass: 8,
            startWeek: first,
            endWeek: last,
            weekday: day,
            single: true,
            double: true,
          ),
        );
      }
      return rules;
    }
    final slot = _weeklySlot.firstMatch(line);
    if (slot == null) return [];
    final startWeek = int.parse(slot[1]!);
    final endWeek = int.parse(slot[2]!);
    final start = int.parse(slot[4]!);
    final end = int.parse(slot[5]!);
    if (startWeek < 1 || startWeek > endWeek || !_validPeriods(start, end)) {
      return [];
    }
    return [
      CourseScheduleRule(
        location: (slot[7] ?? '').replaceAll(RegExp(r'\s+'), ' '),
        startClass: start,
        endClass: end,
        startWeek: startWeek,
        endWeek: endWeek,
        weekday: int.parse(slot[3]!),
        single: slot[6] != '双',
        double: slot[6] != '单',
      ),
    ];
  }

  List<CourseAdjustRule> _parseAdjustRules(List<String> lines) {
    final rules = <CourseAdjustRule>[];
    final regex = RegExp(
      r'^(\d{1,2})\s*周\s*星期([1-7])[:：](\d{1,2})-(\d{1,2})节\s*调至\s*'
      r'(\d{1,2})\s*周\s*星期([1-7])[:：](\d{1,2})-(\d{1,2})节\s*(.*)$',
    );

    for (final line in lines) {
      final m = regex.firstMatch(line);
      if (m == null) continue;

      final rule = CourseAdjustRule(
        oldWeek: int.parse(m[1]!),
        oldWeekday: int.parse(m[2]!),
        oldStartClass: int.parse(m[3]!),
        oldEndClass: int.parse(m[4]!),
        newWeek: int.parse(m[5]!),
        newWeekday: int.parse(m[6]!),
        newStartClass: int.parse(m[7]!),
        newEndClass: int.parse(m[8]!),
        newLocation: m[9]!.replaceAll(RegExp(r'\s+'), ' '),
      );
      if (rule.oldWeek > 0 &&
          rule.newWeek > 0 &&
          _validPeriods(rule.oldStartClass, rule.oldEndClass) &&
          _validPeriods(rule.newStartClass, rule.newEndClass)) {
        rules.add(rule);
      }
    }
    return rules;
  }

  static String _innerText(Element el) => el.text.trim();

  static List<String> _lines(Element el) {
    final buf = StringBuffer();
    _walk(el, buf);
    return buf
        .toString()
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  static void _walk(Node node, StringBuffer buf) {
    if (node is Text) {
      buf.write(node.text);
    } else if (node is Element && node.localName == 'br') {
      buf.write('\n');
    } else {
      for (final child in node.nodes) {
        _walk(child, buf);
      }
    }
  }
}
