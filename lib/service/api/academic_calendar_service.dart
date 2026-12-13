import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/html_helper.dart';

typedef CalendarLoadResult = ({SchoolCalendar calendar, bool fromCache});

mixin class AcademicCalendarService {
  static const _calendarUrl = 'https://jwcjwxt2.fzu.edu.cn:82/xl.asp';
  static int _nextRequest = 0;
  static int _calendarWrite = 0;
  static final _eventWrites = <String, int>{};

  /// 从缓存加载校历，缓存未命中时走网络并写入缓存。
  Future<SchoolCalendar> loadOrFetchCalendar({bool useCache = true}) async =>
      (await loadCalendar(useCache: useCache)).calendar;

  /// 校历缓存没有保存更新时间，页面需区分读取缓存与成功的网络刷新。
  Future<CalendarLoadResult> loadCalendar({bool useCache = true}) async {
    final session = ApiClient.instance.captureSession();
    final request = ++_nextRequest;
    if (useCache || ApiClient.instance.usingCachedSession.value) {
      SchoolCalendar? cached;
      try {
        final map = await CacheHelper.loadMap(SpKeys.cacheSchoolCalendar);
        if (map.isNotEmpty) cached = SchoolCalendar.fromJson(map);
      } on FormatException {
        // 旧缓存被截断时重新获取校历。
      } on TypeError {
        // 旧版本可能保存了字段不完整的响应。
      }
      session.check();
      if (cached != null && _validCalendar(cached)) {
        return (calendar: cached, fromCache: true);
      }
    }
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，暂无校历缓存');
    }
    final cal = await getSchoolCalendar();
    session.check();
    // 不同页面共用校历缓存。按请求发起顺序进入 CacheHelper 的串行写队列。
    if (request > _calendarWrite) {
      _calendarWrite = request;
      await CacheHelper.saveMap(
        SpKeys.cacheSchoolCalendar,
        cal.toJson(),
        guard: session.check,
      );
      session.check();
    }
    return (calendar: cal, fromCache: false);
  }

  static DateTime? _calendarDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return null;
    final day = DateTime.utc(date.year, date.month, date.day);
    // DateTime.tryParse 会将 2 月 30 日等错误日期顺延至下月。
    return value.startsWith(day.toIso8601String().substring(0, 10))
        ? day
        : null;
  }

  static bool _validCalendar(SchoolCalendar calendar) =>
      calendar.terms.isNotEmpty &&
      calendar.terms.every((term) {
        final start = _calendarDate(term.startDate);
        final end = _calendarDate(term.endDate);
        return term.termId.isNotEmpty &&
            RegExp(r'^\d{6}$').hasMatch(term.term) &&
            term.schoolYear == term.term.substring(0, 4) &&
            start != null &&
            end != null &&
            !end.isBefore(start);
      });

  /// 校历以北京时间的自然日为界，学期结束当天仍算在内。
  static String getCurrentTermFromCalendar(
    SchoolCalendar cal, {
    DateTime? now,
  }) {
    final beijing = (now ?? DateTime.now()).toUtc().add(
      const Duration(hours: 8),
    );
    final today = DateTime.utc(beijing.year, beijing.month, beijing.day);
    CalTerm? upcoming, latest;
    for (final t in cal.terms) {
      final start = _calendarDate(t.startDate);
      final end = _calendarDate(t.endDate);
      if (start == null || end == null || end.isBefore(start)) continue;
      if (!today.isBefore(start) && !today.isAfter(end)) return t.term;
      if (start.isAfter(today) &&
          (upcoming == null || t.startDate.compareTo(upcoming.startDate) < 0)) {
        upcoming = t;
      }
      if (latest == null || t.startDate.compareTo(latest.startDate) > 0) {
        latest = t;
      }
    }
    return upcoming?.term ?? latest?.term ?? '';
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
      if (raw.isEmpty) continue;
      if (terms.length >= 16) break;
      if (!RegExp(r'^\d{22}').hasMatch(raw)) {
        throw const FormatException('教务处校历学期数据不完整');
      }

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

    final calendar = SchoolCalendar(currentTerm: currentTerm, terms: terms);
    if (!_validCalendar(calendar)) {
      throw const FormatException('教务处未返回有效校历，请稍后重试');
    }
    return calendar;
  }

  /// 从缓存加载指定学期的校历事件，缓存未命中时走网络并写入缓存。
  Future<CalTermEvents> loadOrFetchTermEvents(
    String termId, {
    bool useCache = true,
  }) async {
    final session = ApiClient.instance.captureSession();
    final request = ++_nextRequest;
    if (useCache || ApiClient.instance.usingCachedSession.value) {
      final cached = await CacheHelper.loadForKey<CalTermEvents>(
        SpKeys.cacheTermEventsMap,
        termId,
        (json) =>
            CalTermEvents.fromJson(Map<String, dynamic>.from(json as Map)),
      );
      session.check();
      if (cached != null && cached.termId == termId) return cached;
    }
    if (ApiClient.instance.usingCachedSession.value) {
      throw Exception('当前为缓存模式，暂无校历事件缓存');
    }

    final result = await getTermEvents(termId);
    session.check();
    if (request < (_eventWrites[termId] ?? 0)) return result;
    _eventWrites[termId] = request;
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

    final tables = doc.querySelectorAll('table');
    final tr = tables.length < 2 ? null : tables[1].querySelector('tbody > tr');
    final selected = doc.querySelector('select[name="xq"] option[selected]');
    if (selected != null && selected.attributes['value'] != termId) {
      throw const FormatException('教务处返回的校历学期与所选学期不一致');
    }
    // 早期学期可能没有日程表，须有对应学期的校历表单才能确认是空日程。
    if (tr == null || tr.querySelector('td') == null) {
      if (selected != null) return CalTermEvents(termId: termId, events: []);
      throw const FormatException('教务处未返回有效校历日程，请稍后重试');
    }

    final parts = tr.text.split('；');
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
}
