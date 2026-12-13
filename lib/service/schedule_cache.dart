import 'package:fzu_assistant/common/utils/cache_helper.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/service/account_cache.dart';
import 'package:fzu_assistant/service/api/course_service.dart';

/// 本地课表的一次读取。缺失或损坏的学期不参与提醒、日历写入和小组件发布。
class ScheduleCache {
  ScheduleCache._(this.calendar, this.coursesByTerm, this.updatedAt);

  final SchoolCalendar calendar;
  final Map<String, List<Course>> coursesByTerm;
  final Map<String, int> updatedAt;

  static Future<ScheduleCache> load({
    required String? account,
    required bool useWest2Adjustments,
  }) async {
    final courseKey = AccountCache(account).courses;
    final inputs = await CacheHelper.loadMaps([
      SpKeys.cacheSchoolCalendar,
      courseKey,
      if (useWest2Adjustments) SpKeys.cacheHolidayAdjustmentsMap,
    ]);
    final calendar = inputs[SpKeys.cacheSchoolCalendar]!;
    return decode(
      calendar: calendar.isEmpty
          ? const SchoolCalendar(currentTerm: '', terms: [])
          : SchoolCalendar.fromJson(calendar),
      caches: inputs[courseKey]!,
      holidays: inputs[SpKeys.cacheHolidayAdjustmentsMap] ?? const {},
    );
  }

  static ScheduleCache decode({
    required SchoolCalendar calendar,
    required Map<String, dynamic> caches,
    required Map<String, dynamic> holidays,
  }) {
    final coursesByTerm = <String, List<Course>>{};
    final updatedAt = <String, int>{};
    for (final entry in caches.entries) {
      final cached = Course.cachedTerm(entry.value);
      if (cached == null) continue;
      final adjustments = holidays[entry.key];
      coursesByTerm[entry.key] = adjustments is List && adjustments.isNotEmpty
          ? CourseService.applyHolidayAdjustments(cached.courses, adjustments)
          : cached.courses;
      if (cached.updatedAt case final timestamp?) {
        updatedAt[entry.key] = timestamp;
      }
    }
    return ScheduleCache._(calendar, coursesByTerm, updatedAt);
  }

  DateTime? updatedFor(String term, DateTime now) {
    final time = updatedAt[term];
    if (time == null || time <= 0 || time > now.millisecondsSinceEpoch) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(time, isUtc: true);
  }
}
