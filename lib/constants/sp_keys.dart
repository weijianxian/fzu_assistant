/// SharedPreferences 存储 key 常量
abstract final class SpKeys {
  static const welcomeCompleted = 'welcome_completed_v1';
  static const courseReminderEnabled = 'course_reminder_enabled';
  static const courseReminderMinutes = 'course_reminder_minutes';
  static const courseLiveUpdatesEnabled = 'course_live_updates_enabled';
  static const windowsCloseToTray = 'windows_close_to_tray';
  static const windowsWindowPlacement = 'windows_window_placement_v1';
  static const themeKey = 'theme_key';
  static const activeCustomTheme = 'active_custom_theme';
  static const themeMode = 'theme_mode';
  static const interfaceStyle = 'interface_style';
  static const localeKey = 'locale_key';
  static const selectedSemester = 'selected_semester';
  static const termsList = 'terms_list';
  static const cacheCoursesMap = 'cache_courses_map';
  static const cacheSchoolCalendar = 'cache_school_calendar';
  static const cacheTermEventsMap = 'cache_term_events_map';
  static const cacheExamRoomsMap = 'cache_exam_rooms_map';
  static const skipUpdateVersion = 'skip_update_version';
  static const skipUpdatesPermanently = 'skip_updates_permanently';
  static const siteInjectionEnabled = 'site_injection_enabled';
  static const showExamOnSchedule = 'show_exam_on_schedule';
  static const showNonCurrentWeekCourses = 'show_non_current_week_courses';
  static const hiddenCourseSessions = 'hidden_course_sessions';
  static const autoAdjustCourse = 'auto_adjust_course';
  static const west2AdjustmentsEnabled = 'west2_adjustments_enabled';
  static const west2AdjustmentsAccess = 'west2_adjustments_access';
  static const papersAccess = 'papers_access';
  static const cacheHolidayAdjustmentsMap = 'cache_holiday_adjustments_map';
  static const githubProxyEnabled = 'github_proxy_enabled';
  static const githubProxyBaseUrl = 'github_proxy_base_url';
  static const academicChanges = 'academic_changes_v1';

  /// 与登录账号绑定的缓存，登出/换号时必须清除。
  ///
  /// 这些缓存只按学期分片、不含账号维度，不清理会让新账号读到旧账号的数据。
  /// 校历（[cacheSchoolCalendar]、[cacheTermEventsMap]）是全校通用的，不在此列。
  static const userScopedCacheKeys = [
    cacheCoursesMap,
    cacheExamRoomsMap,
    academicChanges,
  ];
}
