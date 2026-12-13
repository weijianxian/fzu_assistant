import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fzu_assistant/common/utils/course_sessions.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/model/custom_course.dart';
import 'package:fzu_assistant/service/android_task_scheduler.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:fzu_assistant/service/api/session_expired_exception.dart';
import 'package:fzu_assistant/service/course_live_updates_controller.dart';
import 'package:fzu_assistant/service/custom_course_store.dart';
import 'package:fzu_assistant/service/schedule_cache.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:fzu_assistant/service/windows_course_notifications.dart';

/// Android 使用独立闹钟回调；Windows 使用现有前台/托盘进程。
class CourseReminderService {
  static final instance = CourseReminderService();
  static const channel = MethodChannel('com.weijx.fzu_assistant/reminders');
  static bool get androidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static bool get supported =>
      androidSupported || WindowsCourseNotifications.supported;
  final error = ValueNotifier<bool>(false);
  int _revision = 0;

  @visibleForTesting
  static bool matchesXiaomiDevice({String? manufacturer, String? brand}) {
    const names = {'xiaomi', 'redmi', 'poco'};
    String normalize(String? value) => value?.trim().toLowerCase() ?? '';
    return names.contains(normalize(manufacturer)) ||
        names.contains(normalize(brand));
  }

  Future<bool> isXiaomiDevice() async {
    if (!androidSupported) return false;
    try {
      final info = await channel.invokeMapMethod<String, dynamic>('deviceInfo');
      return matchesXiaomiDevice(
        manufacturer: info?['manufacturer'] as String?,
        brand: info?['brand'] as String?,
      );
    } on MissingPluginException {
      // Widget/unit tests and older hosts may not register this read-only method.
      return false;
    }
  }

  Future<Map<String, bool>> permissions() async {
    if (!androidSupported) return {'notifications': false, 'exact': false};
    final result = await channel.invokeMapMethod<String, bool>('permissions');
    return result ?? {'notifications': false, 'exact': false};
  }

  Future<void> requestPermission(String permission) async {
    if (androidSupported) {
      await channel.invokeMethod<void>(permission);
    }
  }

  Future<void> cancel() async {
    ++_revision;
    if (WindowsCourseNotifications.supported) {
      await WindowsCourseNotifications.instance.cancel();
    } else if (androidSupported) {
      try {
        await AndroidTaskScheduler.cancelAll();
      } catch (_) {
        // 本地任务代次优先撤销，系统通知清理失败时仍需完成账号切换。
        error.value = true;
      }
    }
  }

  Future<void> testNotification() async {
    if (WindowsCourseNotifications.supported) {
      await WindowsCourseNotifications.instance.testNotification(
        delay: const Duration(minutes: 1),
      );
      return;
    }
    if (!androidSupported) return;
    final status = await permissions();
    if (status['notifications'] != true || status['exact'] != true) {
      throw StateError(
        'Allow notifications and exact alarms in Settings first',
      );
    }
    await AndroidTaskScheduler.testNotification();
  }

  Future<void> sync(AppSettings settings) async {
    if (WindowsCourseNotifications.supported) {
      await WindowsCourseNotifications.instance.synchronize(settings);
      return;
    }
    if (!androidSupported) return;
    final revision = ++_revision;
    final session = ApiClient.instance.captureSession();
    final account = session.account;
    bool stale() {
      if (revision != _revision) return true;
      try {
        session.check();
        return false;
      } on SessionExpiredException {
        return true;
      }
    }

    try {
      if (stale()) return;
      if (!settings.courseReminderEnabled.value || account == null) {
        await AndroidTaskScheduler.replaceCoursePlans([]);
        if (!stale()) error.value = false;
        return;
      }
      final schedule = await ScheduleCache.load(
        account: account,
        useWest2Adjustments: settings.useWest2Adjustments,
      );
      final locale =
          settings.currentLocale ??
          WidgetsBinding.instance.platformDispatcher.locale;
      final l10n = await AppLocalizations.delegate.load(
        Locale(locale.languageCode == 'zh' ? 'zh' : 'en'),
      );
      final plans = buildPlans(
        settings: settings,
        account: account,
        l10n: l10n,
        schedule: schedule,
        now: DateTime.now().toUtc(),
        customCourses: CustomCourseStore.instance.value,
      );
      if (stale()) return;
      final status = await permissions();
      if (stale()) return;
      await AndroidTaskScheduler.replaceCoursePlans(
        status['notifications'] == true && status['exact'] == true ? plans : [],
      );
      if (!stale()) error.value = false;
    } catch (_) {
      if (!stale()) {
        error.value = true;
        // 失败时不继续使用可能属于旧课表的通知。
        try {
          await AndroidTaskScheduler.replaceCoursePlans([]);
        } catch (_) {
          /* 保留错误状态，由设置页提示重试。 */
        }
      }
    }
  }

