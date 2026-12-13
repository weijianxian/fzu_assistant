// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get welcomeTitle => 'Welcome to FZU Assistant';

  @override
  String get welcomeSchedule => 'View classes and exams by week';

  @override
  String get welcomeToolbox =>
      'Check grades, find empty classrooms, and book seats';

  @override
  String get welcomeCampusCode =>
      'Sign in with SSO to pay and enter the library';

  @override
  String get welcomeThemeTitle => 'Customize appearance';

  @override
  String get welcomePreferencesTitle => 'Schedule and web pages';

  @override
  String get welcomePlatformTitle => 'Background activity and notifications';

  @override
  String get welcomeLoginTitle => 'Sign in to academic services';

  @override
  String get welcomeSignedInDescription => 'Setup complete';

  @override
  String get welcomeMascotBlink => 'Make the mascot blink';

  @override
  String get welcomeReminderHelp =>
      'Reminders need notifications and exact alarms; your timetable is used after sign-in';

  @override
  String get welcomeReminderPaused =>
      'Permission missing; reminders are paused';

  @override
  String get welcomeBack => 'Back';

  @override
  String get welcomeNext => 'Continue';

  @override
  String get welcomeFinish => 'View schedule';

  @override
  String get welcomeSaveFailed => 'Couldn’t save your settings. Try again.';

  @override
  String get webdavSchemaVersion => 'Data schema version';

  @override
  String get webdavAppVersion => 'App version at backup';

  @override
  String get webdavAppVersionUnknown => 'Not recorded';

  @override
  String get webdavHistory => 'Snapshot history';

  @override
  String get webdavHistoryDescription => 'Preview and restore remote snapshots';

  @override
  String get webdavHistoryEmpty => 'No snapshots to restore';

  @override
  String get webdavHistoryRestore => 'Restore to this device';

  @override
  String get webdavHistoryRestoreDescription =>
      'Replace local settings and all accounts’ course records with this snapshot? A recovery point will be saved first. Upload manually to update the remote backup.';

  @override
  String get webdavLocalRecovery => 'Local recovery point';

  @override
  String get webdavLocalRecoveryDescription =>
      'Settings and course records saved before the last restore';

  @override
  String get webdavHistorySaved => 'Sync snapshot';

  @override
  String get webdavHistoryPrevious => 'Remote backup before replacement';

  @override
  String get webdavHistoryRecordedAt => 'Snapshot saved';

  @override
  String get windowsNotifications => 'Course notifications';

  @override
  String get windowsNotificationsDescription =>
      'Tomorrow’s courses and course live updates';

  @override
  String get windowsNotificationsHelp =>
      'Keep the app open for notifications, or turn on “Keep running after closing the window”';

  @override
  String get windowsNotificationsSystemHint =>
      'Windows notification settings and Do not disturb control banners and sounds';

  @override
  String get windowsCourseStages => 'Course live updates';

  @override
  String get windowsCourseStagesDescription =>
      'See upcoming classes, track progress and get notified when the session ends';

  @override
  String get windowsNotificationsSystemSettings =>
      'Windows notification settings';

  @override
  String get windowsNotificationsRefresh => 'Refresh notification schedule';

  @override
  String get windowsNotificationsNext => 'Next reminder';

  @override
  String get windowsBackground => 'Background activity';

  @override
  String get windowsBackgroundDescription =>
      'Keep receiving class notifications from the system tray';

  @override
  String get windowsBackgroundCloseToTray =>
      'Keep running after closing the window';

  @override
  String get windowsBackgroundHelp =>
      'Click the tray icon to restore the window, or right-click it to show the window or quit';

  @override
  String get windowsBackgroundReady =>
      'Tray ready; closing the window keeps the app running';

  @override
  String get windowsBackgroundDisabled => 'Closing the window quits the app';

  @override
  String get windowsBackgroundFailed =>
      'The tray or settings are unavailable; the window stays visible and closing it quits the app';

  @override
  String get windowsBackgroundUnsupported =>
      'The background tray is only available on Windows';

  @override
  String get windowsBackgroundRestore => 'Show window';

  @override
  String get windowsBackgroundExit => 'Quit';

  @override
  String get settingsAppSection => 'Application';

  @override
  String get settingsPlatformSection => 'Platform features';

  @override
  String get settingsCoursesSection => 'Courses';

  @override
  String get settingsSemesterSection => 'Semester';

  @override
  String get settingsDisplaySection => 'Color mode';

  @override
  String get settingsSyncSection => 'Sync settings';

  @override
  String get settingsSyncStatusSection => 'Sync status';

  @override
  String get settingsDataSection => 'Data management';

  @override
  String get settingsConnectionSection => 'Connection';

  @override
  String get settingsPermissionsSection => 'System permissions';

  @override
  String get settingsRefreshSection => 'Timetable updates';

  @override
  String get settingsManualSyncSection => 'Manual sync';

  @override
  String get settingsExportSection => 'Export settings';

  @override
  String get scheduleSync => 'Nightly timetable updates';

  @override
  String get scheduleSyncDescription =>
      'Also update widgets, plus your calendar if sync is on';

  @override
  String get scheduleSyncAlarmPurpose =>
      'Required only for automatic updates. You can sync manually anytime';

  @override
  String get scheduleSyncUpdated => 'Timetable updated';

  @override
  String get scheduleSyncUnsupported =>
      'Nightly timetable updates are only available on Android.';

  @override
  String get hiddenCourseManagement => 'Hidden classes';

  @override
  String get academicCachedSession =>
      'Can’t connect to academic services. Showing saved data.';

  @override
  String get accountManagement => 'Accounts';

  @override
  String get accountAcademic => 'Academic affairs';

  @override
  String get accountSso => 'Single sign-on (SSO)';

  @override
  String get accountSignedOut => 'Signed out';

  @override
  String get accountSsoDescription => 'Signed in';

  @override
  String get accountAcademicLogoutDescription =>
      'This device will forget your sign-in details and cached academic data. You’ll also sign out of SSO, Campus code, and the learning center. Custom courses and hidden classes are kept.';

  @override
  String get accountAdd => 'Add account';

  @override
  String get accountSwitch => 'Switch account';

  @override
  String get accountSaved => 'Saved accounts';

  @override
  String get accountRemove => 'Remove account';

  @override
  String accountRemoveLabel(String account) {
    return 'Remove account $account';
  }

  @override
  String accountRemoveDescription(String account) {
    return 'This removes saved sign-in details, academic cache, and SSO sessions for $account from this device. Custom courses and hidden classes are kept.';
  }

  @override
  String get accountLoginRequired => 'Sign in again';

  @override
  String get accountSwitching => 'Switching accounts';

  @override
  String get campusSwipeHint => 'Swipe up for the library entry code';

  @override
  String get campusCode => 'Campus code';

  @override
  String get campusPayCode => 'Payment code';

  @override
  String get campusLibraryCode => 'Library entry code';

  @override
  String get campusLibraryCodeHint =>
      'Scan the QR code or barcode at the library gate';

  @override
  String get appName => 'FZU Assistant';

  @override
  String get navSchedule => 'Schedule';

  @override
  String get navToolbox => 'Tools';

  @override
  String get toolboxEmptyRoomTitle => 'Empty rooms';

  @override
  String get toolboxJobFairTitle => 'Job fairs';

  @override
  String get toolboxClassroomUsageTitle => 'Room usage';

  @override
  String get toolboxAcademicShortcutsTitle => 'Academics';

  @override
  String get toolboxSearch => 'Search tools and services';

  @override
  String get toolboxSearchEmpty => 'No matching tools or services';

  @override
  String get navMy => 'Profile';

  @override
  String get retry => 'Retry';

  @override
  String loadingFailed(String error) {
    return 'Couldn’t load data. $error';
  }

  @override
  String get noData => 'No data';

  @override
  String dataUpdatedAt(String time) {
    return 'Updated at $time';
  }

  @override
  String get studentId => 'Student ID';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get captcha => 'Verification code';

  @override
  String get getCaptcha => 'Get code';

  @override
  String get refreshCaptcha => 'Refresh code';

  @override
  String get accountSignInAndSwitch => 'Sign in and switch accounts';

  @override
  String get academicReconnectFailed =>
      'Still unable to connect. Try again later.';

  @override
  String get scheduleInstructor => 'Instructor';

  @override
  String get scheduleLocation => 'Location';

  @override
  String get scheduleCredits => 'Credits';

  @override
  String get scheduleExamTime => 'Exam time';

  @override
  String get scheduleNotes => 'Notes';

  @override
  String get scheduleCourseType => 'Course type';

  @override
  String get scheduleAssessment => 'Assessment';

  @override
  String get scheduleSyllabus => 'Syllabus';

  @override
  String get scheduleTeachingPlan => 'Teaching plan';

  @override
  String get accountAcademicLogout => 'Sign out of academic services';

  @override
  String get webViewSsoFailed => 'Couldn’t sign in to this page with SSO';

  @override
  String get editorFormatJson => 'Format JSON';

  @override
  String get accountListFailed => 'Couldn’t load saved accounts';

  @override
  String get connectionFailed =>
      'Can’t reach the server. Check your connection and try again.';

  @override
  String get requestTimedOut => 'The request timed out. Try again.';

  @override
  String get requestFailed => 'Can’t complete the request. Try again later.';

  @override
  String get login => 'Sign in';

  @override
  String get loginValidationError =>
      'Enter your student ID, password, and verification code';

  @override
  String get captchaFetchFailed => 'Couldn’t load the code. Try again.';

  @override
  String weekN(int week) {
    return 'Week $week';
  }

  @override
  String get thisWeek => 'This week';

  @override
  String get noScheduleData => 'No schedule available';

  @override
  String get scheduleRefreshFailed =>
      'Couldn’t refresh the schedule. Showing saved classes.';

  @override
  String get monday => 'Mon';

  @override
  String get tuesday => 'Tue';

  @override
  String get wednesday => 'Wed';

  @override
  String get thursday => 'Thu';

  @override
  String get friday => 'Fri';

  @override
  String get saturday => 'Sat';

  @override
  String get sunday => 'Sun';

  @override
  String get college => 'College';

  @override
  String get major => 'Major';

  @override
  String get grade => 'Cohort';

  @override
  String get calendar => 'Academic calendar';

  @override
  String get themeSettings => 'Appearance';

  @override
  String get themeSettingsSubtitle => 'Color mode, interface style and themes';

  @override
  String get settings => 'Settings';

  @override
  String get homeSettings => 'Timetable settings';

  @override
  String get homeSettingsSubtitle => 'Semester, courses and timetable display';

  @override
  String get generalSettings => 'General settings';

  @override
  String get generalSettingsSubtitle => 'Language and web page layout';

  @override
  String get advancedSettings => 'Advanced settings';

  @override
  String get advancedSettingsSubtitle => 'GitHub download proxy';

  @override
  String get githubProxy => 'GitHub proxy';

  @override
  String get githubProxyDescription =>
      'Use for app updates and other GitHub downloads';

  @override
  String get githubProxyBaseUrl => 'Proxy URL';

  @override
  String get githubProxyBaseUrlDescription =>
      'Enter a GitHub download proxy such as https://gh-proxy.org/.';

  @override
  String get webEnhancement => 'Improve web page layout';

  @override
  String get about => 'About';

  @override
  String get logout => 'Sign out';

  @override
  String get language => 'Language';

  @override
  String get chinese => '中文';

  @override
  String get english => 'English';

  @override
  String get gradesAndCredits => 'Grades & Credits';

  @override
  String get examsAndRooms => 'Exams & Rooms';

  @override
  String get campusInfo => 'Campus Info';

  @override
  String get gpaInfo => 'GPA';

  @override
  String get gpaInfoSubtitle => 'View GPA ranking data';

  @override
  String get marksQuery => 'Grades';

  @override
  String get marksQuerySubtitle => 'View all course grades';

  @override
  String get unifiedExam => 'Exam Scores';

  @override
  String get unifiedExamSubtitle => 'CET / Provincial Computer Exam';

  @override
  String get examRoom => 'Exam Rooms';

  @override
  String get examRoomSubtitle => 'View exam schedule and room info';

  @override
  String get creditStats => 'Credits';

  @override
  String get creditStatsSubtitle => 'View credit completion progress';

  @override
  String get noGpaData => 'No GPA data';

  @override
  String get dataParseError => 'Data parse error';

  @override
  String get noMarksData => 'No grade data';

  @override
  String get unknownSemester => 'Unknown semester';

  @override
  String courseCount(int count) {
    return '$count courses';
  }

  @override
  String creditsTag(String credits) {
    return 'Credits $credits';
  }

  @override
  String gpaTag(String gpa) {
    return 'GPA $gpa';
  }

  @override
  String get noUnifiedExamData => 'No exam scores';

  @override
  String get cetScores => 'CET Scores';

  @override
  String get provincialComputerScores => 'Provincial Computer Exam';

  @override
  String get noExamRoomInfo => 'No exam room info';

  @override
  String get examTaken => 'Taken';

  @override
  String creditSuffix(String credit) {
    return '$credit credits';
  }

  @override
  String get noCreditData => 'No credit data';

  @override
  String get appearance => 'Appearance';

  @override
  String get followSystem => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get themeColor => 'Theme Color';

  @override
  String get interfaceStyle => 'Interface style';

  @override
  String get interfaceStyleClassic => 'Classic list';

  @override
  String get interfaceStyleClassicDescription => 'A flat list without cards';

  @override
  String get interfaceStyleCards => 'Card groups';

  @override
  String get interfaceStyleCardsDescription =>
      'Small gaps between rows in a group';

  @override
  String get interfaceStyleContinuousCards => 'Continuous cards';

  @override
  String get interfaceStyleContinuousCardsDescription =>
      'One card per group with no gaps between rows';

  @override
  String get themeDynamic => 'Dynamic Color';

  @override
  String get themeDeepPurple => 'Deep Purple';

  @override
  String get themeBlue => 'Blue';

  @override
  String get themeTeal => 'Teal';

  @override
  String get themeGreen => 'Green';

  @override
  String get themeOrange => 'Orange';

  @override
  String get themeRed => 'Red';

  @override
  String get themePink => 'Pink';

  @override
  String get themeIndigo => 'Indigo';

  @override
  String get themeBrown => 'Brown';

  @override
  String get noCalendarData => 'No academic calendar available';

  @override
  String academicYearTerm(String startYear, String endYear, String term) {
    return '$startYear–$endYear, Term $term';
  }

  @override
  String get current => 'Current';

  @override
  String get noScheduleEvents => 'No events this term';

  @override
  String get openSourceUrl => 'View source on GitHub';

  @override
  String get contributors => 'Contributors';

  @override
  String commitCount(int count) {
    return '$count commits';
  }

  @override
  String get emptyClassroom => 'Empty Rooms';

  @override
  String get emptyClassroomSubtitle => 'Find available classrooms';

  @override
  String get noEmptyRoomData => 'No available rooms';

  @override
  String get selectDate => 'Select date';

  @override
  String get selectCampus => 'Select campus';

  @override
  String get startPeriod => 'Start period';

  @override
  String get endPeriod => 'End period';

  @override
  String get query => 'Search';

  @override
  String get officeNotice => 'Office Notices';

  @override
  String get officeNoticeSubtitle => 'View academic office notices';

  @override
  String get noNoticeData => 'No notices';

  @override
  String get noticeOpenOriginal => 'View original';

  @override
  String get noticeReadAtSource =>
      'Open the original notice to read the full content';

  @override
  String get noticeLinkFailed => 'Could not open link';

  @override
  String pageN(int page) {
    return 'Page $page';
  }

  @override
  String totalPages(int total) {
    return '$total pages total';
  }

  @override
  String get openInBrowser => 'Open in browser';

  @override
  String get webView => 'Web page';

  @override
  String get webViewDisableCssInjection => 'Turn off web enhancements';

  @override
  String get webViewEnableCssInjection => 'Turn on web enhancements';

  @override
  String get webViewInjectionRefreshPrompt =>
      'Reload the page to apply this change. You may lose unsaved edits.';

  @override
  String get sslWarning =>
      'Connection blocked because the site’s certificate couldn’t be verified.';

  @override
  String get refresh => 'Refresh';

  @override
  String get reset => 'Reset';

  @override
  String get copyLink => 'Copy link';

  @override
  String get copied => 'Copied';

  @override
  String get clearCookies => 'Clear all web cookies';

  @override
  String get selectSemester => 'Select semester';

  @override
  String get autoSemester => 'Auto (current semester)';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get newVersionAvailable => 'Update available';

  @override
  String get skipThisVersion => 'Skip this version';

  @override
  String get skipUpdatesPermanently => 'Stop update reminders';

  @override
  String get downloadUpdate => 'Open download page';

  @override
  String get installUpdate => 'Download and install';

  @override
  String get updateNoCompatiblePackage =>
      'No compatible installer found. Opening the download page.';

  @override
  String get updateInstallPermissionRequired =>
      'Allow installation of unknown apps, then select Download and install again.';

  @override
  String get updateDownloadFailed => 'Failed to download update';

  @override
  String get updateInstallFailed => 'Couldn’t open the installer';

  @override
  String get updateOpeningInstaller => 'Opening installer';

  @override
  String get alreadyLatest => 'No updates found';

  @override
  String get updateCheckFailed =>
      'Couldn’t check for updates. Try again later.';

  @override
  String get showExamOnSchedule => 'Show exams on schedule';

  @override
  String get west2AdjustmentsEnabled => 'Schedule changes from west2 online';

  @override
  String get west2AdjustmentsDescription =>
      'Adds campus-wide changes. Official notices take precedence';

  @override
  String get autoAdjustCourse => 'Auto adjust courses';

  @override
  String get autoAdjustCourseDescription =>
      'Adjust the timetable using official course change records';

  @override
  String get evaluation => 'One-Key Evaluation';

  @override
  String get evaluationSubtitle => 'Evaluate your teachers and textbooks';

  @override
  String get noEvaluationData => 'No courses to evaluate';

  @override
  String get evalTabXqxk => 'Course Selection';

  @override
  String get textbookEvaluation => 'Textbook evaluation';

  @override
  String get fillTeacherEvaluations => 'Fill teacher evaluations';

  @override
  String textbookDimension(String dimension) {
    String _temp0 = intl.Intl.selectLogic(dimension, {
      'alignment': 'Alignment with the course',
      'suitability': 'Suitability of content',
      'editing': 'Editing and printing quality',
      'price': 'Value for money',
      'other': 'Overall satisfaction',
    });
    return '$_temp0';
  }

  @override
  String textbookRating(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'verySatisfied': 'Very satisfied',
      'satisfied': 'Satisfied',
      'mostlySatisfied': 'Mostly satisfied',
      'other': 'Dissatisfied',
    });
    return '$_temp0';
  }

  @override
  String get textbookSuggestion => 'Suggestions (optional)';

  @override
  String evaluationCount(int count) {
    return '$count evaluations';
  }

  @override
  String get evalTabScore => 'Grade Query';

  @override
  String get evalScoreHint => 'Score (0-100)';

  @override
  String get evalSelectComment => 'Select comment';

  @override
  String get evalCustomComment => 'Custom';

  @override
  String get evalCustomHint => 'Write your own comment';

  @override
  String get evalSubmit => 'Submit';

  @override
  String get evalSubmitAll => 'Submit completed evaluations';

  @override
  String get evalFillCaptcha => 'Enter Captcha';

  @override
  String get evalCaptchaRequired => 'Captcha cannot be empty';

  @override
  String get evalCaptchaError => 'Incorrect captcha';

  @override
  String get evalSuccess => 'Evaluation submitted!';

  @override
  String evalScoreRequired(String course) {
    return 'Score not filled for $course';
  }

  @override
  String evalCommentRequired(String course) {
    return 'Comment not filled for $course';
  }

  @override
  String get evalRefreshCaptcha => 'Refresh captcha';

  @override
  String get evalNotAvailable => 'There are no courses awaiting evaluation.';

  @override
  String get evalNoFilled => 'Please fill in evaluation content first';

  @override
  String evalSubmitFailed(String error) {
    return 'Evaluation failed: $error';
  }

  @override
  String classPeriod(int period) {
    return 'Period $period';
  }

  @override
  String classPeriodRange(int start, int end) {
    return 'Periods $start-$end';
  }

  @override
  String get adjustedMark => '[Adjusted] ';

  @override
  String get windowMinimize => 'Minimize';

  @override
  String get windowMaximize => 'Maximize';

  @override
  String get windowRestore => 'Restore window';

  @override
  String get windowClose => 'Close window';

  @override
  String get profileInfo => 'Profile';

  @override
  String get scheduleMorning => 'Morning';

  @override
  String get scheduleAfternoon => 'Afternoon';

  @override
  String get scheduleEvening => 'Evening';

  @override
  String get scheduleExamMark => '[Exam] ';

  @override
  String get schedulePreviousWeek => 'Previous week';

  @override
  String get scheduleNextWeek => 'Next week';

  @override
  String get showNonCurrentWeekCourses => 'Show courses from other weeks';

  @override
  String get showNonCurrentWeekCoursesDescription =>
      'Show faded courses from other weeks in free timetable slots';

  @override
  String get nonCurrentWeekMark => '[Other week] ';

  @override
  String get academicShortcuts => 'Academic shortcuts';

  @override
  String get academicShortcutsSubtitle =>
      'Course selection, applications, student cards and graduation projects';

  @override
  String get openOriginalAcademicPage => 'Open original website';

  @override
  String get academicPageUnavailable =>
      'This page could not be parsed. Open the original website to view it.';

  @override
  String get academicPageActionsHint =>
      'Complete actions on the original website.';

  @override
  String get academicPageNoContent =>
      'No readable content was found. Open the original website to view it.';

  @override
  String get courseSelection => 'Course selection';

  @override
  String get campusElectiveSelection => 'University electives';

  @override
  String get retakeSelection => 'Retake courses';

  @override
  String get minorSelection => 'Minor courses';

  @override
  String get specialSupplementarySelection =>
      'Special supplementary enrollment';

  @override
  String get academicApplications => 'Academic applications';

  @override
  String get majorTransferApplication => 'Change major';

  @override
  String get examDeferralApplication => 'Defer an exam';

  @override
  String get courseExemptionApplication => 'Course exemption';

  @override
  String get minorApplication => 'Apply for a minor';

  @override
  String get classroomApplication => 'Request a classroom';

  @override
  String get creditRecognition => 'Credit recognition';

  @override
  String get majorAllocation => 'Major allocation';

  @override
  String get electiveCreditConversion => 'Convert elective credits';

  @override
  String get jiaxiLectures => 'Jiaxi lectures';

  @override
  String get skipCourseSession => 'Hide this class';

  @override
  String get skipCourseSessionDescription =>
      'Hide only this session. Restore it in Timetable settings';

  @override
  String get hiddenCourseSessions => 'Hidden classes';

  @override
  String get hiddenCourseSessionsDescription =>
      'Restore classes hidden for this account';

  @override
  String get noHiddenCourseSessions => 'No hidden classes';

  @override
  String get restoreCourseSession => 'Restore this class';

  @override
  String get restoreAllCourseSessions => 'Restore all';

  @override
  String get learningCenter => 'Learning center';

  @override
  String get ssoLogin => 'Sign in with SSO';

  @override
  String get ssoLoginDescription =>
      'Use your FZU SSO account. The app won’t save your password';

  @override
  String get ssoSmsVerification => 'SMS verification';

  @override
  String get ssoSendSms => 'Send';

  @override
  String get ssoSmsSending => 'Sending';

  @override
  String get ssoSmsRateLimited =>
      'Too many requests. Try again when the countdown ends.';

  @override
  String get ssoResendSms => 'Resend';

  @override
  String ssoSmsResendIn(int seconds) {
    return '${seconds}s';
  }

  @override
  String ssoSmsRecipient(String phone) {
    return 'The code will be sent to $phone';
  }

  @override
  String ssoSmsSentTo(String phone) {
    return 'Code sent to $phone';
  }

  @override
  String get ssoSmsCode => '6-digit code';

  @override
  String get ssoVerifySms => 'Verify';

  @override
  String get ssoLogout => 'Sign out of SSO';

  @override
  String get ssoLogoutDescription =>
      'You’ll also sign out of Campus code and the learning center. You’ll stay signed in to academic services.';

  @override
  String get ssoSessionExpired =>
      'Your session expired. Sign in and try again.';

  @override
  String get learningReserve => 'Reserve a seat';

  @override
  String get learningReserveSubtitle =>
      'Find available seats and reserve study time';

  @override
  String get learningAppointments => 'My reservations';

  @override
  String get learningInstructions =>
      'Reserve a seat on floors 4–5 of Jinjiang Building, scan to check in and check out before leaving.';

  @override
  String get learningCancel => 'Cancel';

  @override
  String get learningConfirm => 'Confirm';

  @override
  String get learningSelectPeriod =>
      'Choose date, time and floor (08:00–22:30, up to 4 hours)';

  @override
  String get learningBegin => 'Start time';

  @override
  String get learningEnd => 'End time';

  @override
  String learningFloor(String floor) {
    return 'Floor $floor';
  }

  @override
  String learningSeatLabel(String floor, String seat) {
    return 'Floor $floor · Seat $seat';
  }

  @override
  String get learningAvailable => 'Available';

  @override
  String get learningOccupied => 'Occupied';

  @override
  String get learningSeatTimes => 'Daily seat availability';

  @override
  String get learningReserved => 'View your reservation and check in on time.';

  @override
  String get learningSeatList => 'Seats';

  @override
  String learningSeatArea(String area) {
    return 'Area $area';
  }

  @override
  String get learningOtherArea => 'Other';

  @override
  String get learningSeatGuide => 'Seat guide';

  @override
  String get learningSingleSeat => 'Single seats';

  @override
  String get learningSharedSeat => 'Shared seats';

  @override
  String get learningSofaSeat => 'Sofa seats';

  @override
  String get learningSharedAndSofaSeat => 'Shared and sofa seats';

  @override
  String learningAreaSummary(int available, int occupied) {
    return 'Available $available · Occupied $occupied';
  }

  @override
  String get learningNoSeats => 'Try another time to find available seats.';

  @override
  String get learningSeatLegend =>
      'Select an available seat or tap an occupied one for its daily availability.';

  @override
  String get learningSignOut => 'Check out';

  @override
  String get learningCancelAppointment => 'Cancel reservation';

  @override
  String get learningActionSucceeded => 'Operation succeeded';

  @override
  String get learningUpcoming => 'Upcoming';

  @override
  String get learningPending => 'Awaiting check-in';

  @override
  String get learningSignedIn => 'Checked in';

  @override
  String get learningMissed => 'Missed check-in';

  @override
  String get learningCancelled => 'Cancelled';

  @override
  String get learningCompleted => 'Completed';

  @override
  String get learningUnknown => 'Unknown';

  @override
  String learningAppointmentTitle(String floor, String seat) {
    return 'Floor $floor · $seat';
  }

  @override
  String get learningNoAppointments => 'No reservations';

  @override
  String get learningLoadMore => 'Load more';

  @override
  String get learningScanSignIn => 'Scan to check in';

  @override
  String get learningScannerUnsupported =>
      'On-site scanning requires Android, iOS or macOS.';

  @override
  String get learningCameraError =>
      'Check camera access and reopen the scanner.';

  @override
  String get learningInvalidQr => 'Scan a valid on-site check-in code.';

  @override
  String get learningScanHint => 'Scan the on-site check-in code';

  @override
  String get courseReminderTitle => 'Tomorrow’s classes';

  @override
  String get courseReminderDescription =>
      'Find out when tomorrow’s classes start or if you have the day off';

  @override
  String get courseReminderUnknown =>
      'Refresh the timetable and academic calendar to view tomorrow’s classes.';

  @override
  String get courseReminderRest =>
      'No classes tomorrow, so enjoy your day off!';

  @override
  String courseReminderCourse(String time, String course, String location) {
    return 'First class tomorrow: $time · $course · $location';
  }

  @override
  String get reminderTime => 'Reminder time';

  @override
  String reminderBeijingTime(String time) {
    return '$time Beijing time (UTC+8)';
  }

  @override
  String get reminderPermissionsRequired =>
      'Allow notifications and exact alarms before enabling reminders.';

  @override
  String get reminderNotificationPermission => 'Notifications';

  @override
  String get reminderExactPermission => 'Exact alarms';

  @override
  String get reminderPermissionGranted => 'Allowed';

  @override
  String get reminderPermissionDenied => 'Not allowed';

  @override
  String get reminderPermissionLoading => 'Checking permission';

  @override
  String get reminderFailed => 'Couldn’t set reminders. Check permissions.';

  @override
  String get permissionManagement => 'Permission management';

  @override
  String get permissionManagementSubtitle =>
      'See what each permission allows and check access';

  @override
  String get permissionManagementDescription =>
      'View permission details in system settings';

  @override
  String get appPermissionSettings => 'Open app settings';

  @override
  String get permissionSettingsFailed => 'Couldn’t open system settings';

  @override
  String get permissionLoadFailed => 'Couldn’t check permissions';

  @override
  String get permissionAllowed => 'Allowed';

  @override
  String get permissionNotAllowed => 'Not allowed';

  @override
  String get permissionSpecial => 'Special access';

  @override
  String get permissionRuntime => 'Runtime permission';

  @override
  String get permissionInstall => 'Install-time permission';

  @override
  String get reminderNotificationStyle => 'Notification style';

  @override
  String get reminderNotificationStyleDescription =>
      'Lock screen, sounds and banners';

  @override
  String get permissionPurposeNotifications =>
      'Send class reminders and scheduled notifications';

  @override
  String get permissionPurposeLiveUpdates =>
      'Show class progress in the status bar and on the lock screen';

  @override
  String get permissionPurposeAlarms =>
      'Send class notifications or update your timetable on time';

  @override
  String get permissionPurposeCamera =>
      'Scan learning center check-in QR codes';

  @override
  String get permissionPurposeLocation =>
      'Share your location with the evening check-in page to verify you’re in range';

  @override
  String get permissionNameCoarseLocation => 'Approximate location';

  @override
  String get permissionNameFineLocation => 'Precise location';

  @override
  String get permissionPurposeInstall => 'Install app updates';

  @override
  String get permissionPurposeInternet =>
      'Load your timetable, grades and campus services';

  @override
  String get permissionPurposeWake =>
      'Keep the device awake during background tasks';

  @override
  String get permissionPurposeBoot =>
      'Restore reminders and automatic updates after a restart';

  @override
  String get courseReminderSettings => 'First class reminder';

  @override
  String get permissionNameNotifications => 'Notifications';

  @override
  String get permissionNameLiveUpdates => 'Live Updates';

  @override
  String get permissionNameAlarms => 'Exact alarms';

  @override
  String get permissionNameCamera => 'Camera';

  @override
  String get permissionNameInstall => 'Install apps';

  @override
  String get permissionNameInternet => 'Internet access';

  @override
  String get permissionNameWake => 'Keep awake';

  @override
  String get permissionNameBoot => 'Device restart';

  @override
  String get thirdPartyServices => 'Third-party services';

  @override
  String get thirdPartyDescription =>
      'Schedule changes and past papers from west2 online';

  @override
  String get thirdPartyDisabled =>
      'Enable this feature in third-party services.';

  @override
  String get accessTip => 'Ask';

  @override
  String get accessAllow => 'Enable';

  @override
  String get accessHide => 'Hide';

  @override
  String get pastPapers => 'Past papers';

  @override
  String get pastPapersDescription =>
      'Get past-paper listings and download links from west2 online';

  @override
  String get campusServices => 'Campus services';

  @override
  String get campusServicesDescription =>
      'Open official university services when needed; services requiring sign-in reuse university SSO.';

  @override
  String get campusDormRepair => 'Dorm repairs';

  @override
  String get campusReservations => 'Campus reservations';

  @override
  String get campusLibraryReservation => 'Library reservations';

  @override
  String get campusLostAndFound => 'Lost and found';

  @override
  String get campusAttendance => 'Evening attendance';

  @override
  String get campusElectricBike => 'Electric bike management';

  @override
  String get campusYiban => 'Yiban campus services';

  @override
  String get webViewLoadError => 'Could not load webpage';

  @override
  String get customCourses => 'Custom courses';

  @override
  String get customCoursesDescription =>
      'Manage this account’s courses by semester';

  @override
  String get customCoursesEmpty => 'No custom courses this semester';

  @override
  String get customCourseAdd => 'Add course';

  @override
  String get customCourseEdit => 'Edit course';

  @override
  String get customCourseDelete => 'Delete course';

  @override
  String get customCourseSave => 'Save course';

  @override
  String get customCourseName => 'Course name';

  @override
  String get customCourseTeacher => 'Teacher (optional)';

  @override
  String get customCourseLocation => 'Location (optional)';

  @override
  String get customCourseRemark => 'Notes (optional)';

  @override
  String get customCourseWeekday => 'Day of week';

  @override
  String get customCourseStartWeek => 'First week';

  @override
  String get customCourseEndWeek => 'Last week';

  @override
  String get customCourseRepeat => 'Repeat';

  @override
  String get customCourseEveryWeek => 'Every week';

  @override
  String get customCourseOddWeeks => 'Odd weeks';

  @override
  String get customCourseEvenWeeks => 'Even weeks';

  @override
  String get customCourseColor => 'Course color';

  @override
  String get customCourseNameRequired => 'Enter a course name';

  @override
  String get customCourseTermHint => '6-digit semester ID, e.g. 202601';

  @override
  String get customCourseTermInvalid => 'Enter a 6-digit semester ID';

  @override
  String get customCourseRangeInvalid =>
      'The last week and period can’t come before the first';

  @override
  String get customCourseLoginRequired =>
      'Sign in to your academic account to manage courses';

  @override
  String get webdavAutoSync => 'Sync when opening or returning to the app';

  @override
  String get webdavAutoSyncDescription =>
      'If both copies change, choose whether to upload or download';

  @override
  String get webdavAutoSyncConflict =>
      'Data differs on both sides; open WebDAV to choose upload or download.';

  @override
  String get webdavAutoSyncManualUpload =>
      'This server cannot protect against conflicting uploads; upload manually in WebDAV.';

  @override
  String get webdavAutoSyncFailed =>
      'Automatic sync failed; check the connection in WebDAV settings.';

  @override
  String get webdavTestConnection => 'Test connection';

  @override
  String get webdavTestDescription =>
      'The test creates missing folders and temporarily writes, reads and deletes a file.';

  @override
  String get webdavConnectionValid =>
      'Read and write access verified. Test file deleted.';

  @override
  String get webdavSync => 'WebDAV sync';

  @override
  String get webdavDescription =>
      'Sync settings and course records without sign-in details or cached data';

  @override
  String get webdavDirectory => 'Sync folder URL';

  @override
  String get webdavDirectoryHint => 'Uploads create missing folders';

  @override
  String get webdavUsername => 'Username';

  @override
  String get webdavSave => 'Test and save';

  @override
  String get webdavSaved => 'Connected and saved settings';

  @override
  String get webdavUpload => 'Upload to WebDAV';

  @override
  String get webdavDownload => 'Download and replace local data';

  @override
  String get webdavUploaded => 'Backup uploaded';

  @override
  String get webdavDownloaded => 'Settings and course records restored';

  @override
  String get webdavCreateDescription =>
      'Upload this device’s settings and all accounts’ custom courses and hidden classes to this folder?';

  @override
  String get webdavUploadDescription =>
      'Replace the remote backup below with this device’s settings and course records for all accounts?';

  @override
  String get webdavDownloadDescription =>
      'Replace local settings and all accounts’ custom courses and hidden classes with this backup? You’ll stay signed in.';

  @override
  String get webdavRemoteUpdated => 'Backup time';

  @override
  String get webdavCustomCourses => 'Custom courses';

  @override
  String get webdavHiddenCourses => 'Hidden classes';

  @override
  String get webdavNotFound => 'No backup in this folder. Upload one first.';

  @override
  String get webdavCancel => 'Cancel';

  @override
  String get webdavConfirm => 'Replace remote backup';

  @override
  String get cultivatePlan => 'Curriculum plan';

  @override
  String get cultivatePlanDescription =>
      'Find the official plan for your cohort, college and major';

  @override
  String get selectPlanManually => 'Select a plan on the academic website';

  @override
  String get studentCardServices => 'Student card services';

  @override
  String get replaceStudentCard => 'Replace student card';

  @override
  String get replaceSupplementaryCard => 'Replace supplementary card';

  @override
  String get changeTravelRoute => 'Change travel route';

  @override
  String get graduationProject => 'Graduation project / thesis';

  @override
  String get papersHidden => 'Past papers are hidden';

  @override
  String get papersSearch => 'Search this folder';

  @override
  String get papersRoot => 'Paper library';

  @override
  String get papersParent => 'Go to parent folder';

  @override
  String get papersEmpty => 'No matching papers or folders';

  @override
  String get papersOpenDescription =>
      'View or download the paper in your browser, or copy its link.';

  @override
  String get papersOpenFailed =>
      'Copy the link and open it manually in your browser.';

  @override
  String get utilityPayment => 'Utility payments';

  @override
  String get utilityDescription =>
      'Choose a campus to view and pay dormitory utility bills in the CCB app.';

  @override
  String get utilityMobileRequired =>
      'Dormitory utility payments require the China Construction Bank app on an Android phone or iPhone.';

  @override
  String get utilityCampusQishan => 'Qishan campus';

  @override
  String get utilityCampusTongpan => 'Tongpan campus';

  @override
  String get utilityCampusJinjiang => 'Jinjiang campus';

  @override
  String get utilityCampusYishan => 'Yishan campus';

  @override
  String get utilityOpenFailed => 'Cannot open the CCB app';

  @override
  String get utilityInstallDescription =>
      'Install the CCB app or copy the payment link to try again.';

  @override
  String get utilityClose => 'Close';

  @override
  String get utilityCopyLink => 'Copy payment link';

  @override
  String get utilityCopied => 'Payment link copied';

  @override
  String get utilityInstall => 'Get the CCB app';

  @override
  String get utilityDownloadFailed =>
      'Search your app store for China Construction Bank.';

  @override
  String get reminderXiaomiNotice => 'Xiaomi may block reminders';

  @override
  String get reminderXiaomiDescription =>
      'MIUI and HyperOS may block class reminders in the background';

  @override
  String get gradesSummaryTitle => 'Semester summary';

  @override
  String get gradesSummaryTotalCredits => 'Total credits';

  @override
  String get gradesSummaryHighestScore => 'Highest grade';

  @override
  String get gradesSummaryEstimatedGpa => 'Estimated GPA';

  @override
  String get gradesSummaryMissingValue => 'Missing';

  @override
  String get gradesSummaryNoGpa => 'No eligible courses';

  @override
  String get gradesSummaryIncompleteGpa =>
      'Some course credits or GPAs are missing. An estimate is unavailable.';

  @override
  String get gradesSummaryIncompleteCredits =>
      'Some course credits are missing. Total credits includes known values only.';

  @override
  String get gradesSummaryGpaNote =>
      'Credit-weighted estimate for reference. Official academic records take precedence.';

  @override
  String get gradesSummaryRules =>
      'Graded make-up exams replace original records; each course counts once. Excluded categories, second majors and pass/fail courses do not contribute to GPA.';

  @override
  String get gradesMissingGpa => 'GPA missing';

  @override
  String get campusServicesLife => 'Living and housing';

  @override
  String get campusServicesBookings => 'Spaces and reservations';

  @override
  String get campusServicesGrowth => 'Learning and activities';

  @override
  String get campusServicesOffice => 'Information and services';

  @override
  String get campusServicesNetwork => 'Maps and campus network';

  @override
  String get campusDormRepairDescription =>
      'Report dorm facility problems and check repair progress.';

  @override
  String get campusReservationsDescription =>
      'Make reservations through the university booking platform.';

  @override
  String get campusLibraryReservationDescription =>
      'Find and reserve library seats.';

  @override
  String get campusLostAndFoundDescription =>
      'Post and browse lost and found items on campus.';

  @override
  String get campusAttendanceDescription =>
      'Check in through the evening attendance service.';

  @override
  String get campusElectricBikeDescription =>
      'Access campus electric bike management services.';

  @override
  String get campusYibanDescription => 'Open university services on Yiban.';

  @override
  String get campusMailbox => 'FZU email';

  @override
  String get campusMailboxDescription =>
      'Activate and access your university email account.';

  @override
  String get campusQuickResponse => 'Campus feedback';

  @override
  String get campusQuickResponseDescription =>
      'Submit campus requests, feedback and suggestions.';

  @override
  String get campusTrustedDocuments => 'Trusted electronic documents';

  @override
  String get campusTrustedDocumentsDescription =>
      'Access the university trusted document service.';

  @override
  String get campusOfficialNotices => 'University notices and documents';

  @override
  String get campusOfficialNoticesDescription =>
      'Browse official university notices and documents.';

  @override
  String get campusYouthLeague => 'Youth League services';

  @override
  String get campusYouthLeagueDescription =>
      'Access the university Youth League service platform.';

  @override
  String get campusStudentAffairs => 'One-stop student affairs';

  @override
  String get campusStudentAffairsDescription =>
      'Access student affairs and support services.';

  @override
  String get campusLectureReports => 'Lectures and talks';

  @override
  String get campusLectureReportsDescription =>
      'Browse public university lectures and talks.';

  @override
  String get campusCertifications => 'Certification information';

  @override
  String get campusCertificationsDescription =>
      'Find information on certification and qualification exams.';

  @override
  String get campusElectricBikeRegistration => 'Electric bike registration';

  @override
  String get campusElectricBikeRegistrationDescription =>
      'Open the university electric bike registration service.';

  @override
  String get campusUnifiedPayment => 'University payments';

  @override
  String get campusUnifiedPaymentDescription =>
      'Make payments through the university payment platform.';

  @override
  String get campusCardServices => 'Campus card services';

  @override
  String get campusCardServicesDescription =>
      'Access the official university campus card platform.';

  @override
  String get campusForms => 'University forms';

  @override
  String get campusFormsDescription =>
      'Complete forms through the university form platform.';

  @override
  String get campusResume => 'Personal resume';

  @override
  String get campusResumeDescription =>
      'View and maintain your resume in campus services.';

  @override
  String get campusVenueReservation => 'Venue reservations';

  @override
  String get campusVenueReservationDescription =>
      'Find and reserve available university venues.';

  @override
  String get campusNewStudentServices => 'New student services';

  @override
  String get campusNewStudentServicesDescription =>
      'Access arrival and registration services for new students.';

  @override
  String get campusIdentityVerification => 'Identity verification';

  @override
  String get campusIdentityVerificationDescription =>
      'Open the university identity verification service.';

  @override
  String get campusMap => 'Campus map';

  @override
  String get campusMapDescription =>
      'Explore the campus map and find university locations.';

  @override
  String get campusActivities => 'Campus activities';

  @override
  String get campusActivitiesDescription =>
      'Browse campus activities and their details.';

  @override
  String get campusSavedActivities => 'Saved campus activities';

  @override
  String get campusSavedActivitiesDescription =>
      'View your saved campus activities.';

  @override
  String get campusNetworkRepair => 'Campus network repairs';

  @override
  String get campusNetworkRepairDescription =>
      'Report campus network problems.';

  @override
  String get campusNetworkGuide => 'Campus network access guide';

  @override
  String get campusNetworkGuideDescription =>
      'Read instructions for connecting to the campus network.';

  @override
  String get campusReturnReservation => 'Group return reservations';

  @override
  String get campusReturnReservationDescription =>
      'Arrange reservations for a group return to campus.';

  @override
  String get campusPartyTraining => 'Party member training';

  @override
  String get campusPartyTrainingDescription =>
      'Access the university party member training platform.';

  @override
  String get campusAccommodation => 'Accommodation applications';

  @override
  String get campusAccommodationDescription =>
      'Submit applications for accommodation services.';

  @override
  String get jobFairTitle => 'Job fairs & career talks';

  @override
  String get jobFairDescription =>
      'Recruiting events published by FZU, with all times in Beijing time.';

  @override
  String get jobFairPreviousMonth => 'Previous month';

  @override
  String get jobFairNextMonth => 'Next month';

  @override
  String get jobFairCurrentMonth => 'This month';

  @override
  String get jobFairSelectMonth => 'Select month';

  @override
  String get jobFairUpcoming => 'Upcoming';

  @override
  String get jobFairPast => 'Past events';

  @override
  String get jobFairRecruitment => 'Job fair';

  @override
  String get jobFairKeynote => 'Career talk';

  @override
  String get jobFairNoEvents => 'No job fairs or career talks this month';

  @override
  String get jobFairUnknownTitle => 'Event title not announced';

  @override
  String get jobFairUnknownPlace => 'Venue to be announced';

  @override
  String get jobFairLoadFailed =>
      'Could not load recruiting events. Please retry.';

  @override
  String get jobFairRefreshFailed =>
      'Could not refresh. Previously loaded events are still shown.';

  @override
  String get jobFairInvalidDetails =>
      'This event has an invalid official details address.';

  @override
  String get jobFairShowingPreviousMonth =>
      'Could not load the selected month. The last successfully loaded month is still shown.';

  @override
  String get jobFairPartialData =>
      'Some events could not be read and were skipped. Please check official announcements.';

  @override
  String get lecturesDescription =>
      'Register for Jiaxi lectures and check attendance and credits';

  @override
  String get lectureListTab => 'Lectures';

  @override
  String get lectureCreditsTab => 'Credits';

  @override
  String get lectureEarnedCredits => 'Credits earned';

  @override
  String get lectureCreditRules => 'Credit requirements';

  @override
  String get lectureNoCreditRecords => 'No lecture credit records';

  @override
  String get lectureCreditsUnavailable =>
      'Could not load credit records. View them on the academic website.';

  @override
  String get lecturesEmpty => 'No registered lectures';

  @override
  String get lecturesOpenOfficial => 'Open academic website';

  @override
  String get lecturesAvailable => 'Lecture registration';

  @override
  String get lecturesAvailableEmpty => 'No lectures open for registration';

  @override
  String get lecturesRegistered => 'Registered lectures';

  @override
  String get lectureRegister => 'Register';

  @override
  String get lectureRegisterConfirm => 'Register for this lecture?';

  @override
  String get lectureRegisterSuccess => 'Registration confirmed';

  @override
  String get lectureCancel => 'Cancel registration';

  @override
  String get lectureCancelConfirm => 'Cancel registration for this lecture?';

  @override
  String get lectureCancelSuccess => 'Registration cancelled';

  @override
  String get lectureRegistrationUnavailable => 'Registration unavailable';

  @override
  String get lectureRegistrationTime => 'Registration time';

  @override
  String get lectureRemainingSeats => 'Seats remaining';

  @override
  String get lectureCategory => 'Category';

  @override
  String get lectureIssueNumber => 'Issue';

  @override
  String get lectureSpeaker => 'Speaker';

  @override
  String get lectureDateTime => 'Time (Beijing)';

  @override
  String get lectureLocation => 'Location';

  @override
  String get lectureAttendance => 'Attendance';

  @override
  String get lectureUnknown => 'To be announced';

  @override
  String get lectureUntitled => 'Untitled lecture';

  @override
  String get papersDownloadDescription =>
      'Download to the app folder, then open or share the file.';

  @override
  String get papersDownloadLocal => 'Download file';

  @override
  String get papersDownloadPreparing => 'Getting download link';

  @override
  String get papersDownloading => 'Downloading';

  @override
  String get papersDownloadComplete => 'Download complete';

  @override
  String get papersDownloadCancelled => 'Download cancelled';

  @override
  String get papersDownloadFailed =>
      'Download failed. Retry or open in your browser.';

  @override
  String get papersDownloadInvalidFile => 'Invalid paper path or file name';

  @override
  String get papersDownloadIncomplete =>
      'The file is incomplete. Please download it again.';

  @override
  String get papersDownloadCleanupFailed =>
      'Unable to remove the unfinished file. Check app storage and retry.';

  @override
  String get papersOpenFile => 'Open file';

  @override
  String get papersShareFile => 'Share file';

  @override
  String get papersOpenFolder => 'Open containing folder';

  @override
  String get papersCopyLocalPath => 'Copy local path';

  @override
  String get papersLocalOpenFailed =>
      'Unable to open the file. Share it or open it in your browser.';

  @override
  String get papersShareFailed =>
      'File sharing is unavailable. Copy the local path or open it in your browser.';

  @override
  String get papersByteUnit => 'B';

  @override
  String get papersKibibyteUnit => 'KiB';

  @override
  String get papersMebibyteUnit => 'MiB';

  @override
  String get papersGibibyteUnit => 'GiB';

  @override
  String papersDownloadBytes(String received) {
    return '$received downloaded';
  }

  @override
  String papersDownloadProgress(String received, String total, String percent) {
    return '$received / $total · $percent';
  }

  @override
  String get nextCourseWidgetSettings => 'Home screen widgets';

  @override
  String get nextCourseWidgetDescription =>
      'See your next class or this week’s timetable';

  @override
  String get nextCourseWidgetPinGuidance =>
      'If no prompt appears, touch and hold the home screen and choose Widgets';

  @override
  String get nextCourseWidgetPinPermissionHint =>
      'On MIUI or HyperOS, check the home screen shortcuts permission in App info if available';

  @override
  String get nextCourseWidgetPinSettings => 'Open App info';

  @override
  String get nextCourseWidgetPinRequested =>
      'Confirm the system prompt to add the widget';

  @override
  String get nextCourseWidgetPinFailed =>
      'Couldn’t add the widget. Try again or add it from the home screen’s widget list.';

  @override
  String get nextCourseWidgetPinUnavailable =>
      'This launcher can’t add widgets directly. Touch and hold the home screen, then choose Widgets.';

  @override
  String get nextCourseWidgetRefresh => 'Refresh from academic services';

  @override
  String get nextCourseWidgetRefreshDescription =>
      'Sign in and refresh your cached calendar, timetable and all widgets.';

  @override
  String get nextCourseWidgetUpdated => 'Widget updated';

  @override
  String get nextCourseWidgetFailed => 'Couldn’t update the widget';

  @override
  String get nextCourseWidgetPrivacy =>
      'Class names, times and locations are visible on the home screen. Signing out of your academic account clears them.';

  @override
  String get nextCourseWidgetMissing =>
      'Refresh the academic calendar and this semester’s timetable';

  @override
  String get nextCourseWidgetUnsupported =>
      'Home screen widgets are currently available on Android.';

  @override
  String get widgetVariantCompact => '2×1';

  @override
  String get widgetVariantSquare => '2×2';

  @override
  String get widgetVariantTimetable => 'Weekly 4×4';

  @override
  String get widgetPreview => 'Widget preview';

  @override
  String get widgetNextClass => 'Next class';

  @override
  String get widgetInProgress => 'In class';

  @override
  String get widgetWeeklyTimetable => 'This week';

  @override
  String widgetAddVariant(String variant) {
    return 'Add $variant widget to home screen';
  }

  @override
  String get widgetSyncEnabled => 'Automatic nightly refresh';

  @override
  String get widgetSyncDescription =>
      'Sign in daily to update your cached timetable and home screen widgets.';

  @override
  String get widgetSyncTime => 'Update time';

  @override
  String get widgetSyncLastSuccess => 'Last successful update';

  @override
  String get widgetSyncNever => 'No successful updates yet';

  @override
  String get widgetSyncNext => 'Next automatic update';

  @override
  String get widgetSyncFailed => 'Update failed. Using your saved timetable.';

  @override
  String get calendarSync => 'Calendar sync';

  @override
  String get calendarSyncDescription =>
      'Sync classes and optional exams to your device calendar';

  @override
  String get calendarSyncScope =>
      'Sync regular and custom classes for the current and upcoming semesters. Hidden classes are skipped. Exams are optional.';

  @override
  String get calendarSyncEnabled => 'Sync timetable to device calendar';

  @override
  String get calendarSyncPausedHint =>
      'Previously synced events stay in your calendar';

  @override
  String get calendarSyncPermission => 'Calendar access';

  @override
  String get calendarSyncPermissionRequired =>
      'Allow read and write access to your calendar';

  @override
  String get calendarSyncTime => 'Daily sync time';

  @override
  String get calendarSyncNow => 'Sync now';

  @override
  String get calendarSyncBusy => 'Syncing…';

  @override
  String get calendarSyncLastSuccess => 'Last successful sync';

  @override
  String get calendarSyncFailed =>
      'Calendar sync failed. Check your connection and calendar access.';

  @override
  String calendarSyncResult(int inserted, int updated, int deleted) {
    return 'Added $inserted · Updated $updated · Deleted $deleted';
  }

  @override
  String get calendarSyncReadPermission => 'Read calendar';

  @override
  String get calendarSyncWritePermission => 'Write calendar';

  @override
  String get calendarSyncReadPurpose =>
      'Check previously synced classes and exams';

  @override
  String get calendarSyncWritePurpose =>
      'Add, update and delete classes and exams in the app’s calendar';

  @override
  String get calendarSyncClear => 'Delete all app events';

  @override
  String get calendarSyncClearHint =>
      'This turns off calendar sync and deletes class and exam events created by FZU Assistant for all accounts on this device. Events you added separately and other calendars are kept.';

  @override
  String get calendarSyncCleared =>
      'App events deleted and calendar sync turned off';

  @override
  String get calendarSyncClearFailed =>
      'Some events may remain. Check calendar access and try again.';

  @override
  String get calendarSyncStartHint =>
      'Write your timetable to the system calendar when enabled.';

  @override
  String get calendarSyncNever => 'Not synced yet';

  @override
  String get calendarSyncOff => 'Sync is off';

  @override
  String get calendarSyncPending => 'Changes pending';

  @override
  String get calendarSyncSaved => 'Saved. Changes apply at the next sync.';

  @override
  String get calendarSyncSaving => 'Saving settings…';

  @override
  String get calendarSyncSaveFailed => 'Couldn’t save settings. Try again.';

  @override
  String get calendarSyncLoadFailed => 'Couldn’t load sync status';

  @override
  String get calendarSyncScheduleFailed =>
      'Couldn’t schedule updates. Check exact alarm access.';

  @override
  String calendarSyncOccurrences(int count) {
    return 'Classes and exams · $count';
  }

  @override
  String get calendarSyncNoChanges => 'No changes';

  @override
  String get calendarSyncSharedTime => 'Time shared with home screen widgets';

  @override
  String get calendarSyncPermissions => 'System permissions';

  @override
  String get calendarSyncPermissionsReady =>
      'Calendar access and scheduled sync allowed';

  @override
  String get calendarSyncCalendarNeeded => 'Calendar access needed';

  @override
  String get calendarSyncAlarmNeeded => 'Scheduled sync needs permission';

  @override
  String get calendarSyncAlarmHint =>
      'Allow exact alarms to run automatic sync on time.';

  @override
  String get calendarSyncGrantCalendar => 'Allow calendar access';

  @override
  String get calendarSyncGrantAlarm => 'Allow scheduled sync';

  @override
  String get calendarSyncAllowed => 'Allowed';

  @override
  String get calendarSyncNotAllowed => 'Not allowed';

  @override
  String get calendarSyncCalendarPurpose =>
      'Read and update events created by FZU Assistant';

  @override
  String get calendarSyncAlarmPurpose =>
      'Run automatic sync at the selected time';

  @override
  String get calendarSyncHelp => 'About calendar sync';

  @override
  String get calendarSyncRecurrenceHint =>
      'Classes use recurring events. Changes and cancellations affect only the dates involved. Syncing again won’t create duplicates.';

  @override
  String get calendarSyncPauseHelp =>
      'Turning off sync or signing out keeps existing events. You can delete them at the bottom of this page.';

  @override
  String get calendarSyncClearSummary =>
      'Affects all accounts on this device and turns off calendar sync';

  @override
  String get calendarSyncClearConfirm => 'Delete events';

  @override
  String get calendarSyncClearing => 'Deleting events…';

  @override
  String get calendarExport => 'Export calendar file';

  @override
  String get calendarExportDescription =>
      'Save your timetable and exams as an .ics file';

  @override
  String get calendarExportSnapshot =>
      'Events use Beijing time and include custom classes and schedule changes. Hidden classes are excluded. Export again when your timetable changes.';

  @override
  String get calendarExportMissingData =>
      'Refresh the academic calendar and timetable on the home screen';

  @override
  String get calendarExportIncludeExams => 'Include exams';

  @override
  String get calendarExportReminder => 'Event reminder';

  @override
  String get calendarExportNoReminder => 'No reminder';

  @override
  String calendarExportReminderMinutes(int minutes) {
    return '$minutes minutes before';
  }

  @override
  String calendarExportEventCount(int count) {
    return '$count events';
  }

  @override
  String calendarExportSkippedExams(int count) {
    return 'Skipped $count unreadable exam entries';
  }

  @override
  String get calendarExportSave => 'Export file';

  @override
  String get calendarExportBusy => 'Exporting…';

  @override
  String get calendarExportSaved => 'Calendar file exported';

  @override
  String get academicChanges => 'Academic updates';

  @override
  String get academicChangesSubtitle =>
      'View changes to your schedule, grades and exams';

  @override
  String get academicChangesDescription =>
      'The latest 100 changes since your first query appear here. Tap an entry to mark it as read';

  @override
  String get academicChangesEmpty => 'No changes yet';

  @override
  String get academicChangeCourseAdded => 'Course added';

  @override
  String get academicChangeCourseChanged => 'Course schedule changed';

  @override
  String get academicChangeCourseRemoved => 'Course removed';

  @override
  String academicCourseWeeks(int start, int end) {
    return 'Weeks $start–$end';
  }

  @override
  String get academicCourseCancelled => 'Class cancelled';

  @override
  String get academicChangesMarkRead => 'Mark all as read';

  @override
  String get academicChangeGradeAdded => 'New grade';

  @override
  String get academicChangeGradeChanged => 'Grade changed';

  @override
  String get academicChangeExamAdded => 'Exam scheduled';

  @override
  String get academicChangeExamChanged => 'Exam arrangement changed';

  @override
  String get academicChangeExamRemoved => 'Exam arrangement withdrawn';

  @override
  String academicChangeCount(int count) {
    return '$count unread academic updates';
  }

  @override
  String academicChangeFromTo(String before, String after) {
    return '$before → $after';
  }

  @override
  String get themeMyThemes => 'My themes';

  @override
  String get themeCreate => 'Create theme';

  @override
  String get themeImport => 'Import theme';

  @override
  String get themeExport => 'Export theme';

  @override
  String get themeShare => 'Share theme';

  @override
  String get themeDuplicate => 'Duplicate theme';

  @override
  String get themeCopy => 'Copy';

  @override
  String get themeDelete => 'Delete theme';

  @override
  String get themeDeleteMessage =>
      'If you’re using this theme, deleting it restores the default colors.';

  @override
  String get themeUntitled => 'New theme';

  @override
  String get themeEmpty => 'No custom themes yet';

  @override
  String get themeImportHelp => 'Supports .fzutheme, .zip and .json files';

  @override
  String get themeImported => 'Theme imported. Select it to apply.';

  @override
  String get themeExported => 'Theme package exported';

  @override
  String get themePackageHelp =>
      'Includes light and dark colors, styles and background images';

  @override
  String get themeEdit => 'Edit theme';

  @override
  String get themeName => 'Theme name';

  @override
  String get themeBasePalette => 'Base palette';

  @override
  String get themeCustomPalette => 'Custom';

  @override
  String get themeColorSource => 'Theme colors';

  @override
  String get themeSourceSystem => 'Phone wallpaper colors';

  @override
  String get themeSourceSystemUnavailable =>
      'Dynamic colors are unavailable on this device';

  @override
  String get themeSourceImage => 'App wallpaper colors';

  @override
  String get themeSourceSeed => 'Choose theme color';

  @override
  String get themeCustomSeed => 'Custom color';

  @override
  String get themeReplacePalette => 'Replace colors';

  @override
  String themeReplacePaletteMessage(String appearance) {
    return 'Replace the colors for $appearance mode? Your background and timetable styles will be kept.';
  }

  @override
  String get themeBackground => 'Background image';

  @override
  String get themeChooseImage => 'Choose image';

  @override
  String get themeRemoveImage => 'Remove image';

  @override
  String get themeBackgroundDim => 'Background dimming';

  @override
  String get themeBackgroundBlur => 'Background blur';

  @override
  String get themeSurfaceOpacity => 'Panel opacity';

  @override
  String get themeCourseStyle => 'Course cards';

  @override
  String get themeCoursePalette => 'Course palette';

  @override
  String get themeCoursePaletteCustom => 'Custom';

  @override
  String get themeCoursePaletteEdit => 'Edit palette';

  @override
  String get themeCoursePaletteAdd => 'Add color';

  @override
  String get themeCoursePaletteFromWallpaper => 'Use app wallpaper colors';

  @override
  String themeCoursePaletteRemove(int index) {
    return 'Remove color $index';
  }

  @override
  String themeCoursePaletteCount(int count) {
    return '$count colors';
  }

  @override
  String themeCoursePaletteColor(int index) {
    return 'Color $index';
  }

  @override
  String get themeCourseOpacity => 'Course card opacity';

  @override
  String get themeCardRadius => 'Interface card radius';

  @override
  String get themeCourseRadius => 'Course card radius';

  @override
  String get themeDividerWidth => 'Divider width';

  @override
  String get themeScheduleColors => 'Timetable colors';

  @override
  String get themeResetColor => 'Reset to default';

  @override
  String get themeColorHex => 'Hex color';

  @override
  String get themeColorHexHelp => '#RRGGBB or #AARRGGBB';

  @override
  String get themePreview => 'Timetable theme preview';

  @override
  String get themeSaveApply => 'Save and apply';

  @override
  String get themeUnsavedTitle => 'Discard unsaved theme changes?';

  @override
  String get themeDiscard => 'Discard changes';

  @override
  String get themeKeepEditing => 'Keep editing';

  @override
  String get themeSaved => 'Theme saved and applied';

  @override
  String get themeNameRequired => 'Enter a theme name of 1 to 80 characters';

  @override
  String get themeColorInvalid => 'Enter 6 or 8 hex digits';

  @override
  String get themeImageHelp =>
      'Set separate background images for light and dark modes';

  @override
  String academicChangeDetectedAt(String time) {
    return 'Detected at (Beijing time): $time';
  }

  @override
  String get classroomUsage => 'Classroom availability';

  @override
  String get classroomUsageSubtitle =>
      'View classroom availability throughout the day';

  @override
  String get usageFilters => 'Filters';

  @override
  String get usageCampus => 'Campus';

  @override
  String get usageBuilding => 'Building';

  @override
  String get usageLegend =>
      'Numbers are periods; a dot means occupied. Expand for details';

  @override
  String get usagePeriod => 'Period';

  @override
  String get usageOccupied => 'Occupied';

  @override
  String get usageFree => 'Available';

  @override
  String get usageAllFree => 'No scheduled occupancy on this day';

  @override
  String get downloadLibrary => 'Downloaded papers';

  @override
  String get downloadLibrarySubtitle =>
      'Manage, open and share downloaded papers';

  @override
  String get downloadSearch => 'Search downloaded papers';

  @override
  String get downloadEmpty => 'No downloaded papers';

  @override
  String get downloadDelete => 'Delete file';

  @override
  String get downloadDeletePrompt =>
      'You can download this paper again after deleting the local file';

  @override
  String get downloadCopyPath => 'Copy file path';

  @override
  String get downloadPathCopied => 'File path copied';

  @override
  String get downloadActionFailed => 'File action failed';

  @override
  String get courseLiveUpdates => 'Live Updates';

  @override
  String get courseLiveUpdatesSubtitle =>
      'Course progress, next class and end-of-session reminders';

  @override
  String get courseLiveUpdatesDescription =>
      'Track class progress and see what’s next during breaks';

  @override
  String get courseLiveUpdatesEnabled => 'Course Live Updates';

  @override
  String get courseLiveUpdatesRule =>
      'Get a notification after the last class of each morning, afternoon and evening';

  @override
  String get courseLiveUpdatesFailed =>
      'Couldn’t update live class notifications';

  @override
  String get courseLiveInProgress => 'Class in progress';

  @override
  String get courseLiveEnded => 'Class ended';

  @override
  String get courseLiveNext => 'Next class';

  @override
  String get courseLiveMorningEnded => 'Morning classes finished';

  @override
  String get courseLiveAfternoonEnded => 'Afternoon classes finished';

  @override
  String get courseLiveEveningEnded => 'Evening classes finished';

  @override
  String courseLiveStartsInMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Starts in $minutes minutes',
      one: 'Starts in 1 minute',
    );
    return '$_temp0';
  }
}