  /// Shared Beijing-time plan builder for Android alarms and Windows toasts.
  static List<Map<String, Object>> buildPlans({
    required AppSettings settings,
    required String account,
    required AppLocalizations l10n,
    required ScheduleCache schedule,
    required DateTime now,
    List<CustomCourse> customCourses = const [],
  }) {
    final terms = schedule.calendar.terms;
    final coursesByTerm = <String, List<Course>>{
      for (final entry in schedule.coursesByTerm.entries)
        entry.key: [...entry.value],
    };
    for (final custom in customCourses) {
      if (custom.account == account) {
        coursesByTerm[custom.term]?.add(custom.toCourse());
      }
    }
    now = now.toUtc();
    final beijing = now.add(const Duration(hours: 8));
    final plans = <Map<String, Object>>[];
    for (var i = 0; i < 180; i++) {
      final day = DateTime.utc(beijing.year, beijing.month, beijing.day + i);
      final fire = day
          .add(Duration(minutes: settings.courseReminderMinutes.value))
          .subtract(const Duration(hours: 8));
      if (!fire.isAfter(now)) continue;
      final tomorrow = day.add(const Duration(days: 1));
      CalTerm? term;
      for (final candidate in terms) {
        final start = DateTime.tryParse(candidate.startDate);
        final end = DateTime.tryParse(candidate.endDate);
        if (start == null || end == null) continue;
        if (!tomorrow.isBefore(
              DateTime.utc(start.year, start.month, start.day),
            ) &&
            !tomorrow.isAfter(DateTime.utc(end.year, end.month, end.day))) {
          term = candidate;
          break;
        }
      }
      var body = l10n.courseReminderUnknown;
      final courses = coursesByTerm[term?.term];
      if (term != null && courses != null) {
        final monday = CourseService.getFirstMondayFromTerm(term);
        // 使用 UTC 的年月日计算校历周次，不受设备时区和夏令时影响。
        final offset = monday == null
            ? -1
            : tomorrow
                  .difference(
                    DateTime.utc(monday.year, monday.month, monday.day),
                  )
                  .inDays;
        final week = offset ~/ 7 + 1;
        if (offset >= 0 && week <= CourseService.totalScheduleWeeks) {
          final sessions = CourseSessions.forDay(
            courses: courses,
            week: week,
            weekday: tomorrow.weekday,
            autoAdjust: settings.autoAdjustCourse.value,
            account: account,
            term: term.term,
            hiddenSessions: settings.hiddenCourseSessions.value,
          );
          body = reminderBody(sessions, l10n);
        }
      }
      plans.add({
        'at': fire.millisecondsSinceEpoch,
        'title': l10n.courseReminderTitle,
        'body': body,
      });
    }
    return plans;
  }

  /// A nightly commit can replace the timetable after the alarm was armed.
  /// This path runs without an Activity or a foreground academic session.
  static Future<({String title, String body})?> reminderForAlarm(
    DateTime scheduledAt, {
    String fallbackLocale = 'system',
  }) async {
    var source = await CourseLiveUpdatesController.readSnapshot();
    if (source.generation?.isNotEmpty != true) return null;
    // Days start at Beijing midnight in the snapshot. Advancing the scheduled
    // instant by 24 hours selects tomorrow even for a delayed delivery.
    final tomorrow = scheduledAt.toUtc().add(const Duration(days: 1));
    for (var attempt = 0; attempt < 2; attempt++) {
      final schedule = _alarmSchedule(source.snapshot, fallbackLocale);
      if (schedule == null) return null;
      final l10n = await schedule.loadLocalizations();
      final courses = schedule.timelineAt(tomorrow)?.courses;
      final body = courses == null
          ? l10n.courseReminderUnknown
          : _firstCourses(
              courses.map(
                (c) => (
                  startClass: c.startClass,
                  name: c.name,
                  location: c.location,
                ),
              ),
              l10n,
            );
      final latest = await CourseLiveUpdatesController.readSnapshot();
      if (latest.generation != source.generation) return null;
      if (latest == source) {
        return (title: l10n.courseReminderTitle, body: body);
      }
      // A same-session refresh completed during decoding. Retry its snapshot.
      source = latest;
    }
    return null;
  }

  static CourseLiveUpdateSchedule? _alarmSchedule(String? raw, String locale) {
    // With a valid account generation an empty cache means unknown coverage.
    // A signed-out snapshot explicitly revokes delivery.
    final unknown = CourseLiveUpdateSchedule(days: const [], locale: locale);
    if (raw == null || raw.isEmpty) return unknown;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return unknown;
      if (json['signedIn'] == false) return null;
      return CourseLiveUpdateSchedule.fromJson(json, fallbackLocale: locale);
    } on FormatException {
      return unknown;
    } on TypeError {
      return unknown;
    }
  }

  static String reminderBody(
    List<CourseSession> sessions,
    AppLocalizations l10n,
  ) => _firstCourses(
    sessions.map(
      (s) =>
          (startClass: s.startClass, name: s.course.name, location: s.location),
    ),
    l10n,
  );

  static String _firstCourses(
    Iterable<({int startClass, String name, String location})> courses,
    AppLocalizations l10n,
  ) {
    if (courses.isEmpty) return l10n.courseReminderRest;
    final first = courses.first.startClass;
    return courses
        .where((s) => s.startClass == first)
        .map(
          (s) => l10n.courseReminderCourse(
            coursePeriodTimes[first - 1].$1,
            s.name,
            s.location,
          ),
        )
        .join('\n');
  }
}
