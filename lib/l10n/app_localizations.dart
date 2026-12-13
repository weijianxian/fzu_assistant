import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @welcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎使用福大助手'**
  String get welcomeTitle;

  /// No description provided for @welcomeDescription.
  ///
  /// In zh, this message translates to:
  /// **'从课程表出发，查看学业信息与校园服务'**
  String get welcomeDescription;

  /// No description provided for @welcomeSchedule.
  ///
  /// In zh, this message translates to:
  /// **'按周查看课程、考试与校历'**
  String get welcomeSchedule;

  /// No description provided for @welcomeToolbox.
  ///
  /// In zh, this message translates to:
  /// **'查询成绩、空教室和更多教务信息'**
  String get welcomeToolbox;

  /// No description provided for @welcomeCampusCode.
  ///
  /// In zh, this message translates to:
  /// **'登录统一身份认证后使用校园码'**
  String get welcomeCampusCode;

  /// No description provided for @welcomeThemeTitle.
  ///
  /// In zh, this message translates to:
  /// **'选一个你喜欢的配色吧'**
  String get welcomeThemeTitle;

  /// No description provided for @welcomeThemeDescription.
  ///
  /// In zh, this message translates to:
  /// **'之后再自定义'**
  String get welcomeThemeDescription;

  /// No description provided for @welcomePreferencesTitle.
  ///
  /// In zh, this message translates to:
  /// **'按你的习惯显示课表'**
  String get welcomePreferencesTitle;

  /// No description provided for @welcomePreferencesDescription.
  ///
  /// In zh, this message translates to:
  /// **'这些选项之后也能在课表设置中修改'**
  String get welcomePreferencesDescription;

  /// No description provided for @welcomePlatformTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择平台功能'**
  String get welcomePlatformTitle;

  /// No description provided for @welcomeAndroidDescription.
  ///
  /// In zh, this message translates to:
  /// **'Android 的特殊功能，后续可以在设置里修改'**
  String get welcomeAndroidDescription;

  /// No description provided for @welcomeWindowsDescription.
  ///
  /// In zh, this message translates to:
  /// **'Windows 的特殊功能，后续可以在设置里修改'**
  String get welcomeWindowsDescription;

  /// No description provided for @welcomeLoginTitle.
  ///
  /// In zh, this message translates to:
  /// **'登录教务系统'**
  String get welcomeLoginTitle;

  /// No description provided for @welcomeLoginDescription.
  ///
  /// In zh, this message translates to:
  /// **'登录后即可查看课程表与学业信息'**
  String get welcomeLoginDescription;

  /// No description provided for @welcomeSignedInDescription.
  ///
  /// In zh, this message translates to:
  /// **'已经登录，继续进入应用'**
  String get welcomeSignedInDescription;

  /// No description provided for @welcomeMascotBlink.
  ///
  /// In zh, this message translates to:
  /// **'让小人眨眼'**
  String get welcomeMascotBlink;

  /// No description provided for @welcomeReminderHelp.
  ///
  /// In zh, this message translates to:
  /// **'提醒需通知与精确闹钟权限；登录后根据课表安排'**
  String get welcomeReminderHelp;

  /// No description provided for @welcomeReminderPaused.
  ///
  /// In zh, this message translates to:
  /// **'权限未齐，提醒暂不会运行'**
  String get welcomeReminderPaused;

  /// No description provided for @welcomeBack.
  ///
  /// In zh, this message translates to:
  /// **'上一步'**
  String get welcomeBack;

  /// No description provided for @welcomeNext.
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get welcomeNext;

  /// No description provided for @welcomeFinish.
  ///
  /// In zh, this message translates to:
  /// **'开始使用'**
  String get welcomeFinish;

  /// No description provided for @welcomeSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作未完成，请重试'**
  String get welcomeSaveFailed;

  /// No description provided for @webdavSchemaVersion.
  ///
  /// In zh, this message translates to:
  /// **'数据格式版本'**
  String get webdavSchemaVersion;

  /// No description provided for @webdavAppVersion.
  ///
  /// In zh, this message translates to:
  /// **'备份创建 App 版本'**
  String get webdavAppVersion;

  /// No description provided for @webdavAppVersionUnknown.
  ///
  /// In zh, this message translates to:
  /// **'旧备份未记录'**
  String get webdavAppVersionUnknown;

  /// No description provided for @webdavHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史快照'**
  String get webdavHistory;

  /// No description provided for @webdavHistoryDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看同步历史，选择快照预览并恢复到本机'**
  String get webdavHistoryDescription;

  /// No description provided for @webdavHistoryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂时没有历史快照'**
  String get webdavHistoryEmpty;

  /// No description provided for @webdavHistoryRestore.
  ///
  /// In zh, this message translates to:
  /// **'恢复此快照'**
  String get webdavHistoryRestore;

  /// No description provided for @webdavHistoryRestoreDescription.
  ///
  /// In zh, this message translates to:
  /// **'用此快照恢复本地设置及所有账号的课程记录？恢复前会保留本机恢复点，远端当前同步文件保持原样，可手动上传恢复后的数据。'**
  String get webdavHistoryRestoreDescription;

  /// No description provided for @webdavLocalRecovery.
  ///
  /// In zh, this message translates to:
  /// **'本机恢复点'**
  String get webdavLocalRecovery;

  /// No description provided for @webdavLocalRecoveryDescription.
  ///
  /// In zh, this message translates to:
  /// **'上次恢复前的本地设置和课程记录'**
  String get webdavLocalRecoveryDescription;

  /// No description provided for @webdavHistorySaved.
  ///
  /// In zh, this message translates to:
  /// **'保存的同步快照'**
  String get webdavHistorySaved;

  /// No description provided for @webdavHistoryPrevious.
  ///
  /// In zh, this message translates to:
  /// **'覆盖前的远端快照'**
  String get webdavHistoryPrevious;

  /// No description provided for @webdavHistoryRecordedAt.
  ///
  /// In zh, this message translates to:
  /// **'快照保存时间'**
  String get webdavHistoryRecordedAt;

  /// No description provided for @windowsNotifications.
  ///
  /// In zh, this message translates to:
  /// **'课程通知'**
  String get windowsNotifications;

  /// No description provided for @windowsNotificationsDescription.
  ///
  /// In zh, this message translates to:
  /// **'明日课程与课程实况通知'**
  String get windowsNotificationsDescription;

  /// No description provided for @windowsNotificationsHelp.
  ///
  /// In zh, this message translates to:
  /// **'保持应用运行即可接收提醒；启用“关闭窗口后继续运行”后可在托盘接收，彻底退出后停止'**
  String get windowsNotificationsHelp;

  /// No description provided for @windowsNotificationsSystemHint.
  ///
  /// In zh, this message translates to:
  /// **'通知横幅和声音由 Windows 通知设置及勿扰模式控制'**
  String get windowsNotificationsSystemHint;

  /// No description provided for @windowsCourseStages.
  ///
  /// In zh, this message translates to:
  /// **'课程实况通知'**
  String get windowsCourseStages;

  /// No description provided for @windowsCourseStagesDescription.
  ///
  /// In zh, this message translates to:
  /// **'课前预告、连续课程进度、课间下节课与时段结束提醒'**
  String get windowsCourseStagesDescription;

  /// No description provided for @windowsNotificationsSystemSettings.
  ///
  /// In zh, this message translates to:
  /// **'Windows 通知设置'**
  String get windowsNotificationsSystemSettings;

  /// No description provided for @windowsNotificationsRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新提醒计划'**
  String get windowsNotificationsRefresh;

  /// No description provided for @windowsNotificationsNext.
  ///
  /// In zh, this message translates to:
  /// **'下次明日课程提醒'**
  String get windowsNotificationsNext;

  /// No description provided for @windowsBackground.
  ///
  /// In zh, this message translates to:
  /// **'后台运行'**
  String get windowsBackground;

  /// No description provided for @windowsBackgroundDescription.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口后驻留托盘，随时恢复或退出'**
  String get windowsBackgroundDescription;

  /// No description provided for @windowsBackgroundCloseToTray.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口后继续运行'**
  String get windowsBackgroundCloseToTray;

  /// No description provided for @windowsBackgroundCloseToTrayDescription.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口时保留托盘图标和课程通知'**
  String get windowsBackgroundCloseToTrayDescription;

  /// No description provided for @windowsBackgroundHelp.
  ///
  /// In zh, this message translates to:
  /// **'点击托盘图标恢复窗口，右键菜单可显示窗口或退出应用'**
  String get windowsBackgroundHelp;

  /// No description provided for @windowsBackgroundReady.
  ///
  /// In zh, this message translates to:
  /// **'托盘已就绪，关闭窗口后继续运行'**
  String get windowsBackgroundReady;

  /// No description provided for @windowsBackgroundDisabled.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口时退出应用'**
  String get windowsBackgroundDisabled;

  /// No description provided for @windowsBackgroundFailed.
  ///
  /// In zh, this message translates to:
  /// **'托盘或设置未就绪，窗口将保持可见；关闭窗口可退出应用'**
  String get windowsBackgroundFailed;

  /// No description provided for @windowsBackgroundUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'后台托盘仅支持 Windows'**
  String get windowsBackgroundUnsupported;

  /// No description provided for @windowsBackgroundRestore.
  ///
  /// In zh, this message translates to:
  /// **'显示窗口'**
  String get windowsBackgroundRestore;

  /// No description provided for @windowsBackgroundExit.
  ///
  /// In zh, this message translates to:
  /// **'退出应用'**
  String get windowsBackgroundExit;

  /// No description provided for @settingsAppSection.
  ///
  /// In zh, this message translates to:
  /// **'应用设置'**
  String get settingsAppSection;

  /// No description provided for @settingsPlatformSection.
  ///
  /// In zh, this message translates to:
  /// **'平台功能'**
  String get settingsPlatformSection;

  /// No description provided for @settingsCoursesSection.
  ///
  /// In zh, this message translates to:
  /// **'课程管理'**
  String get settingsCoursesSection;

  /// No description provided for @settingsSemesterSection.
  ///
  /// In zh, this message translates to:
  /// **'学期'**
  String get settingsSemesterSection;

  /// No description provided for @settingsDisplaySection.
  ///
  /// In zh, this message translates to:
  /// **'显示设置'**
  String get settingsDisplaySection;

  /// No description provided for @settingsGeneralSection.
  ///
  /// In zh, this message translates to:
  /// **'通用'**
  String get settingsGeneralSection;

  /// No description provided for @settingsSyncSection.
  ///
  /// In zh, this message translates to:
  /// **'同步设置'**
  String get settingsSyncSection;

  /// No description provided for @settingsSyncStatusSection.
  ///
  /// In zh, this message translates to:
  /// **'同步状态'**
  String get settingsSyncStatusSection;

  /// No description provided for @settingsDataSection.
  ///
  /// In zh, this message translates to:
  /// **'数据管理'**
  String get settingsDataSection;

  /// No description provided for @settingsConnectionSection.
  ///
  /// In zh, this message translates to:
  /// **'连接配置'**
  String get settingsConnectionSection;

  /// No description provided for @settingsPermissionsSection.
  ///
  /// In zh, this message translates to:
  /// **'系统权限'**
  String get settingsPermissionsSection;

  /// No description provided for @settingsRefreshSection.
  ///
  /// In zh, this message translates to:
  /// **'课表更新'**
  String get settingsRefreshSection;

  /// No description provided for @settingsAutoSyncSection.
  ///
  /// In zh, this message translates to:
  /// **'自动同步'**
  String get settingsAutoSyncSection;

  /// No description provided for @settingsManualSyncSection.
  ///
  /// In zh, this message translates to:
  /// **'手动同步'**
  String get settingsManualSyncSection;

  /// No description provided for @settingsExportSection.
  ///
  /// In zh, this message translates to:
  /// **'导出设置'**
  String get settingsExportSection;

  /// No description provided for @settingsReminderSection.
  ///
  /// In zh, this message translates to:
  /// **'提醒设置'**
  String get settingsReminderSection;

  /// No description provided for @scheduleSync.
  ///
  /// In zh, this message translates to:
  /// **'夜间自动更新课表'**
  String get scheduleSync;

  /// No description provided for @scheduleSyncDescription.
  ///
  /// In zh, this message translates to:
  /// **'更新课表、桌面小组件和已开启同步的系统日历'**
  String get scheduleSyncDescription;

  /// No description provided for @scheduleSyncAutomaticDescription.
  ///
  /// In zh, this message translates to:
  /// **'每天定时更新课表、小组件与已开启同步的日历'**
  String get scheduleSyncAutomaticDescription;

  /// No description provided for @scheduleSyncAlarmPurpose.
  ///
  /// In zh, this message translates to:
  /// **'自动同步需要此权限，手动同步不受影响'**
  String get scheduleSyncAlarmPurpose;

  /// No description provided for @scheduleSyncUpdated.
  ///
  /// In zh, this message translates to:
  /// **'课表已同步，小组件和已开启同步的系统日历已更新。'**
  String get scheduleSyncUpdated;

  /// No description provided for @scheduleSyncUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'夜间自动更新课表仅支持 Android。'**
  String get scheduleSyncUnsupported;

  /// No description provided for @hiddenCourseManagement.
  ///
  /// In zh, this message translates to:
  /// **'不展示课程管理'**
  String get hiddenCourseManagement;

  /// No description provided for @customCourseManagement.
  ///
  /// In zh, this message translates to:
  /// **'自定义课程管理'**
  String get customCourseManagement;

  /// No description provided for @academicCachedSession.
  ///
  /// In zh, this message translates to:
  /// **'教务连接失败，正在展示历史缓存，请重试以获取最新数据。'**
  String get academicCachedSession;

  /// No description provided for @accountManagement.
  ///
  /// In zh, this message translates to:
  /// **'账号管理'**
  String get accountManagement;

  /// No description provided for @accountAcademic.
  ///
  /// In zh, this message translates to:
  /// **'教务处'**
  String get accountAcademic;

  /// No description provided for @accountSso.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证（SSO）'**
  String get accountSso;

  /// No description provided for @accountSignedOut.
  ///
  /// In zh, this message translates to:
  /// **'未登录'**
  String get accountSignedOut;

  /// No description provided for @accountSsoDescription.
  ///
  /// In zh, this message translates to:
  /// **'已登录'**
  String get accountSsoDescription;

  /// No description provided for @accountAcademicLogoutDescription.
  ///
  /// In zh, this message translates to:
  /// **'将从本机移除当前账号的登录凭据、教务缓存和统一认证会话，保留自定义课程和隐藏记录。'**
  String get accountAcademicLogoutDescription;

  /// No description provided for @accountAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加账号'**
  String get accountAdd;

  /// No description provided for @accountSwitch.
  ///
  /// In zh, this message translates to:
  /// **'切换账号'**
  String get accountSwitch;

  /// No description provided for @accountSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存的账号'**
  String get accountSaved;

  /// No description provided for @accountRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除账号'**
  String get accountRemove;

  /// No description provided for @accountRemoveLabel.
  ///
  /// In zh, this message translates to:
  /// **'移除账号 {account}'**
  String accountRemoveLabel(String account);

  /// No description provided for @accountRemoveDescription.
  ///
  /// In zh, this message translates to:
  /// **'移除 {account} 的本机登录凭据、教务缓存和统一认证会话？自定义课程和隐藏记录会保留。'**
  String accountRemoveDescription(String account);

  /// No description provided for @accountLoginRequired.
  ///
  /// In zh, this message translates to:
  /// **'请重新登录此账号'**
  String get accountLoginRequired;

  /// No description provided for @accountSwitching.
  ///
  /// In zh, this message translates to:
  /// **'正在切换账号'**
  String get accountSwitching;

  /// No description provided for @campusSwipeHint.
  ///
  /// In zh, this message translates to:
  /// **'上下滑动切换消费码和入馆码'**
  String get campusSwipeHint;

  /// No description provided for @campusCode.
  ///
  /// In zh, this message translates to:
  /// **'一码通'**
  String get campusCode;

  /// No description provided for @campusPayCode.
  ///
  /// In zh, this message translates to:
  /// **'消费码'**
  String get campusPayCode;

  /// No description provided for @campusLibraryCode.
  ///
  /// In zh, this message translates to:
  /// **'入馆码'**
  String get campusLibraryCode;

  /// No description provided for @campusLibraryCodeHint.
  ///
  /// In zh, this message translates to:
  /// **'请将二维码或条形码对准图书馆闸机扫码处。'**
  String get campusLibraryCodeHint;

  /// appName
  ///
  /// In zh, this message translates to:
  /// **'福大助手'**
  String get appName;

  /// navSchedule
  ///
  /// In zh, this message translates to:
  /// **'课程表'**
  String get navSchedule;

  /// navToolbox
  ///
  /// In zh, this message translates to:
  /// **'工具箱'**
  String get navToolbox;

  /// No description provided for @toolboxEmptyRoomTitle.
  ///
  /// In zh, this message translates to:
  /// **'空教室'**
  String get toolboxEmptyRoomTitle;

  /// No description provided for @toolboxJobFairTitle.
  ///
  /// In zh, this message translates to:
  /// **'招聘会'**
  String get toolboxJobFairTitle;

  /// No description provided for @toolboxClassroomUsageTitle.
  ///
  /// In zh, this message translates to:
  /// **'教室占用'**
  String get toolboxClassroomUsageTitle;

  /// No description provided for @toolboxAcademicShortcutsTitle.
  ///
  /// In zh, this message translates to:
  /// **'教务入口'**
  String get toolboxAcademicShortcutsTitle;

  /// No description provided for @toolboxSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索工具和服务'**
  String get toolboxSearch;

  /// No description provided for @toolboxSearchEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有找到匹配的工具或服务'**
  String get toolboxSearchEmpty;

  /// navMy
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get navMy;

  /// Retry button text
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @loadingFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败: {error}'**
  String loadingFailed(String error);

  /// noData
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get noData;

  /// No description provided for @dataUpdatedAt.
  ///
  /// In zh, this message translates to:
  /// **'数据更新于 {time}'**
  String dataUpdatedAt(String time);

  /// studentId
  ///
  /// In zh, this message translates to:
  /// **'学号'**
  String get studentId;

  /// password
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In zh, this message translates to:
  /// **'显示密码'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In zh, this message translates to:
  /// **'隐藏密码'**
  String get hidePassword;

  /// captcha
  ///
  /// In zh, this message translates to:
  /// **'验证码'**
  String get captcha;

  /// getCaptcha
  ///
  /// In zh, this message translates to:
  /// **'获取验证码'**
  String get getCaptcha;

  /// login
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get login;

  /// loginValidationError
  ///
  /// In zh, this message translates to:
  /// **'请输入学号、密码和验证码'**
  String get loginValidationError;

  /// No description provided for @captchaFetchFailed.
  ///
  /// In zh, this message translates to:
  /// **'验证码加载失败，请点击获取验证码重试'**
  String get captchaFetchFailed;

  /// No description provided for @weekN.
  ///
  /// In zh, this message translates to:
  /// **'第 {week} 周'**
  String weekN(int week);

  /// No description provided for @thisWeek.
  ///
  /// In zh, this message translates to:
  /// **'本周'**
  String get thisWeek;

  /// noScheduleData
  ///
  /// In zh, this message translates to:
  /// **'暂无课程数据'**
  String get noScheduleData;

  /// No description provided for @scheduleRefreshFailed.
  ///
  /// In zh, this message translates to:
  /// **'课表刷新失败，当前显示本地课程'**
  String get scheduleRefreshFailed;

  /// monday
  ///
  /// In zh, this message translates to:
  /// **'周一'**
  String get monday;

  /// tuesday
  ///
  /// In zh, this message translates to:
  /// **'周二'**
  String get tuesday;

  /// wednesday
  ///
  /// In zh, this message translates to:
  /// **'周三'**
  String get wednesday;

  /// thursday
  ///
  /// In zh, this message translates to:
  /// **'周四'**
  String get thursday;

  /// friday
  ///
  /// In zh, this message translates to:
  /// **'周五'**
  String get friday;

  /// saturday
  ///
  /// In zh, this message translates to:
  /// **'周六'**
  String get saturday;

  /// sunday
  ///
  /// In zh, this message translates to:
  /// **'周日'**
  String get sunday;

  /// college
  ///
  /// In zh, this message translates to:
  /// **'学院'**
  String get college;

  /// major
  ///
  /// In zh, this message translates to:
  /// **'专业'**
  String get major;

  /// grade
  ///
  /// In zh, this message translates to:
  /// **'年级'**
  String get grade;

  /// calendar
  ///
  /// In zh, this message translates to:
  /// **'校历'**
  String get calendar;

  /// themeSettings
  ///
  /// In zh, this message translates to:
  /// **'外观设置'**
  String get themeSettings;

  /// themeSettingsSubtitle
  ///
  /// In zh, this message translates to:
  /// **'界面风格、深浅色模式与自定义主题'**
  String get themeSettingsSubtitle;

  /// settings
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settings;

  /// homeSettings
  ///
  /// In zh, this message translates to:
  /// **'课表设置'**
  String get homeSettings;

  /// homeSettingsSubtitle
  ///
  /// In zh, this message translates to:
  /// **'管理学期、课表显示与自定义课程'**
  String get homeSettingsSubtitle;

  /// generalSettings
  ///
  /// In zh, this message translates to:
  /// **'一般设置'**
  String get generalSettings;

  /// generalSettingsSubtitle
  ///
  /// In zh, this message translates to:
  /// **'语言与网页增强'**
  String get generalSettingsSubtitle;

  /// advancedSettings
  ///
  /// In zh, this message translates to:
  /// **'高级设置'**
  String get advancedSettings;

  /// advancedSettingsSubtitle
  ///
  /// In zh, this message translates to:
  /// **'GitHub 下载代理配置'**
  String get advancedSettingsSubtitle;

  /// githubProxy
  ///
  /// In zh, this message translates to:
  /// **'GitHub 代理'**
  String get githubProxy;

  /// githubProxyEnabled
  ///
  /// In zh, this message translates to:
  /// **'启用 GitHub 代理'**
  String get githubProxyEnabled;

  /// githubProxyDescription
  ///
  /// In zh, this message translates to:
  /// **'更新包和 GitHub 资源下载会使用代理'**
  String get githubProxyDescription;

  /// githubProxyBaseUrl
  ///
  /// In zh, this message translates to:
  /// **'代理地址'**
  String get githubProxyBaseUrl;

  /// githubProxyBaseUrlDescription
  ///
  /// In zh, this message translates to:
  /// **'填写 GitHub 下载代理地址，例如 https://gh-proxy.org/。'**
  String get githubProxyBaseUrlDescription;

  /// webEnhancement
  ///
  /// In zh, this message translates to:
  /// **'网页增强'**
  String get webEnhancement;

  /// siteInjection
  ///
  /// In zh, this message translates to:
  /// **'注入网页样式'**
  String get siteInjection;

  /// siteInjectionDescription
  ///
  /// In zh, this message translates to:
  /// **'优化内置网页的排版与阅读体验'**
  String get siteInjectionDescription;

  /// about
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get about;

  /// logout
  ///
  /// In zh, this message translates to:
  /// **'退出登录'**
  String get logout;

  /// language
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get language;

  /// chinese
  ///
  /// In zh, this message translates to:
  /// **'中文'**
  String get chinese;

  /// english
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get english;

  /// gradesAndCredits
  ///
  /// In zh, this message translates to:
  /// **'成绩与学分'**
  String get gradesAndCredits;

  /// examsAndRooms
  ///
  /// In zh, this message translates to:
  /// **'考试与教室'**
  String get examsAndRooms;

  /// campusInfo
  ///
  /// In zh, this message translates to:
  /// **'校园信息'**
  String get campusInfo;

  /// gpaInfo
  ///
  /// In zh, this message translates to:
  /// **'绩点信息'**
  String get gpaInfo;

  /// gpaInfoSubtitle
  ///
  /// In zh, this message translates to:
  /// **'查看绩点排名数据'**
  String get gpaInfoSubtitle;

  /// marksQuery
  ///
  /// In zh, this message translates to:
  /// **'成绩查询'**
  String get marksQuery;

  /// marksQuerySubtitle
  ///
  /// In zh, this message translates to:
  /// **'查看全部课程成绩'**
  String get marksQuerySubtitle;

  /// unifiedExam
  ///
  /// In zh, this message translates to:
  /// **'统考成绩'**
  String get unifiedExam;

  /// unifiedExamSubtitle
  ///
  /// In zh, this message translates to:
  /// **'CET / 省计算机等级考试'**
  String get unifiedExamSubtitle;

  /// examRoom
  ///
  /// In zh, this message translates to:
  /// **'考场查询'**
  String get examRoom;

  /// examRoomSubtitle
  ///
  /// In zh, this message translates to:
  /// **'查看考试时间与考场安排'**
  String get examRoomSubtitle;

  /// creditStats
  ///
  /// In zh, this message translates to:
  /// **'学分统计'**
  String get creditStats;

  /// creditStatsSubtitle
  ///
  /// In zh, this message translates to:
  /// **'查看各类学分完成进度'**
  String get creditStatsSubtitle;

  /// noGpaData
  ///
  /// In zh, this message translates to:
  /// **'暂无绩点数据'**
  String get noGpaData;

  /// dataParseError
  ///
  /// In zh, this message translates to:
  /// **'数据解析异常'**
  String get dataParseError;

  /// noMarksData
  ///
  /// In zh, this message translates to:
  /// **'暂无成绩数据'**
  String get noMarksData;

  /// unknownSemester
  ///
  /// In zh, this message translates to:
  /// **'未知学期'**
  String get unknownSemester;

  /// No description provided for @courseCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 门课程'**
  String courseCount(int count);

  /// No description provided for @creditsTag.
  ///
  /// In zh, this message translates to:
  /// **'学分 {credits}'**
  String creditsTag(String credits);

  /// No description provided for @gpaTag.
  ///
  /// In zh, this message translates to:
  /// **'绩点 {gpa}'**
  String gpaTag(String gpa);

  /// noUnifiedExamData
  ///
  /// In zh, this message translates to:
  /// **'暂无统考成绩'**
  String get noUnifiedExamData;

  /// cetScores
  ///
  /// In zh, this message translates to:
  /// **'CET 成绩'**
  String get cetScores;

  /// provincialComputerScores
  ///
  /// In zh, this message translates to:
  /// **'省计算机成绩'**
  String get provincialComputerScores;

  /// noExamRoomInfo
  ///
  /// In zh, this message translates to:
  /// **'暂无考场信息'**
  String get noExamRoomInfo;

  /// examTaken
  ///
  /// In zh, this message translates to:
  /// **'已考'**
  String get examTaken;

  /// No description provided for @creditSuffix.
  ///
  /// In zh, this message translates to:
  /// **'{credit}学分'**
  String creditSuffix(String credit);

  /// noCreditData
  ///
  /// In zh, this message translates to:
  /// **'暂无学分数据'**
  String get noCreditData;

  /// appearance
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get appearance;

  /// followSystem
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get followSystem;

  /// light
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get light;

  /// dark
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get dark;

  /// themeColor
  ///
  /// In zh, this message translates to:
  /// **'主题色'**
  String get themeColor;

  /// No description provided for @interfaceStyle.
  ///
  /// In zh, this message translates to:
  /// **'界面风格'**
  String get interfaceStyle;

  /// No description provided for @interfaceStyleClassic.
  ///
  /// In zh, this message translates to:
  /// **'经典列表'**
  String get interfaceStyleClassic;

  /// No description provided for @interfaceStyleClassicDescription.
  ///
  /// In zh, this message translates to:
  /// **'平铺展示，简洁紧凑'**
  String get interfaceStyleClassicDescription;

  /// No description provided for @interfaceStyleCards.
  ///
  /// In zh, this message translates to:
  /// **'卡片分组'**
  String get interfaceStyleCards;

  /// No description provided for @interfaceStyleCardsDescription.
  ///
  /// In zh, this message translates to:
  /// **'相关设置分组，行间保留间隙'**
  String get interfaceStyleCardsDescription;

  /// No description provided for @interfaceStyleContinuousCards.
  ///
  /// In zh, this message translates to:
  /// **'连续卡片'**
  String get interfaceStyleContinuousCards;

  /// No description provided for @interfaceStyleContinuousCardsDescription.
  ///
  /// In zh, this message translates to:
  /// **'同组设置连成完整卡片，内部无分隔'**
  String get interfaceStyleContinuousCardsDescription;

  /// themeDynamic
  ///
  /// In zh, this message translates to:
  /// **'动态取色'**
  String get themeDynamic;

  /// themeDeepPurple
  ///
  /// In zh, this message translates to:
  /// **'深紫'**
  String get themeDeepPurple;

  /// themeBlue
  ///
  /// In zh, this message translates to:
  /// **'蓝色'**
  String get themeBlue;

  /// themeTeal
  ///
  /// In zh, this message translates to:
  /// **'青色'**
  String get themeTeal;

  /// themeGreen
  ///
  /// In zh, this message translates to:
  /// **'绿色'**
  String get themeGreen;

  /// themeOrange
  ///
  /// In zh, this message translates to:
  /// **'橙色'**
  String get themeOrange;

  /// themeRed
  ///
  /// In zh, this message translates to:
  /// **'红色'**
  String get themeRed;

  /// themePink
  ///
  /// In zh, this message translates to:
  /// **'粉色'**
  String get themePink;

  /// themeIndigo
  ///
  /// In zh, this message translates to:
  /// **'靛蓝'**
  String get themeIndigo;

  /// themeBrown
  ///
  /// In zh, this message translates to:
  /// **'棕色'**
  String get themeBrown;

  /// noCalendarData
  ///
  /// In zh, this message translates to:
  /// **'暂无校历数据'**
  String get noCalendarData;

  /// No description provided for @academicYearTerm.
  ///
  /// In zh, this message translates to:
  /// **'{startYear}-{endYear} 学年  第{term}学期'**
  String academicYearTerm(String startYear, String endYear, String term);

  /// current
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get current;

  /// noScheduleEvents
  ///
  /// In zh, this message translates to:
  /// **'暂无日程数据'**
  String get noScheduleEvents;

  /// appDescription
  ///
  /// In zh, this message translates to:
  /// **'福州大学一站式校园助手 —— 课表、成绩、考试、校历，开箱即用。'**
  String get appDescription;

  /// openSourceUrl
  ///
  /// In zh, this message translates to:
  /// **'开源地址'**
  String get openSourceUrl;

  /// contributors
  ///
  /// In zh, this message translates to:
  /// **'贡献名单'**
  String get contributors;

  /// No description provided for @commitCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 次提交'**
  String commitCount(int count);

  /// emptyClassroom
  ///
  /// In zh, this message translates to:
  /// **'空教室查询'**
  String get emptyClassroom;

  /// emptyClassroomSubtitle
  ///
  /// In zh, this message translates to:
  /// **'查找空闲教室'**
  String get emptyClassroomSubtitle;

  /// noEmptyRoomData
  ///
  /// In zh, this message translates to:
  /// **'暂无空教室数据'**
  String get noEmptyRoomData;

  /// selectDate
  ///
  /// In zh, this message translates to:
  /// **'选择日期'**
  String get selectDate;

  /// selectCampus
  ///
  /// In zh, this message translates to:
  /// **'选择校区'**
  String get selectCampus;

  /// startPeriod
  ///
  /// In zh, this message translates to:
  /// **'开始节次'**
  String get startPeriod;

  /// endPeriod
  ///
  /// In zh, this message translates to:
  /// **'结束节次'**
  String get endPeriod;

  /// query
  ///
  /// In zh, this message translates to:
  /// **'查询'**
  String get query;

  /// officeNotice
  ///
  /// In zh, this message translates to:
  /// **'教务通知'**
  String get officeNotice;

  /// officeNoticeSubtitle
  ///
  /// In zh, this message translates to:
  /// **'查看教务处通知公告'**
  String get officeNoticeSubtitle;

  /// noNoticeData
  ///
  /// In zh, this message translates to:
  /// **'暂无通知数据'**
  String get noNoticeData;

  /// No description provided for @noticeOpenOriginal.
  ///
  /// In zh, this message translates to:
  /// **'查看原文'**
  String get noticeOpenOriginal;

  /// No description provided for @noticeReadAtSource.
  ///
  /// In zh, this message translates to:
  /// **'请打开原文查看完整内容'**
  String get noticeReadAtSource;

  /// No description provided for @noticeLinkFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接'**
  String get noticeLinkFailed;

  /// No description provided for @pageN.
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页'**
  String pageN(int page);

  /// No description provided for @totalPages.
  ///
  /// In zh, this message translates to:
  /// **'共 {total} 页'**
  String totalPages(int total);

  /// openInBrowser
  ///
  /// In zh, this message translates to:
  /// **'在浏览器中打开'**
  String get openInBrowser;

  /// webView
  ///
  /// In zh, this message translates to:
  /// **'网页浏览'**
  String get webView;

  /// WebView overflow menu action to disable page injection
  ///
  /// In zh, this message translates to:
  /// **'关闭 CSS 注入'**
  String get webViewDisableCssInjection;

  /// WebView overflow menu action to enable page injection
  ///
  /// In zh, this message translates to:
  /// **'开启 CSS 注入'**
  String get webViewEnableCssInjection;

  /// Confirmation before toggling WebView injection and reloading
  ///
  /// In zh, this message translates to:
  /// **'切换 CSS 注入需要刷新当前网页，确定继续吗？'**
  String get webViewInjectionRefreshPrompt;

  /// warning shown when SSL certificate verification is bypassed in WebView
  ///
  /// In zh, this message translates to:
  /// **'SSL 证书验证已跳过，请注意网页安全'**
  String get sslWarning;

  /// refresh
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get refresh;

  /// reset
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get reset;

  /// copyLink
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get copyLink;

  /// snackbar message after copying to clipboard
  ///
  /// In zh, this message translates to:
  /// **'已复制'**
  String get copied;

  /// clearCookies
  ///
  /// In zh, this message translates to:
  /// **'清除Cookie'**
  String get clearCookies;

  /// selectSemester
  ///
  /// In zh, this message translates to:
  /// **'选择学期'**
  String get selectSemester;

  /// autoSemester
  ///
  /// In zh, this message translates to:
  /// **'自动（当前学期）'**
  String get autoSemester;

  /// checkForUpdates
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get checkForUpdates;

  /// newVersionAvailable
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get newVersionAvailable;

  /// releaseNotes
  ///
  /// In zh, this message translates to:
  /// **'更新日志'**
  String get releaseNotes;

  /// skipThisVersion
  ///
  /// In zh, this message translates to:
  /// **'跳过此版本'**
  String get skipThisVersion;

  /// Button text for disabling automatic update prompts permanently
  ///
  /// In zh, this message translates to:
  /// **'永久跳过'**
  String get skipUpdatesPermanently;

  /// downloadUpdate
  ///
  /// In zh, this message translates to:
  /// **'前往下载'**
  String get downloadUpdate;

  /// Button text for downloading and installing an update in app
  ///
  /// In zh, this message translates to:
  /// **'下载并安装'**
  String get installUpdate;

  /// Shown when no compatible update package asset is found
  ///
  /// In zh, this message translates to:
  /// **'未找到适配当前设备的安装包，已打开下载页面'**
  String get updateNoCompatiblePackage;

  /// Shown when Android install permission is required
  ///
  /// In zh, this message translates to:
  /// **'请允许安装未知来源应用后，再点击下载并安装'**
  String get updateInstallPermissionRequired;

  /// Shown when update download fails
  ///
  /// In zh, this message translates to:
  /// **'下载更新失败'**
  String get updateDownloadFailed;

  /// Shown when opening Android installer fails
  ///
  /// In zh, this message translates to:
  /// **'打开安装器失败'**
  String get updateInstallFailed;

  /// Shown while opening the Android package installer
  ///
  /// In zh, this message translates to:
  /// **'打开安装器'**
  String get updateOpeningInstaller;

  /// alreadyLatest
  ///
  /// In zh, this message translates to:
  /// **'已是最新版本'**
  String get alreadyLatest;

  /// updateCheckFailed
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败'**
  String get updateCheckFailed;

  /// showExamOnSchedule
  ///
  /// In zh, this message translates to:
  /// **'在课表中显示考试'**
  String get showExamOnSchedule;

  /// showExamOnScheduleDescription
  ///
  /// In zh, this message translates to:
  /// **'把考试安排显示在对应日期的课程表里'**
  String get showExamOnScheduleDescription;

  /// No description provided for @west2AdjustmentsEnabled.
  ///
  /// In zh, this message translates to:
  /// **'从 west2 获取调课数据'**
  String get west2AdjustmentsEnabled;

  /// No description provided for @west2AdjustmentsDescription.
  ///
  /// In zh, this message translates to:
  /// **'从西二在线补充全校调休安排，数据请以教务通知为准'**
  String get west2AdjustmentsDescription;

  /// autoAdjustCourse
  ///
  /// In zh, this message translates to:
  /// **'自动调课'**
  String get autoAdjustCourse;

  /// autoAdjustCourseDescription
  ///
  /// In zh, this message translates to:
  /// **'根据教务系统的调课记录调整课表'**
  String get autoAdjustCourseDescription;

  /// evaluation
  ///
  /// In zh, this message translates to:
  /// **'一键评议'**
  String get evaluation;

  /// evaluationSubtitle
  ///
  /// In zh, this message translates to:
  /// **'填写教师与教材评议'**
  String get evaluationSubtitle;

  /// noEvaluationData
  ///
  /// In zh, this message translates to:
  /// **'暂无待评议的课程'**
  String get noEvaluationData;

  /// evalTabXqxk
  ///
  /// In zh, this message translates to:
  /// **'学期选课'**
  String get evalTabXqxk;

  /// No description provided for @textbookEvaluation.
  ///
  /// In zh, this message translates to:
  /// **'教材评议'**
  String get textbookEvaluation;

  /// No description provided for @fillTeacherEvaluations.
  ///
  /// In zh, this message translates to:
  /// **'一键填写教师评议'**
  String get fillTeacherEvaluations;

  /// No description provided for @textbookDimension.
  ///
  /// In zh, this message translates to:
  /// **'{dimension, select, alignment{内容适配性} suitability{内容适用性} editing{编校质量} price{价格合理性} other{整体满意度}}'**
  String textbookDimension(String dimension);

  /// No description provided for @textbookRating.
  ///
  /// In zh, this message translates to:
  /// **'{rating, select, verySatisfied{非常满意} satisfied{满意} mostlySatisfied{基本满意} other{不满意}}'**
  String textbookRating(String rating);

  /// No description provided for @textbookSuggestion.
  ///
  /// In zh, this message translates to:
  /// **'意见与建议（选填）'**
  String get textbookSuggestion;

  /// No description provided for @evaluationCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 项评议'**
  String evaluationCount(int count);

  /// evalTabScore
  ///
  /// In zh, this message translates to:
  /// **'成绩查询'**
  String get evalTabScore;

  /// evalScoreHint
  ///
  /// In zh, this message translates to:
  /// **'百分制评分'**
  String get evalScoreHint;

  /// evalSelectComment
  ///
  /// In zh, this message translates to:
  /// **'选择评语'**
  String get evalSelectComment;

  /// evalCustomComment
  ///
  /// In zh, this message translates to:
  /// **'自己评价'**
  String get evalCustomComment;

  /// evalCustomHint
  ///
  /// In zh, this message translates to:
  /// **'来评价一下老师吧'**
  String get evalCustomHint;

  /// evalSubmit
  ///
  /// In zh, this message translates to:
  /// **'提交'**
  String get evalSubmit;

  /// evalSubmitAll
  ///
  /// In zh, this message translates to:
  /// **'提交已填写项'**
  String get evalSubmitAll;

  /// evalFillCaptcha
  ///
  /// In zh, this message translates to:
  /// **'填写验证码'**
  String get evalFillCaptcha;

  /// evalCaptchaRequired
  ///
  /// In zh, this message translates to:
  /// **'验证码不能为空'**
  String get evalCaptchaRequired;

  /// evalCaptchaError
  ///
  /// In zh, this message translates to:
  /// **'验证码错误'**
  String get evalCaptchaError;

  /// evalSuccess
  ///
  /// In zh, this message translates to:
  /// **'评议成功！'**
  String get evalSuccess;

  /// No description provided for @evalScoreRequired.
  ///
  /// In zh, this message translates to:
  /// **'{course} 的评分未填写'**
  String evalScoreRequired(String course);

  /// No description provided for @evalCommentRequired.
  ///
  /// In zh, this message translates to:
  /// **'{course} 的评语未填写'**
  String evalCommentRequired(String course);

  /// evalRefreshCaptcha
  ///
  /// In zh, this message translates to:
  /// **'看不清，换一张'**
  String get evalRefreshCaptcha;

  /// evalNotAvailable
  ///
  /// In zh, this message translates to:
  /// **'当前没有待评议的课程，您已经完成全部课程的评议，或评议尚未开始。'**
  String get evalNotAvailable;

  /// evalNoFilled
  ///
  /// In zh, this message translates to:
  /// **'请先填写评议内容'**
  String get evalNoFilled;

  /// No description provided for @evalSubmitFailed.
  ///
  /// In zh, this message translates to:
  /// **'评议提交失败: {error}'**
  String evalSubmitFailed(String error);

  /// No description provided for @classPeriod.
  ///
  /// In zh, this message translates to:
  /// **'第 {period} 节'**
  String classPeriod(int period);

  /// No description provided for @classPeriodRange.
  ///
  /// In zh, this message translates to:
  /// **'第 {start}-{end} 节'**
  String classPeriodRange(int start, int end);

  /// No description provided for @adjustedMark.
  ///
  /// In zh, this message translates to:
  /// **'[调课]'**
  String get adjustedMark;

  /// No description provided for @windowMinimize.
  ///
  /// In zh, this message translates to:
  /// **'最小化'**
  String get windowMinimize;

  /// No description provided for @windowMaximize.
  ///
  /// In zh, this message translates to:
  /// **'最大化'**
  String get windowMaximize;

  /// No description provided for @windowRestore.
  ///
  /// In zh, this message translates to:
  /// **'还原窗口'**
  String get windowRestore;

  /// No description provided for @windowClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭窗口'**
  String get windowClose;

  /// No description provided for @profileInfo.
  ///
  /// In zh, this message translates to:
  /// **'个人资料'**
  String get profileInfo;

  /// No description provided for @scheduleMorning.
  ///
  /// In zh, this message translates to:
  /// **'上午'**
  String get scheduleMorning;

  /// No description provided for @scheduleAfternoon.
  ///
  /// In zh, this message translates to:
  /// **'下午'**
  String get scheduleAfternoon;

  /// No description provided for @scheduleEvening.
  ///
  /// In zh, this message translates to:
  /// **'晚上'**
  String get scheduleEvening;

  /// No description provided for @scheduleExamMark.
  ///
  /// In zh, this message translates to:
  /// **'[考试]'**
  String get scheduleExamMark;

  /// No description provided for @schedulePreviousWeek.
  ///
  /// In zh, this message translates to:
  /// **'上一周'**
  String get schedulePreviousWeek;

  /// No description provided for @scheduleNextWeek.
  ///
  /// In zh, this message translates to:
  /// **'下一周'**
  String get scheduleNextWeek;

  /// No description provided for @showNonCurrentWeekCourses.
  ///
  /// In zh, this message translates to:
  /// **'显示非本周课程'**
  String get showNonCurrentWeekCourses;

  /// No description provided for @showNonCurrentWeekCoursesDescription.
  ///
  /// In zh, this message translates to:
  /// **'在课表的空闲时段淡化显示非本周课程'**
  String get showNonCurrentWeekCoursesDescription;

  /// No description provided for @nonCurrentWeekMark.
  ///
  /// In zh, this message translates to:
  /// **'[非本周]'**
  String get nonCurrentWeekMark;

  /// No description provided for @academicShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'教务快捷入口'**
  String get academicShortcuts;

  /// No description provided for @academicShortcutsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'选课、教务申请、学生证与毕业设计'**
  String get academicShortcutsSubtitle;

  /// No description provided for @openOriginalAcademicPage.
  ///
  /// In zh, this message translates to:
  /// **'打开原网站'**
  String get openOriginalAcademicPage;

  /// No description provided for @academicPageUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法解析此页，请打开原网站查看'**
  String get academicPageUnavailable;

  /// No description provided for @academicPageActionsHint.
  ///
  /// In zh, this message translates to:
  /// **'此页的办理操作请在原网站完成'**
  String get academicPageActionsHint;

  /// No description provided for @academicPageNoContent.
  ///
  /// In zh, this message translates to:
  /// **'未找到可展示的内容，请打开原网站查看'**
  String get academicPageNoContent;

  /// No description provided for @courseSelection.
  ///
  /// In zh, this message translates to:
  /// **'选课'**
  String get courseSelection;

  /// No description provided for @campusElectiveSelection.
  ///
  /// In zh, this message translates to:
  /// **'校选课'**
  String get campusElectiveSelection;

  /// No description provided for @retakeSelection.
  ///
  /// In zh, this message translates to:
  /// **'重修选课'**
  String get retakeSelection;

  /// No description provided for @minorSelection.
  ///
  /// In zh, this message translates to:
  /// **'辅修选课'**
  String get minorSelection;

  /// No description provided for @specialSupplementarySelection.
  ///
  /// In zh, this message translates to:
  /// **'特殊补选'**
  String get specialSupplementarySelection;

  /// No description provided for @academicApplications.
  ///
  /// In zh, this message translates to:
  /// **'教务申请'**
  String get academicApplications;

  /// No description provided for @majorTransferApplication.
  ///
  /// In zh, this message translates to:
  /// **'转专业申请'**
  String get majorTransferApplication;

  /// No description provided for @examDeferralApplication.
  ///
  /// In zh, this message translates to:
  /// **'缓考申请'**
  String get examDeferralApplication;

  /// No description provided for @courseExemptionApplication.
  ///
  /// In zh, this message translates to:
  /// **'免修申请'**
  String get courseExemptionApplication;

  /// No description provided for @minorApplication.
  ///
  /// In zh, this message translates to:
  /// **'辅修申请'**
  String get minorApplication;

  /// No description provided for @classroomApplication.
  ///
  /// In zh, this message translates to:
  /// **'教室申请'**
  String get classroomApplication;

  /// No description provided for @creditRecognition.
  ///
  /// In zh, this message translates to:
  /// **'学分认定'**
  String get creditRecognition;

  /// No description provided for @majorAllocation.
  ///
  /// In zh, this message translates to:
  /// **'大类分专业'**
  String get majorAllocation;

  /// No description provided for @electiveCreditConversion.
  ///
  /// In zh, this message translates to:
  /// **'选修转创拓'**
  String get electiveCreditConversion;

  /// No description provided for @jiaxiLectures.
  ///
  /// In zh, this message translates to:
  /// **'嘉锡讲坛'**
  String get jiaxiLectures;

  /// No description provided for @skipCourseSession.
  ///
  /// In zh, this message translates to:
  /// **'我不想上'**
  String get skipCourseSession;

  /// No description provided for @skipCourseSessionDescription.
  ///
  /// In zh, this message translates to:
  /// **'仅隐藏本周这一次课，可在课表设置中恢复。'**
  String get skipCourseSessionDescription;

  /// No description provided for @hiddenCourseSessions.
  ///
  /// In zh, this message translates to:
  /// **'不展示的课'**
  String get hiddenCourseSessions;

  /// No description provided for @hiddenCourseSessionsDescription.
  ///
  /// In zh, this message translates to:
  /// **'恢复课表中已隐藏的单次课程'**
  String get hiddenCourseSessionsDescription;

  /// No description provided for @noHiddenCourseSessions.
  ///
  /// In zh, this message translates to:
  /// **'暂无不展示的课'**
  String get noHiddenCourseSessions;

  /// No description provided for @restoreCourseSession.
  ///
  /// In zh, this message translates to:
  /// **'恢复展示'**
  String get restoreCourseSession;

  /// No description provided for @restoreAllCourseSessions.
  ///
  /// In zh, this message translates to:
  /// **'全部恢复'**
  String get restoreAllCourseSessions;

  /// No description provided for @learningCenter.
  ///
  /// In zh, this message translates to:
  /// **'学习中心'**
  String get learningCenter;

  /// No description provided for @ssoLogin.
  ///
  /// In zh, this message translates to:
  /// **'统一身份认证登录'**
  String get ssoLogin;

  /// No description provided for @ssoLoginDescription.
  ///
  /// In zh, this message translates to:
  /// **'使用独立的统一认证账号登录校园服务，密码不在本机保存。'**
  String get ssoLoginDescription;

  /// No description provided for @ssoSmsVerification.
  ///
  /// In zh, this message translates to:
  /// **'短信验证'**
  String get ssoSmsVerification;

  /// No description provided for @ssoSendSms.
  ///
  /// In zh, this message translates to:
  /// **'发送'**
  String get ssoSendSms;

  /// No description provided for @ssoSmsSending.
  ///
  /// In zh, this message translates to:
  /// **'发送中'**
  String get ssoSmsSending;

  /// No description provided for @ssoSmsRateLimited.
  ///
  /// In zh, this message translates to:
  /// **'验证码发送频率过快，请在倒计时结束后重试'**
  String get ssoSmsRateLimited;

  /// No description provided for @ssoResendSms.
  ///
  /// In zh, this message translates to:
  /// **'重发'**
  String get ssoResendSms;

  /// No description provided for @ssoSmsResendIn.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒'**
  String ssoSmsResendIn(int seconds);

  /// No description provided for @ssoSmsRecipient.
  ///
  /// In zh, this message translates to:
  /// **'验证码将发送至 {phone}'**
  String ssoSmsRecipient(String phone);

  /// No description provided for @ssoSmsSentTo.
  ///
  /// In zh, this message translates to:
  /// **'验证码已发送至 {phone}'**
  String ssoSmsSentTo(String phone);

  /// No description provided for @ssoSmsCode.
  ///
  /// In zh, this message translates to:
  /// **'6 位验证码'**
  String get ssoSmsCode;

  /// No description provided for @ssoVerifySms.
  ///
  /// In zh, this message translates to:
  /// **'验证'**
  String get ssoVerifySms;

  /// No description provided for @ssoLogout.
  ///
  /// In zh, this message translates to:
  /// **'退出统一认证'**
  String get ssoLogout;

  /// No description provided for @ssoLogoutDescription.
  ///
  /// In zh, this message translates to:
  /// **'退出统一认证、一码通和学习中心，保留教务登录。'**
  String get ssoLogoutDescription;

  /// No description provided for @ssoSessionExpired.
  ///
  /// In zh, this message translates to:
  /// **'学习中心登录已过期，请重新登录后重试操作。'**
  String get ssoSessionExpired;

  /// No description provided for @learningReserve.
  ///
  /// In zh, this message translates to:
  /// **'预约座位'**
  String get learningReserve;

  /// No description provided for @learningReserveSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查询空闲座位，预约学习时段'**
  String get learningReserveSubtitle;

  /// No description provided for @learningAppointments.
  ///
  /// In zh, this message translates to:
  /// **'我的预约'**
  String get learningAppointments;

  /// No description provided for @learningInstructions.
  ///
  /// In zh, this message translates to:
  /// **'预约晋江楼 4–5 层的学习座位，到场扫码签到并在离开时签退。'**
  String get learningInstructions;

  /// No description provided for @learningCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get learningCancel;

  /// No description provided for @learningConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get learningConfirm;

  /// No description provided for @learningSelectPeriod.
  ///
  /// In zh, this message translates to:
  /// **'选择日期、时段和楼层（08:00–22:30，最多 4 小时）'**
  String get learningSelectPeriod;

  /// No description provided for @learningBegin.
  ///
  /// In zh, this message translates to:
  /// **'开始时间'**
  String get learningBegin;

  /// No description provided for @learningEnd.
  ///
  /// In zh, this message translates to:
  /// **'结束时间'**
  String get learningEnd;

  /// No description provided for @learningFloor.
  ///
  /// In zh, this message translates to:
  /// **'{floor} 层'**
  String learningFloor(String floor);

  /// No description provided for @learningSeatLabel.
  ///
  /// In zh, this message translates to:
  /// **'{floor} 层 · 座位 {seat}'**
  String learningSeatLabel(String floor, String seat);

  /// No description provided for @learningAvailable.
  ///
  /// In zh, this message translates to:
  /// **'空闲'**
  String get learningAvailable;

  /// No description provided for @learningOccupied.
  ///
  /// In zh, this message translates to:
  /// **'已占用'**
  String get learningOccupied;

  /// No description provided for @learningSeatTimes.
  ///
  /// In zh, this message translates to:
  /// **'座位当日可用时段'**
  String get learningSeatTimes;

  /// No description provided for @learningReserved.
  ///
  /// In zh, this message translates to:
  /// **'预约成功，请在「我的预约」查看并按时签到。'**
  String get learningReserved;

  /// No description provided for @learningSeatList.
  ///
  /// In zh, this message translates to:
  /// **'座位列表'**
  String get learningSeatList;

  /// No description provided for @learningSeatArea.
  ///
  /// In zh, this message translates to:
  /// **'{area}区'**
  String learningSeatArea(String area);

  /// No description provided for @learningOtherArea.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get learningOtherArea;

  /// No description provided for @learningSeatGuide.
  ///
  /// In zh, this message translates to:
  /// **'座位导览图'**
  String get learningSeatGuide;

  /// No description provided for @learningSingleSeat.
  ///
  /// In zh, this message translates to:
  /// **'单人座'**
  String get learningSingleSeat;

  /// No description provided for @learningSharedSeat.
  ///
  /// In zh, this message translates to:
  /// **'多人座'**
  String get learningSharedSeat;

  /// No description provided for @learningSofaSeat.
  ///
  /// In zh, this message translates to:
  /// **'沙发座'**
  String get learningSofaSeat;

  /// No description provided for @learningSharedAndSofaSeat.
  ///
  /// In zh, this message translates to:
  /// **'多人座、沙发座'**
  String get learningSharedAndSofaSeat;

  /// No description provided for @learningAreaSummary.
  ///
  /// In zh, this message translates to:
  /// **'空闲 {available} · 已占用 {occupied}'**
  String learningAreaSummary(int available, int occupied);

  /// No description provided for @learningNoSeats.
  ///
  /// In zh, this message translates to:
  /// **'未查询到座位，请更换时段或稍后重试。'**
  String get learningNoSeats;

  /// No description provided for @learningSeatLegend.
  ///
  /// In zh, this message translates to:
  /// **'浅色座位可预约；点击占用座位查看当日可用时段。'**
  String get learningSeatLegend;

  /// No description provided for @learningSignOut.
  ///
  /// In zh, this message translates to:
  /// **'签退'**
  String get learningSignOut;

  /// No description provided for @learningCancelAppointment.
  ///
  /// In zh, this message translates to:
  /// **'取消预约'**
  String get learningCancelAppointment;

  /// No description provided for @learningActionSucceeded.
  ///
  /// In zh, this message translates to:
  /// **'操作成功'**
  String get learningActionSucceeded;

  /// No description provided for @learningUpcoming.
  ///
  /// In zh, this message translates to:
  /// **'未开始'**
  String get learningUpcoming;

  /// No description provided for @learningPending.
  ///
  /// In zh, this message translates to:
  /// **'待签到'**
  String get learningPending;

  /// No description provided for @learningSignedIn.
  ///
  /// In zh, this message translates to:
  /// **'已签到'**
  String get learningSignedIn;

  /// No description provided for @learningMissed.
  ///
  /// In zh, this message translates to:
  /// **'未签到'**
  String get learningMissed;

  /// No description provided for @learningCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get learningCancelled;

  /// No description provided for @learningCompleted.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get learningCompleted;

  /// No description provided for @learningUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知状态'**
  String get learningUnknown;

  /// No description provided for @learningAppointmentTitle.
  ///
  /// In zh, this message translates to:
  /// **'{floor} 层 {seat}'**
  String learningAppointmentTitle(String floor, String seat);

  /// No description provided for @learningNoAppointments.
  ///
  /// In zh, this message translates to:
  /// **'暂无预约记录'**
  String get learningNoAppointments;

  /// No description provided for @learningLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get learningLoadMore;

  /// No description provided for @learningScanSignIn.
  ///
  /// In zh, this message translates to:
  /// **'扫码签到'**
  String get learningScanSignIn;

  /// No description provided for @learningScannerUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'此平台暂不支持相机扫码，请使用 Android、iOS 或 macOS 设备扫描现场二维码签到。'**
  String get learningScannerUnsupported;

  /// No description provided for @learningCameraError.
  ///
  /// In zh, this message translates to:
  /// **'无法使用相机，请检查系统相机权限后重新打开扫码页面。'**
  String get learningCameraError;

  /// No description provided for @learningInvalidQr.
  ///
  /// In zh, this message translates to:
  /// **'二维码无效或已过期，请扫描现场最新二维码。'**
  String get learningInvalidQr;

  /// No description provided for @learningScanHint.
  ///
  /// In zh, this message translates to:
  /// **'请扫描学习中心现场签到二维码'**
  String get learningScanHint;

  /// No description provided for @courseReminderTitle.
  ///
  /// In zh, this message translates to:
  /// **'明日课程提醒'**
  String get courseReminderTitle;

  /// No description provided for @courseReminderDescription.
  ///
  /// In zh, this message translates to:
  /// **'每天提醒明天最早的课程，无课时提醒休息'**
  String get courseReminderDescription;

  /// No description provided for @courseReminderUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认明天的课程，请打开应用刷新课表和校历。'**
  String get courseReminderUnknown;

  /// No description provided for @courseReminderRest.
  ///
  /// In zh, this message translates to:
  /// **'明天没有课，好好休息吧！'**
  String get courseReminderRest;

  /// No description provided for @courseReminderCourse.
  ///
  /// In zh, this message translates to:
  /// **'明天最早 {time} · {course} · {location}'**
  String courseReminderCourse(String time, String course, String location);

  /// No description provided for @reminderTime.
  ///
  /// In zh, this message translates to:
  /// **'提醒时间'**
  String get reminderTime;

  /// No description provided for @reminderBeijingTime.
  ///
  /// In zh, this message translates to:
  /// **'北京时间 {time}'**
  String reminderBeijingTime(String time);

  /// No description provided for @reminderPermissionsRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先允许通知和精确闹钟，再开启提醒。'**
  String get reminderPermissionsRequired;

  /// No description provided for @reminderNotificationPermission.
  ///
  /// In zh, this message translates to:
  /// **'通知权限'**
  String get reminderNotificationPermission;

  /// No description provided for @reminderExactPermission.
  ///
  /// In zh, this message translates to:
  /// **'精确闹钟权限'**
  String get reminderExactPermission;

  /// No description provided for @reminderPermissionGranted.
  ///
  /// In zh, this message translates to:
  /// **'已允许，点击管理系统权限'**
  String get reminderPermissionGranted;

  /// No description provided for @reminderPermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'未允许，点击前往系统设置'**
  String get reminderPermissionDenied;

  /// No description provided for @reminderPermissionLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取权限'**
  String get reminderPermissionLoading;

  /// No description provided for @reminderFailed.
  ///
  /// In zh, this message translates to:
  /// **'提醒设置失败，请检查权限后重试。'**
  String get reminderFailed;

  /// No description provided for @permissionManagement.
  ///
  /// In zh, this message translates to:
  /// **'权限管理'**
  String get permissionManagement;

  /// No description provided for @permissionManagementSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看应用需要的权限和授权状态'**
  String get permissionManagementSubtitle;

  /// No description provided for @permissionManagementDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看权限用途、授权状态并管理应用权限'**
  String get permissionManagementDescription;

  /// No description provided for @appPermissionSettings.
  ///
  /// In zh, this message translates to:
  /// **'应用系统设置'**
  String get appPermissionSettings;

  /// No description provided for @permissionSettingsFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开系统权限设置，请重试。'**
  String get permissionSettingsFailed;

  /// No description provided for @permissionLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取应用权限，请重试。'**
  String get permissionLoadFailed;

  /// No description provided for @permissionAllowed.
  ///
  /// In zh, this message translates to:
  /// **'已允许'**
  String get permissionAllowed;

  /// No description provided for @permissionNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'未允许'**
  String get permissionNotAllowed;

  /// No description provided for @permissionSpecial.
  ///
  /// In zh, this message translates to:
  /// **'特殊访问权限'**
  String get permissionSpecial;

  /// No description provided for @permissionRuntime.
  ///
  /// In zh, this message translates to:
  /// **'运行时权限'**
  String get permissionRuntime;

  /// No description provided for @permissionInstall.
  ///
  /// In zh, this message translates to:
  /// **'安装时权限'**
  String get permissionInstall;

  /// No description provided for @reminderNotificationStyle.
  ///
  /// In zh, this message translates to:
  /// **'锁屏与通知样式'**
  String get reminderNotificationStyle;

  /// No description provided for @reminderNotificationStyleDescription.
  ///
  /// In zh, this message translates to:
  /// **'管理课程提醒的锁屏显示、声音与横幅'**
  String get reminderNotificationStyleDescription;

  /// No description provided for @permissionPurposeNotifications.
  ///
  /// In zh, this message translates to:
  /// **'发送课程与定时任务通知'**
  String get permissionPurposeNotifications;

  /// No description provided for @permissionPurposeLiveUpdates.
  ///
  /// In zh, this message translates to:
  /// **'在状态栏和锁屏突出显示正在进行的课程'**
  String get permissionPurposeLiveUpdates;

  /// No description provided for @permissionPurposeAlarms.
  ///
  /// In zh, this message translates to:
  /// **'按设定时间执行后台任务'**
  String get permissionPurposeAlarms;

  /// No description provided for @permissionPurposeCamera.
  ///
  /// In zh, this message translates to:
  /// **'扫描学习中心签到二维码'**
  String get permissionPurposeCamera;

  /// No description provided for @permissionPurposeLocation.
  ///
  /// In zh, this message translates to:
  /// **'向晚点名网页提供当前位置以校验签到范围'**
  String get permissionPurposeLocation;

  /// No description provided for @permissionNameCoarseLocation.
  ///
  /// In zh, this message translates to:
  /// **'大致位置'**
  String get permissionNameCoarseLocation;

  /// No description provided for @permissionNameFineLocation.
  ///
  /// In zh, this message translates to:
  /// **'精确位置'**
  String get permissionNameFineLocation;

  /// No description provided for @permissionPurposeInstall.
  ///
  /// In zh, this message translates to:
  /// **'安装应用更新'**
  String get permissionPurposeInstall;

  /// No description provided for @permissionPurposeInternet.
  ///
  /// In zh, this message translates to:
  /// **'联网获取课表、成绩和校园服务数据'**
  String get permissionPurposeInternet;

  /// No description provided for @permissionPurposeWake.
  ///
  /// In zh, this message translates to:
  /// **'后台任务执行时保持设备唤醒'**
  String get permissionPurposeWake;

  /// No description provided for @permissionPurposeBoot.
  ///
  /// In zh, this message translates to:
  /// **'设备重启后恢复定时任务'**
  String get permissionPurposeBoot;

  /// No description provided for @courseReminderSettings.
  ///
  /// In zh, this message translates to:
  /// **'早课提醒'**
  String get courseReminderSettings;

  /// No description provided for @courseReminderSettingsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'每天晚上提醒明天最早的课程'**
  String get courseReminderSettingsSubtitle;

  /// No description provided for @permissionNameNotifications.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get permissionNameNotifications;

  /// No description provided for @permissionNameLiveUpdates.
  ///
  /// In zh, this message translates to:
  /// **'实况通知'**
  String get permissionNameLiveUpdates;

  /// No description provided for @permissionNameAlarms.
  ///
  /// In zh, this message translates to:
  /// **'精确闹钟'**
  String get permissionNameAlarms;

  /// No description provided for @permissionNameCamera.
  ///
  /// In zh, this message translates to:
  /// **'相机'**
  String get permissionNameCamera;

  /// No description provided for @permissionNameInstall.
  ///
  /// In zh, this message translates to:
  /// **'安装应用'**
  String get permissionNameInstall;

  /// No description provided for @permissionNameInternet.
  ///
  /// In zh, this message translates to:
  /// **'网络访问'**
  String get permissionNameInternet;

  /// No description provided for @permissionNameWake.
  ///
  /// In zh, this message translates to:
  /// **'保持唤醒'**
  String get permissionNameWake;

  /// No description provided for @permissionNameBoot.
  ///
  /// In zh, this message translates to:
  /// **'接收开机通知'**
  String get permissionNameBoot;

  /// No description provided for @thirdPartyServices.
  ///
  /// In zh, this message translates to:
  /// **'第三方服务'**
  String get thirdPartyServices;

  /// No description provided for @thirdPartyDescription.
  ///
  /// In zh, this message translates to:
  /// **'管理西二在线调休补充与历年卷服务'**
  String get thirdPartyDescription;

  /// No description provided for @thirdPartyDisabled.
  ///
  /// In zh, this message translates to:
  /// **'尚未启用，请前往第三方服务设置'**
  String get thirdPartyDisabled;

  /// No description provided for @accessTip.
  ///
  /// In zh, this message translates to:
  /// **'询问'**
  String get accessTip;

  /// No description provided for @accessAllow.
  ///
  /// In zh, this message translates to:
  /// **'开启'**
  String get accessAllow;

  /// No description provided for @accessHide.
  ///
  /// In zh, this message translates to:
  /// **'隐藏'**
  String get accessHide;

  /// No description provided for @pastPapers.
  ///
  /// In zh, this message translates to:
  /// **'历年卷'**
  String get pastPapers;

  /// No description provided for @pastPapersDescription.
  ///
  /// In zh, this message translates to:
  /// **'从西二在线获取历年试卷目录与下载链接'**
  String get pastPapersDescription;

  /// No description provided for @campusServices.
  ///
  /// In zh, this message translates to:
  /// **'校园服务'**
  String get campusServices;

  /// No description provided for @campusServicesDescription.
  ///
  /// In zh, this message translates to:
  /// **'按需打开学校官方服务；需要登录的服务复用统一身份认证。'**
  String get campusServicesDescription;

  /// No description provided for @campusDormRepair.
  ///
  /// In zh, this message translates to:
  /// **'公寓报修'**
  String get campusDormRepair;

  /// No description provided for @campusReservations.
  ///
  /// In zh, this message translates to:
  /// **'综合预约'**
  String get campusReservations;

  /// No description provided for @campusLibraryReservation.
  ///
  /// In zh, this message translates to:
  /// **'图书馆预约'**
  String get campusLibraryReservation;

  /// No description provided for @campusLostAndFound.
  ///
  /// In zh, this message translates to:
  /// **'失物招领'**
  String get campusLostAndFound;

  /// No description provided for @campusAttendance.
  ///
  /// In zh, this message translates to:
  /// **'晚点名签到'**
  String get campusAttendance;

  /// No description provided for @campusElectricBike.
  ///
  /// In zh, this message translates to:
  /// **'电动车管理'**
  String get campusElectricBike;

  /// No description provided for @campusYiban.
  ///
  /// In zh, this message translates to:
  /// **'校本化（易班）'**
  String get campusYiban;

  /// No description provided for @webViewLoadError.
  ///
  /// In zh, this message translates to:
  /// **'网页加载失败'**
  String get webViewLoadError;

  /// No description provided for @customCourses.
  ///
  /// In zh, this message translates to:
  /// **'自定义课程'**
  String get customCourses;

  /// No description provided for @customCoursesDescription.
  ///
  /// In zh, this message translates to:
  /// **'管理当前账号各学期的自定义课程'**
  String get customCoursesDescription;

  /// No description provided for @customCoursesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前学期暂无自定义课程'**
  String get customCoursesEmpty;

  /// No description provided for @customCourseAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加课程'**
  String get customCourseAdd;

  /// No description provided for @customCourseEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑课程'**
  String get customCourseEdit;

  /// No description provided for @customCourseDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除课程'**
  String get customCourseDelete;

  /// No description provided for @customCourseSave.
  ///
  /// In zh, this message translates to:
  /// **'保存课程'**
  String get customCourseSave;

  /// No description provided for @customCourseName.
  ///
  /// In zh, this message translates to:
  /// **'课程名称'**
  String get customCourseName;

  /// No description provided for @customCourseTeacher.
  ///
  /// In zh, this message translates to:
  /// **'教师（选填）'**
  String get customCourseTeacher;

  /// No description provided for @customCourseLocation.
  ///
  /// In zh, this message translates to:
  /// **'地点（选填）'**
  String get customCourseLocation;

  /// No description provided for @customCourseRemark.
  ///
  /// In zh, this message translates to:
  /// **'备注（选填）'**
  String get customCourseRemark;

  /// No description provided for @customCourseWeekday.
  ///
  /// In zh, this message translates to:
  /// **'星期'**
  String get customCourseWeekday;

  /// No description provided for @customCourseStartWeek.
  ///
  /// In zh, this message translates to:
  /// **'起始周'**
  String get customCourseStartWeek;

  /// No description provided for @customCourseEndWeek.
  ///
  /// In zh, this message translates to:
  /// **'结束周'**
  String get customCourseEndWeek;

  /// No description provided for @customCourseRepeat.
  ///
  /// In zh, this message translates to:
  /// **'重复方式'**
  String get customCourseRepeat;

  /// No description provided for @customCourseEveryWeek.
  ///
  /// In zh, this message translates to:
  /// **'每周'**
  String get customCourseEveryWeek;

  /// No description provided for @customCourseOddWeeks.
  ///
  /// In zh, this message translates to:
  /// **'单周'**
  String get customCourseOddWeeks;

  /// No description provided for @customCourseEvenWeeks.
  ///
  /// In zh, this message translates to:
  /// **'双周'**
  String get customCourseEvenWeeks;

  /// No description provided for @customCourseColor.
  ///
  /// In zh, this message translates to:
  /// **'课程颜色'**
  String get customCourseColor;

  /// No description provided for @customCourseNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入课程名称'**
  String get customCourseNameRequired;

  /// No description provided for @customCourseTermHint.
  ///
  /// In zh, this message translates to:
  /// **'六位学期编号，例如 202601'**
  String get customCourseTermHint;

  /// No description provided for @customCourseTermInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入六位学期编号'**
  String get customCourseTermInvalid;

  /// No description provided for @customCourseRangeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'结束周或结束节次不能早于起始值'**
  String get customCourseRangeInvalid;

  /// No description provided for @customCourseLoginRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先登录教务账号后管理课程'**
  String get customCourseLoginRequired;

  /// No description provided for @webdavAutoSync.
  ///
  /// In zh, this message translates to:
  /// **'每次打开自动同步'**
  String get webdavAutoSync;

  /// No description provided for @webdavAutoSyncDescription.
  ///
  /// In zh, this message translates to:
  /// **'在启动或返回应用时自动同步，两端都有改动时请手动选择'**
  String get webdavAutoSyncDescription;

  /// No description provided for @webdavAutoSyncConflict.
  ///
  /// In zh, this message translates to:
  /// **'两端数据不同，请前往 WebDAV 手动上传或下载。'**
  String get webdavAutoSyncConflict;

  /// No description provided for @webdavAutoSyncManualUpload.
  ///
  /// In zh, this message translates to:
  /// **'服务器不支持防冲突覆盖，请前往 WebDAV 手动上传。'**
  String get webdavAutoSyncManualUpload;

  /// No description provided for @webdavAutoSyncFailed.
  ///
  /// In zh, this message translates to:
  /// **'自动同步失败，请在 WebDAV 设置中检查连接。'**
  String get webdavAutoSyncFailed;

  /// No description provided for @webdavTestConnection.
  ///
  /// In zh, this message translates to:
  /// **'测试连接'**
  String get webdavTestConnection;

  /// No description provided for @webdavTestDescription.
  ///
  /// In zh, this message translates to:
  /// **'测试会自动创建缺失目录，并临时写入、读取及删除一个文件。'**
  String get webdavTestDescription;

  /// No description provided for @webdavConnectionValid.
  ///
  /// In zh, this message translates to:
  /// **'连接有效，目录可读写且测试文件已清理。'**
  String get webdavConnectionValid;

  /// No description provided for @webdavSync.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 同步'**
  String get webdavSync;

  /// No description provided for @webdavDescription.
  ///
  /// In zh, this message translates to:
  /// **'通过 WebDAV 同步设置及课程记录，不含登录信息与缓存'**
  String get webdavDescription;

  /// No description provided for @webdavDirectory.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 目录地址'**
  String get webdavDirectory;

  /// No description provided for @webdavDirectoryHint.
  ///
  /// In zh, this message translates to:
  /// **'填写同步目录地址，上传时会自动创建缺失的文件夹。'**
  String get webdavDirectoryHint;

  /// No description provided for @webdavUsername.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 用户名'**
  String get webdavUsername;

  /// No description provided for @webdavSave.
  ///
  /// In zh, this message translates to:
  /// **'测试并保存'**
  String get webdavSave;

  /// No description provided for @webdavSaved.
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 配置已保存'**
  String get webdavSaved;

  /// No description provided for @webdavUpload.
  ///
  /// In zh, this message translates to:
  /// **'上传到 WebDAV'**
  String get webdavUpload;

  /// No description provided for @webdavDownload.
  ///
  /// In zh, this message translates to:
  /// **'下载并覆盖本地'**
  String get webdavDownload;

  /// No description provided for @webdavUploaded.
  ///
  /// In zh, this message translates to:
  /// **'同步数据已上传'**
  String get webdavUploaded;

  /// No description provided for @webdavDownloaded.
  ///
  /// In zh, this message translates to:
  /// **'设置和课程记录已恢复'**
  String get webdavDownloaded;

  /// No description provided for @webdavCreateDescription.
  ///
  /// In zh, this message translates to:
  /// **'将当前设置和课程记录上传到此目录？'**
  String get webdavCreateDescription;

  /// No description provided for @webdavUploadDescription.
  ///
  /// In zh, this message translates to:
  /// **'用当前设备的数据覆盖远端备份？'**
  String get webdavUploadDescription;

  /// No description provided for @webdavDownloadDescription.
  ///
  /// In zh, this message translates to:
  /// **'用备份覆盖本地设置和所有账号的自定义及隐藏课程记录，保留登录状态？'**
  String get webdavDownloadDescription;

  /// No description provided for @webdavRemoteUpdated.
  ///
  /// In zh, this message translates to:
  /// **'备份时间'**
  String get webdavRemoteUpdated;

  /// No description provided for @webdavCustomCourses.
  ///
  /// In zh, this message translates to:
  /// **'自定义课程数'**
  String get webdavCustomCourses;

  /// No description provided for @webdavHiddenCourses.
  ///
  /// In zh, this message translates to:
  /// **'隐藏课程记录数'**
  String get webdavHiddenCourses;

  /// No description provided for @webdavNotFound.
  ///
  /// In zh, this message translates to:
  /// **'远端没有同步文件，请先上传'**
  String get webdavNotFound;

  /// No description provided for @webdavCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get webdavCancel;

  /// No description provided for @webdavConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get webdavConfirm;

  /// No description provided for @cultivatePlan.
  ///
  /// In zh, this message translates to:
  /// **'培养计划'**
  String get cultivatePlan;

  /// No description provided for @cultivatePlanDescription.
  ///
  /// In zh, this message translates to:
  /// **'按年级、学院和专业查找教务处培养方案'**
  String get cultivatePlanDescription;

  /// No description provided for @selectPlanManually.
  ///
  /// In zh, this message translates to:
  /// **'在教务处手动选择培养计划'**
  String get selectPlanManually;

  /// No description provided for @studentCardServices.
  ///
  /// In zh, this message translates to:
  /// **'学生证与附卡'**
  String get studentCardServices;

  /// No description provided for @replaceStudentCard.
  ///
  /// In zh, this message translates to:
  /// **'补办学生证'**
  String get replaceStudentCard;

  /// No description provided for @replaceSupplementaryCard.
  ///
  /// In zh, this message translates to:
  /// **'补办附卡'**
  String get replaceSupplementaryCard;

  /// No description provided for @changeTravelRoute.
  ///
  /// In zh, this message translates to:
  /// **'更改乘车区间'**
  String get changeTravelRoute;

  /// No description provided for @graduationProject.
  ///
  /// In zh, this message translates to:
  /// **'毕业设计（论文）'**
  String get graduationProject;

  /// No description provided for @papersHidden.
  ///
  /// In zh, this message translates to:
  /// **'历年卷入口已隐藏'**
  String get papersHidden;

  /// No description provided for @papersSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索当前目录'**
  String get papersSearch;

  /// No description provided for @papersRoot.
  ///
  /// In zh, this message translates to:
  /// **'试卷根目录'**
  String get papersRoot;

  /// No description provided for @papersParent.
  ///
  /// In zh, this message translates to:
  /// **'返回上一级目录'**
  String get papersParent;

  /// No description provided for @papersEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前目录没有匹配的试卷或文件夹'**
  String get papersEmpty;

  /// No description provided for @papersOpenDescription.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器查看或下载试卷，也可复制下载链接。'**
  String get papersOpenDescription;

  /// No description provided for @papersOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开浏览器，请复制链接后手动打开'**
  String get papersOpenFailed;

  /// No description provided for @utilityPayment.
  ///
  /// In zh, this message translates to:
  /// **'水电缴费'**
  String get utilityPayment;

  /// No description provided for @utilityDescription.
  ///
  /// In zh, this message translates to:
  /// **'选择校区后跳转建行 App 查询和缴纳宿舍水电费。'**
  String get utilityDescription;

  /// No description provided for @utilityMobileRequired.
  ///
  /// In zh, this message translates to:
  /// **'宿舍水电缴费需要手机上的中国建设银行 App，请在 Android 或 iPhone 上使用此功能。'**
  String get utilityMobileRequired;

  /// No description provided for @utilityCampusQishan.
  ///
  /// In zh, this message translates to:
  /// **'旗山校区'**
  String get utilityCampusQishan;

  /// No description provided for @utilityCampusTongpan.
  ///
  /// In zh, this message translates to:
  /// **'铜盘校区'**
  String get utilityCampusTongpan;

  /// No description provided for @utilityCampusJinjiang.
  ///
  /// In zh, this message translates to:
  /// **'晋江校区'**
  String get utilityCampusJinjiang;

  /// No description provided for @utilityCampusYishan.
  ///
  /// In zh, this message translates to:
  /// **'怡山校区'**
  String get utilityCampusYishan;

  /// No description provided for @utilityOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开建设银行 App'**
  String get utilityOpenFailed;

  /// No description provided for @utilityInstallDescription.
  ///
  /// In zh, this message translates to:
  /// **'请安装建行 App，或复制缴费链接后重试。'**
  String get utilityInstallDescription;

  /// No description provided for @utilityClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get utilityClose;

  /// No description provided for @utilityCopyLink.
  ///
  /// In zh, this message translates to:
  /// **'复制缴费链接'**
  String get utilityCopyLink;

  /// No description provided for @utilityCopied.
  ///
  /// In zh, this message translates to:
  /// **'缴费链接已复制'**
  String get utilityCopied;

  /// No description provided for @utilityInstall.
  ///
  /// In zh, this message translates to:
  /// **'下载建行 App'**
  String get utilityInstall;

  /// No description provided for @utilityDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开下载页面，请前往应用商店搜索中国建设银行'**
  String get utilityDownloadFailed;

  /// No description provided for @reminderXiaomiNotice.
  ///
  /// In zh, this message translates to:
  /// **'系统限制提醒'**
  String get reminderXiaomiNotice;

  /// No description provided for @reminderXiaomiDescription.
  ///
  /// In zh, this message translates to:
  /// **'由于 MIUI / HyperOS 限制了应用在后台推送本地通知，该功能不可用，您可尝试在 root 后解锁此限制。'**
  String get reminderXiaomiDescription;

  /// No description provided for @gradesSummaryTitle.
  ///
  /// In zh, this message translates to:
  /// **'学期汇总'**
  String get gradesSummaryTitle;

  /// No description provided for @gradesSummaryTotalCredits.
  ///
  /// In zh, this message translates to:
  /// **'总修学分'**
  String get gradesSummaryTotalCredits;

  /// No description provided for @gradesSummaryHighestScore.
  ///
  /// In zh, this message translates to:
  /// **'单科最高'**
  String get gradesSummaryHighestScore;

  /// No description provided for @gradesSummaryEstimatedGpa.
  ///
  /// In zh, this message translates to:
  /// **'估算 GPA'**
  String get gradesSummaryEstimatedGpa;

  /// No description provided for @gradesSummaryMissingValue.
  ///
  /// In zh, this message translates to:
  /// **'缺失'**
  String get gradesSummaryMissingValue;

  /// No description provided for @gradesSummaryNoGpa.
  ///
  /// In zh, this message translates to:
  /// **'无适用课程'**
  String get gradesSummaryNoGpa;

  /// No description provided for @gradesSummaryIncompleteGpa.
  ///
  /// In zh, this message translates to:
  /// **'部分课程的学分或绩点缺失，暂无法估算。'**
  String get gradesSummaryIncompleteGpa;

  /// No description provided for @gradesSummaryIncompleteCredits.
  ///
  /// In zh, this message translates to:
  /// **'部分课程学分缺失，总修学分仅统计已知值。'**
  String get gradesSummaryIncompleteCredits;

  /// No description provided for @gradesSummaryGpaNote.
  ///
  /// In zh, this message translates to:
  /// **'按课程学分加权，仅供参考，以教务处为准。'**
  String get gradesSummaryGpaNote;

  /// No description provided for @gradesSummaryRules.
  ///
  /// In zh, this message translates to:
  /// **'已出分的补考替代原记录，同一课程不重复计学分；不计绩点类别、二专业和两级制课程不参与 GPA。'**
  String get gradesSummaryRules;

  /// No description provided for @gradesMissingGpa.
  ///
  /// In zh, this message translates to:
  /// **'绩点缺失'**
  String get gradesMissingGpa;

  /// No description provided for @campusServicesLife.
  ///
  /// In zh, this message translates to:
  /// **'生活与住宿'**
  String get campusServicesLife;

  /// No description provided for @campusServicesBookings.
  ///
  /// In zh, this message translates to:
  /// **'空间与预约'**
  String get campusServicesBookings;

  /// No description provided for @campusServicesGrowth.
  ///
  /// In zh, this message translates to:
  /// **'学习与活动'**
  String get campusServicesGrowth;

  /// No description provided for @campusServicesOffice.
  ///
  /// In zh, this message translates to:
  /// **'信息与办事'**
  String get campusServicesOffice;

  /// No description provided for @campusServicesNetwork.
  ///
  /// In zh, this message translates to:
  /// **'地图与校园网'**
  String get campusServicesNetwork;

  /// No description provided for @campusDormRepairDescription.
  ///
  /// In zh, this message translates to:
  /// **'提交公寓设施报修，查看维修进度。'**
  String get campusDormRepairDescription;

  /// No description provided for @campusReservationsDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校综合预约平台办理预约。'**
  String get campusReservationsDescription;

  /// No description provided for @campusLibraryReservationDescription.
  ///
  /// In zh, this message translates to:
  /// **'查询并预约图书馆座位。'**
  String get campusLibraryReservationDescription;

  /// No description provided for @campusLostAndFoundDescription.
  ///
  /// In zh, this message translates to:
  /// **'发布和查找校园失物招领信息。'**
  String get campusLostAndFoundDescription;

  /// No description provided for @campusAttendanceDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入晚点名平台完成签到。'**
  String get campusAttendanceDescription;

  /// No description provided for @campusElectricBikeDescription.
  ///
  /// In zh, this message translates to:
  /// **'办理校园电动车相关管理业务。'**
  String get campusElectricBikeDescription;

  /// No description provided for @campusYibanDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入校本化易班校园服务。'**
  String get campusYibanDescription;

  /// No description provided for @campusMailbox.
  ///
  /// In zh, this message translates to:
  /// **'福大邮箱'**
  String get campusMailbox;

  /// No description provided for @campusMailboxDescription.
  ///
  /// In zh, this message translates to:
  /// **'开通和使用学校提供的电子邮箱。'**
  String get campusMailboxDescription;

  /// No description provided for @campusQuickResponse.
  ///
  /// In zh, this message translates to:
  /// **'马上就办'**
  String get campusQuickResponse;

  /// No description provided for @campusQuickResponseDescription.
  ///
  /// In zh, this message translates to:
  /// **'提交校园诉求和意见建议。'**
  String get campusQuickResponseDescription;

  /// No description provided for @campusTrustedDocuments.
  ///
  /// In zh, this message translates to:
  /// **'可信电子文档'**
  String get campusTrustedDocuments;

  /// No description provided for @campusTrustedDocumentsDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校可信电子文档系统办理业务。'**
  String get campusTrustedDocumentsDescription;

  /// No description provided for @campusOfficialNotices.
  ///
  /// In zh, this message translates to:
  /// **'通知文件系统'**
  String get campusOfficialNotices;

  /// No description provided for @campusOfficialNoticesDescription.
  ///
  /// In zh, this message translates to:
  /// **'浏览学校发布的通知和文件。'**
  String get campusOfficialNoticesDescription;

  /// No description provided for @campusYouthLeague.
  ///
  /// In zh, this message translates to:
  /// **'团委管理服务'**
  String get campusYouthLeague;

  /// No description provided for @campusYouthLeagueDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入团委管理服务平台办理团务。'**
  String get campusYouthLeagueDescription;

  /// No description provided for @campusStudentAffairs.
  ///
  /// In zh, this message translates to:
  /// **'一站式智慧学工'**
  String get campusStudentAffairs;

  /// No description provided for @campusStudentAffairsDescription.
  ///
  /// In zh, this message translates to:
  /// **'办理学生事务并查看学工服务。'**
  String get campusStudentAffairsDescription;

  /// No description provided for @campusLectureReports.
  ///
  /// In zh, this message translates to:
  /// **'讲座报告'**
  String get campusLectureReports;

  /// No description provided for @campusLectureReportsDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看学校公开发布的讲座与报告。'**
  String get campusLectureReportsDescription;

  /// No description provided for @campusCertifications.
  ///
  /// In zh, this message translates to:
  /// **'考证信息'**
  String get campusCertifications;

  /// No description provided for @campusCertificationsDescription.
  ///
  /// In zh, this message translates to:
  /// **'查询校园考证和资格考试信息。'**
  String get campusCertificationsDescription;

  /// No description provided for @campusElectricBikeRegistration.
  ///
  /// In zh, this message translates to:
  /// **'电动车登记'**
  String get campusElectricBikeRegistration;

  /// No description provided for @campusElectricBikeRegistrationDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校电动车登记系统。'**
  String get campusElectricBikeRegistrationDescription;

  /// No description provided for @campusUnifiedPayment.
  ///
  /// In zh, this message translates to:
  /// **'统一支付'**
  String get campusUnifiedPayment;

  /// No description provided for @campusUnifiedPaymentDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校统一支付平台办理缴费。'**
  String get campusUnifiedPaymentDescription;

  /// No description provided for @campusCardServices.
  ///
  /// In zh, this message translates to:
  /// **'一卡通服务'**
  String get campusCardServices;

  /// No description provided for @campusCardServicesDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校一卡通服务平台。'**
  String get campusCardServicesDescription;

  /// No description provided for @campusForms.
  ///
  /// In zh, this message translates to:
  /// **'一表通'**
  String get campusForms;

  /// No description provided for @campusFormsDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校一表通平台填报表单。'**
  String get campusFormsDescription;

  /// No description provided for @campusResume.
  ///
  /// In zh, this message translates to:
  /// **'个人简历'**
  String get campusResume;

  /// No description provided for @campusResumeDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看和维护校园服务中的个人简历。'**
  String get campusResumeDescription;

  /// No description provided for @campusVenueReservation.
  ///
  /// In zh, this message translates to:
  /// **'场地预约'**
  String get campusVenueReservation;

  /// No description provided for @campusVenueReservationDescription.
  ///
  /// In zh, this message translates to:
  /// **'查询和预约学校开放的场地。'**
  String get campusVenueReservationDescription;

  /// No description provided for @campusNewStudentServices.
  ///
  /// In zh, this message translates to:
  /// **'迎新服务'**
  String get campusNewStudentServices;

  /// No description provided for @campusNewStudentServicesDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看新生报到及迎新办理事项。'**
  String get campusNewStudentServicesDescription;

  /// No description provided for @campusIdentityVerification.
  ///
  /// In zh, this message translates to:
  /// **'实名身份核验'**
  String get campusIdentityVerification;

  /// No description provided for @campusIdentityVerificationDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校实名身份核验服务。'**
  String get campusIdentityVerificationDescription;

  /// No description provided for @campusMap.
  ///
  /// In zh, this message translates to:
  /// **'校园地图'**
  String get campusMap;

  /// No description provided for @campusMapDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看校园地图并查找校内地点。'**
  String get campusMapDescription;

  /// No description provided for @campusActivities.
  ///
  /// In zh, this message translates to:
  /// **'校园活动'**
  String get campusActivities;

  /// No description provided for @campusActivitiesDescription.
  ///
  /// In zh, this message translates to:
  /// **'浏览校园活动并查看活动详情。'**
  String get campusActivitiesDescription;

  /// No description provided for @campusSavedActivities.
  ///
  /// In zh, this message translates to:
  /// **'校园活动收藏'**
  String get campusSavedActivities;

  /// No description provided for @campusSavedActivitiesDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看已收藏的校园活动。'**
  String get campusSavedActivitiesDescription;

  /// No description provided for @campusNetworkRepair.
  ///
  /// In zh, this message translates to:
  /// **'校园网报修'**
  String get campusNetworkRepair;

  /// No description provided for @campusNetworkRepairDescription.
  ///
  /// In zh, this message translates to:
  /// **'提交校园网络故障报修。'**
  String get campusNetworkRepairDescription;

  /// No description provided for @campusNetworkGuide.
  ///
  /// In zh, this message translates to:
  /// **'校园网接入指南'**
  String get campusNetworkGuide;

  /// No description provided for @campusNetworkGuideDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看校园网络接入说明。'**
  String get campusNetworkGuideDescription;

  /// No description provided for @campusReturnReservation.
  ///
  /// In zh, this message translates to:
  /// **'集体返校预约'**
  String get campusReturnReservation;

  /// No description provided for @campusReturnReservationDescription.
  ///
  /// In zh, this message translates to:
  /// **'办理集体返校相关预约。'**
  String get campusReturnReservationDescription;

  /// No description provided for @campusPartyTraining.
  ///
  /// In zh, this message translates to:
  /// **'党员培训'**
  String get campusPartyTraining;

  /// No description provided for @campusPartyTrainingDescription.
  ///
  /// In zh, this message translates to:
  /// **'进入学校党员培训平台学习。'**
  String get campusPartyTrainingDescription;

  /// No description provided for @campusAccommodation.
  ///
  /// In zh, this message translates to:
  /// **'住宿服务申请'**
  String get campusAccommodation;

  /// No description provided for @campusAccommodationDescription.
  ///
  /// In zh, this message translates to:
  /// **'提交住宿服务相关申请。'**
  String get campusAccommodationDescription;

  /// No description provided for @jobFairTitle.
  ///
  /// In zh, this message translates to:
  /// **'招聘会／宣讲会'**
  String get jobFairTitle;

  /// No description provided for @jobFairDescription.
  ///
  /// In zh, this message translates to:
  /// **'查看学校发布的招聘活动，时间均为北京时间。'**
  String get jobFairDescription;

  /// No description provided for @jobFairPreviousMonth.
  ///
  /// In zh, this message translates to:
  /// **'上个月'**
  String get jobFairPreviousMonth;

  /// No description provided for @jobFairNextMonth.
  ///
  /// In zh, this message translates to:
  /// **'下个月'**
  String get jobFairNextMonth;

  /// No description provided for @jobFairCurrentMonth.
  ///
  /// In zh, this message translates to:
  /// **'回到本月'**
  String get jobFairCurrentMonth;

  /// No description provided for @jobFairSelectMonth.
  ///
  /// In zh, this message translates to:
  /// **'选择月份'**
  String get jobFairSelectMonth;

  /// No description provided for @jobFairUpcoming.
  ///
  /// In zh, this message translates to:
  /// **'未开始'**
  String get jobFairUpcoming;

  /// No description provided for @jobFairPast.
  ///
  /// In zh, this message translates to:
  /// **'往期活动'**
  String get jobFairPast;

  /// No description provided for @jobFairRecruitment.
  ///
  /// In zh, this message translates to:
  /// **'招聘会'**
  String get jobFairRecruitment;

  /// No description provided for @jobFairKeynote.
  ///
  /// In zh, this message translates to:
  /// **'宣讲会'**
  String get jobFairKeynote;

  /// No description provided for @jobFairNoEvents.
  ///
  /// In zh, this message translates to:
  /// **'本月暂无招聘会或宣讲会'**
  String get jobFairNoEvents;

  /// No description provided for @jobFairUnknownTitle.
  ///
  /// In zh, this message translates to:
  /// **'未公布活动名称'**
  String get jobFairUnknownTitle;

  /// No description provided for @jobFairUnknownPlace.
  ///
  /// In zh, this message translates to:
  /// **'地点待公布'**
  String get jobFairUnknownPlace;

  /// No description provided for @jobFairLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'招聘活动加载失败，请重试。'**
  String get jobFairLoadFailed;

  /// No description provided for @jobFairRefreshFailed.
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，仍显示上次加载的活动。'**
  String get jobFairRefreshFailed;

  /// No description provided for @jobFairInvalidDetails.
  ///
  /// In zh, this message translates to:
  /// **'该活动的官方详情地址无效。'**
  String get jobFairInvalidDetails;

  /// No description provided for @jobFairShowingPreviousMonth.
  ///
  /// In zh, this message translates to:
  /// **'月份加载失败，仍显示上次成功加载的月份。'**
  String get jobFairShowingPreviousMonth;

  /// No description provided for @jobFairPartialData.
  ///
  /// In zh, this message translates to:
  /// **'部分活动格式异常，已略过，请以官方公告为准。'**
  String get jobFairPartialData;

  /// No description provided for @lecturesDescription.
  ///
  /// In zh, this message translates to:
  /// **'报名嘉锡讲坛，查看出勤情况和学分'**
  String get lecturesDescription;

  /// No description provided for @lectureListTab.
  ///
  /// In zh, this message translates to:
  /// **'讲座列表'**
  String get lectureListTab;

  /// No description provided for @lectureCreditsTab.
  ///
  /// In zh, this message translates to:
  /// **'讲座学分'**
  String get lectureCreditsTab;

  /// No description provided for @lectureEarnedCredits.
  ///
  /// In zh, this message translates to:
  /// **'已获学分'**
  String get lectureEarnedCredits;

  /// No description provided for @lectureCreditRules.
  ///
  /// In zh, this message translates to:
  /// **'学分认定方式'**
  String get lectureCreditRules;

  /// No description provided for @lectureNoCreditRecords.
  ///
  /// In zh, this message translates to:
  /// **'暂无讲座学分记录'**
  String get lectureNoCreditRecords;

  /// No description provided for @lectureCreditsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'未能读取学分记录，可在教务原网页查看'**
  String get lectureCreditsUnavailable;

  /// No description provided for @lecturesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无已报名讲座'**
  String get lecturesEmpty;

  /// No description provided for @lecturesOpenOfficial.
  ///
  /// In zh, this message translates to:
  /// **'打开教务原网页'**
  String get lecturesOpenOfficial;

  /// No description provided for @lecturesAvailable.
  ///
  /// In zh, this message translates to:
  /// **'讲座报名'**
  String get lecturesAvailable;

  /// No description provided for @lecturesAvailableEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无开放报名的讲座'**
  String get lecturesAvailableEmpty;

  /// No description provided for @lecturesRegistered.
  ///
  /// In zh, this message translates to:
  /// **'已报名讲座'**
  String get lecturesRegistered;

  /// No description provided for @lectureRegister.
  ///
  /// In zh, this message translates to:
  /// **'报名'**
  String get lectureRegister;

  /// No description provided for @lectureRegisterConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认报名这场讲座？'**
  String get lectureRegisterConfirm;

  /// No description provided for @lectureRegisterSuccess.
  ///
  /// In zh, this message translates to:
  /// **'报名成功'**
  String get lectureRegisterSuccess;

  /// No description provided for @lectureCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消报名'**
  String get lectureCancel;

  /// No description provided for @lectureCancelConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认取消报名这场讲座？'**
  String get lectureCancelConfirm;

  /// No description provided for @lectureCancelSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已取消报名'**
  String get lectureCancelSuccess;

  /// No description provided for @lectureRegistrationUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前不可报名'**
  String get lectureRegistrationUnavailable;

  /// No description provided for @lectureRegistrationTime.
  ///
  /// In zh, this message translates to:
  /// **'报名时间'**
  String get lectureRegistrationTime;

  /// No description provided for @lectureRemainingSeats.
  ///
  /// In zh, this message translates to:
  /// **'剩余名额'**
  String get lectureRemainingSeats;

  /// No description provided for @lectureCategory.
  ///
  /// In zh, this message translates to:
  /// **'类别'**
  String get lectureCategory;

  /// No description provided for @lectureIssueNumber.
  ///
  /// In zh, this message translates to:
  /// **'期数'**
  String get lectureIssueNumber;

  /// No description provided for @lectureSpeaker.
  ///
  /// In zh, this message translates to:
  /// **'主讲人'**
  String get lectureSpeaker;

  /// No description provided for @lectureDateTime.
  ///
  /// In zh, this message translates to:
  /// **'时间（北京）'**
  String get lectureDateTime;

  /// No description provided for @lectureLocation.
  ///
  /// In zh, this message translates to:
  /// **'地点'**
  String get lectureLocation;

  /// No description provided for @lectureAttendance.
  ///
  /// In zh, this message translates to:
  /// **'出勤情况'**
  String get lectureAttendance;

  /// No description provided for @lectureUnknown.
  ///
  /// In zh, this message translates to:
  /// **'待公布'**
  String get lectureUnknown;

  /// No description provided for @lectureUntitled.
  ///
  /// In zh, this message translates to:
  /// **'未命名讲座'**
  String get lectureUntitled;

  /// No description provided for @papersDownloadDescription.
  ///
  /// In zh, this message translates to:
  /// **'下载到应用目录后，可打开或分享文件。'**
  String get papersDownloadDescription;

  /// No description provided for @papersDownloadLocal.
  ///
  /// In zh, this message translates to:
  /// **'下载到本地'**
  String get papersDownloadLocal;

  /// No description provided for @papersDownloadPreparing.
  ///
  /// In zh, this message translates to:
  /// **'正在获取下载地址'**
  String get papersDownloadPreparing;

  /// No description provided for @papersDownloading.
  ///
  /// In zh, this message translates to:
  /// **'正在下载'**
  String get papersDownloading;

  /// No description provided for @papersDownloadComplete.
  ///
  /// In zh, this message translates to:
  /// **'下载完成'**
  String get papersDownloadComplete;

  /// No description provided for @papersDownloadCancelled.
  ///
  /// In zh, this message translates to:
  /// **'下载已取消'**
  String get papersDownloadCancelled;

  /// No description provided for @papersDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'下载失败，请重试或在浏览器中打开'**
  String get papersDownloadFailed;

  /// No description provided for @papersDownloadInvalidFile.
  ///
  /// In zh, this message translates to:
  /// **'试卷路径或文件名无效'**
  String get papersDownloadInvalidFile;

  /// No description provided for @papersDownloadIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'文件不完整，请重新下载'**
  String get papersDownloadIncomplete;

  /// No description provided for @papersDownloadCleanupFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法清理未完成的文件，请检查应用存储后重试'**
  String get papersDownloadCleanupFailed;

  /// No description provided for @papersOpenFile.
  ///
  /// In zh, this message translates to:
  /// **'打开文件'**
  String get papersOpenFile;

  /// No description provided for @papersShareFile.
  ///
  /// In zh, this message translates to:
  /// **'分享文件'**
  String get papersShareFile;

  /// No description provided for @papersOpenFolder.
  ///
  /// In zh, this message translates to:
  /// **'打开所在文件夹'**
  String get papersOpenFolder;

  /// No description provided for @papersCopyLocalPath.
  ///
  /// In zh, this message translates to:
  /// **'复制本地路径'**
  String get papersCopyLocalPath;

  /// No description provided for @papersLocalOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开文件，可分享文件或在浏览器中打开'**
  String get papersLocalOpenFailed;

  /// No description provided for @papersShareFailed.
  ///
  /// In zh, this message translates to:
  /// **'此设备无法分享该文件，可复制本地路径或在浏览器中打开'**
  String get papersShareFailed;

  /// No description provided for @papersByteUnit.
  ///
  /// In zh, this message translates to:
  /// **'B'**
  String get papersByteUnit;

  /// No description provided for @papersKibibyteUnit.
  ///
  /// In zh, this message translates to:
  /// **'KiB'**
  String get papersKibibyteUnit;

  /// No description provided for @papersMebibyteUnit.
  ///
  /// In zh, this message translates to:
  /// **'MiB'**
  String get papersMebibyteUnit;

  /// No description provided for @papersGibibyteUnit.
  ///
  /// In zh, this message translates to:
  /// **'GiB'**
  String get papersGibibyteUnit;

  /// No description provided for @papersDownloadBytes.
  ///
  /// In zh, this message translates to:
  /// **'已下载 {received}'**
  String papersDownloadBytes(String received);

  /// No description provided for @papersDownloadProgress.
  ///
  /// In zh, this message translates to:
  /// **'{received} / {total} · {percent}'**
  String papersDownloadProgress(String received, String total, String percent);

  /// No description provided for @nextCourseWidgetSettings.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件'**
  String get nextCourseWidgetSettings;

  /// No description provided for @nextCourseWidgetDescription.
  ///
  /// In zh, this message translates to:
  /// **'在桌面查看下一节课或本周课表'**
  String get nextCourseWidgetDescription;

  /// No description provided for @nextCourseWidgetAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加到桌面'**
  String get nextCourseWidgetAdd;

  /// No description provided for @nextCourseWidgetAddDescription.
  ///
  /// In zh, this message translates to:
  /// **'将所选课程小组件添加到桌面'**
  String get nextCourseWidgetAddDescription;

  /// No description provided for @nextCourseWidgetPinGuidance.
  ///
  /// In zh, this message translates to:
  /// **'请在桌面的系统提示中确认添加；若未出现提示，可长按桌面，从小组件列表添加。'**
  String get nextCourseWidgetPinGuidance;

  /// No description provided for @nextCourseWidgetPinPermissionHint.
  ///
  /// In zh, this message translates to:
  /// **'MIUI / HyperOS 若限制添加，可在应用信息中检查“桌面快捷方式”授权（若有）。'**
  String get nextCourseWidgetPinPermissionHint;

  /// No description provided for @nextCourseWidgetPinSettings.
  ///
  /// In zh, this message translates to:
  /// **'打开应用信息'**
  String get nextCourseWidgetPinSettings;

  /// No description provided for @nextCourseWidgetPinRequested.
  ///
  /// In zh, this message translates to:
  /// **'已提交桌面添加请求，请在系统确认中选择添加。若没有提示，请长按桌面，从小组件列表添加。'**
  String get nextCourseWidgetPinRequested;

  /// No description provided for @nextCourseWidgetPinFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法请求添加小组件，请重试或从桌面的小组件列表添加。'**
  String get nextCourseWidgetPinFailed;

  /// No description provided for @nextCourseWidgetPinUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前桌面不支持直接添加，请长按桌面，从小组件列表添加。'**
  String get nextCourseWidgetPinUnavailable;

  /// No description provided for @nextCourseWidgetRefresh.
  ///
  /// In zh, this message translates to:
  /// **'立即联网更新'**
  String get nextCourseWidgetRefresh;

  /// No description provided for @nextCourseWidgetRefreshDescription.
  ///
  /// In zh, this message translates to:
  /// **'登录教务处并刷新本地校历、课表和所有小组件。'**
  String get nextCourseWidgetRefreshDescription;

  /// No description provided for @nextCourseWidgetUpdated.
  ///
  /// In zh, this message translates to:
  /// **'小组件已更新'**
  String get nextCourseWidgetUpdated;

  /// No description provided for @nextCourseWidgetFailed.
  ///
  /// In zh, this message translates to:
  /// **'小组件更新失败，请重试。'**
  String get nextCourseWidgetFailed;

  /// No description provided for @nextCourseWidgetPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'桌面会显示课程名称、时间和地点，退出教务账号后清空。'**
  String get nextCourseWidgetPrivacy;

  /// No description provided for @nextCourseWidgetMissing.
  ///
  /// In zh, this message translates to:
  /// **'请先刷新校历和当前学期课表。'**
  String get nextCourseWidgetMissing;

  /// No description provided for @nextCourseWidgetUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'桌面小组件暂仅支持 Android。'**
  String get nextCourseWidgetUnsupported;

  /// No description provided for @widgetVariantCompact.
  ///
  /// In zh, this message translates to:
  /// **'2×1'**
  String get widgetVariantCompact;

  /// No description provided for @widgetVariantSquare.
  ///
  /// In zh, this message translates to:
  /// **'2×2'**
  String get widgetVariantSquare;

  /// No description provided for @widgetVariantTimetable.
  ///
  /// In zh, this message translates to:
  /// **'周课表 4×4'**
  String get widgetVariantTimetable;

  /// No description provided for @widgetPreview.
  ///
  /// In zh, this message translates to:
  /// **'小组件预览'**
  String get widgetPreview;

  /// No description provided for @widgetNextClass.
  ///
  /// In zh, this message translates to:
  /// **'下一节课'**
  String get widgetNextClass;

  /// No description provided for @widgetInProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在上课'**
  String get widgetInProgress;

  /// No description provided for @widgetWeeklyTimetable.
  ///
  /// In zh, this message translates to:
  /// **'本周课表'**
  String get widgetWeeklyTimetable;

  /// No description provided for @widgetAddVariant.
  ///
  /// In zh, this message translates to:
  /// **'添加 {variant} 小组件'**
  String widgetAddVariant(String variant);

  /// No description provided for @widgetSyncEnabled.
  ///
  /// In zh, this message translates to:
  /// **'夜间自动更新'**
  String get widgetSyncEnabled;

  /// No description provided for @widgetSyncDescription.
  ///
  /// In zh, this message translates to:
  /// **'每天登录教务处，更新本地课表和桌面小组件。'**
  String get widgetSyncDescription;

  /// No description provided for @widgetSyncTime.
  ///
  /// In zh, this message translates to:
  /// **'自动更新时间'**
  String get widgetSyncTime;

  /// No description provided for @widgetSyncLastSuccess.
  ///
  /// In zh, this message translates to:
  /// **'上次成功更新'**
  String get widgetSyncLastSuccess;

  /// No description provided for @widgetSyncNever.
  ///
  /// In zh, this message translates to:
  /// **'尚未成功联网更新'**
  String get widgetSyncNever;

  /// No description provided for @widgetSyncNext.
  ///
  /// In zh, this message translates to:
  /// **'下次自动更新'**
  String get widgetSyncNext;

  /// No description provided for @widgetSyncFailed.
  ///
  /// In zh, this message translates to:
  /// **'联网更新失败，继续使用已有缓存，请重试。'**
  String get widgetSyncFailed;

  /// No description provided for @calendarSync.
  ///
  /// In zh, this message translates to:
  /// **'日历同步'**
  String get calendarSync;

  /// No description provided for @calendarSyncDescription.
  ///
  /// In zh, this message translates to:
  /// **'将课表写入系统日历'**
  String get calendarSyncDescription;

  /// No description provided for @calendarSyncScope.
  ///
  /// In zh, this message translates to:
  /// **'同步当前和临近学期的课程、自定义课程、调课及可选考试。隐藏的课次不会写入日历。'**
  String get calendarSyncScope;

  /// No description provided for @calendarSyncEnabled.
  ///
  /// In zh, this message translates to:
  /// **'同步到系统日历'**
  String get calendarSyncEnabled;

  /// No description provided for @calendarSyncPausedHint.
  ///
  /// In zh, this message translates to:
  /// **'关闭后，已同步的日程会保留。'**
  String get calendarSyncPausedHint;

  /// No description provided for @calendarSyncPermission.
  ///
  /// In zh, this message translates to:
  /// **'日历权限'**
  String get calendarSyncPermission;

  /// No description provided for @calendarSyncPermissionRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先授予日历读写权限。'**
  String get calendarSyncPermissionRequired;

  /// No description provided for @calendarSyncTime.
  ///
  /// In zh, this message translates to:
  /// **'每日同步时间'**
  String get calendarSyncTime;

  /// No description provided for @calendarSyncNow.
  ///
  /// In zh, this message translates to:
  /// **'立即同步'**
  String get calendarSyncNow;

  /// No description provided for @calendarSyncBusy.
  ///
  /// In zh, this message translates to:
  /// **'正在同步…'**
  String get calendarSyncBusy;

  /// No description provided for @calendarSyncLastSuccess.
  ///
  /// In zh, this message translates to:
  /// **'上次同步成功'**
  String get calendarSyncLastSuccess;

  /// No description provided for @calendarSyncFailed.
  ///
  /// In zh, this message translates to:
  /// **'同步未完成，请检查网络和日历权限后重试。'**
  String get calendarSyncFailed;

  /// No description provided for @calendarSyncResult.
  ///
  /// In zh, this message translates to:
  /// **'新增 {inserted} · 更新 {updated} · 删除 {deleted}'**
  String calendarSyncResult(int inserted, int updated, int deleted);

  /// No description provided for @calendarSyncReadPermission.
  ///
  /// In zh, this message translates to:
  /// **'读取日历'**
  String get calendarSyncReadPermission;

  /// No description provided for @calendarSyncWritePermission.
  ///
  /// In zh, this message translates to:
  /// **'写入日历'**
  String get calendarSyncWritePermission;

  /// No description provided for @calendarSyncReadPurpose.
  ///
  /// In zh, this message translates to:
  /// **'比对已同步的课程日程'**
  String get calendarSyncReadPurpose;

  /// No description provided for @calendarSyncWritePurpose.
  ///
  /// In zh, this message translates to:
  /// **'新增、更新和删除专属日历中的课程与考试'**
  String get calendarSyncWritePurpose;

  /// No description provided for @calendarSyncClear.
  ///
  /// In zh, this message translates to:
  /// **'删除本应用全部日程'**
  String get calendarSyncClear;

  /// No description provided for @calendarSyncClearHint.
  ///
  /// In zh, this message translates to:
  /// **'删除本机所有账号由福大助手创建的课程和考试，并关闭日历同步。手动添加的独立日程和其他日历不受影响。'**
  String get calendarSyncClearHint;

  /// No description provided for @calendarSyncCleared.
  ///
  /// In zh, this message translates to:
  /// **'已删除本应用日程并关闭日历同步。'**
  String get calendarSyncCleared;

  /// No description provided for @calendarSyncClearFailed.
  ///
  /// In zh, this message translates to:
  /// **'日程清理未完成，请检查日历权限后重试。'**
  String get calendarSyncClearFailed;

  /// No description provided for @calendarSyncStartHint.
  ///
  /// In zh, this message translates to:
  /// **'开启后，将课表写入系统日历。'**
  String get calendarSyncStartHint;

  /// No description provided for @calendarSyncNever.
  ///
  /// In zh, this message translates to:
  /// **'尚未同步'**
  String get calendarSyncNever;

  /// No description provided for @calendarSyncOff.
  ///
  /// In zh, this message translates to:
  /// **'同步已关闭'**
  String get calendarSyncOff;

  /// No description provided for @calendarSyncPending.
  ///
  /// In zh, this message translates to:
  /// **'设置待同步'**
  String get calendarSyncPending;

  /// No description provided for @calendarSyncSaved.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存，下次同步时应用。'**
  String get calendarSyncSaved;

  /// No description provided for @calendarSyncSaving.
  ///
  /// In zh, this message translates to:
  /// **'正在保存设置…'**
  String get calendarSyncSaving;

  /// No description provided for @calendarSyncSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'设置未能保存，请重试。'**
  String get calendarSyncSaveFailed;

  /// No description provided for @calendarSyncLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取同步状态，请重试。'**
  String get calendarSyncLoadFailed;

  /// No description provided for @calendarSyncScheduleFailed.
  ///
  /// In zh, this message translates to:
  /// **'自动同步尚未安排，请重试。'**
  String get calendarSyncScheduleFailed;

  /// No description provided for @calendarSyncOccurrences.
  ///
  /// In zh, this message translates to:
  /// **'覆盖 {count} 次课程与考试'**
  String calendarSyncOccurrences(int count);

  /// No description provided for @calendarSyncNoChanges.
  ///
  /// In zh, this message translates to:
  /// **'本次没有变更'**
  String get calendarSyncNoChanges;

  /// No description provided for @calendarSyncSharedTime.
  ///
  /// In zh, this message translates to:
  /// **'与桌面小组件共用时间'**
  String get calendarSyncSharedTime;

  /// No description provided for @calendarSyncPermissions.
  ///
  /// In zh, this message translates to:
  /// **'系统权限'**
  String get calendarSyncPermissions;

  /// No description provided for @calendarSyncPermissionsReady.
  ///
  /// In zh, this message translates to:
  /// **'日历访问与定时同步均已允许'**
  String get calendarSyncPermissionsReady;

  /// No description provided for @calendarSyncCalendarNeeded.
  ///
  /// In zh, this message translates to:
  /// **'需要日历访问权限'**
  String get calendarSyncCalendarNeeded;

  /// No description provided for @calendarSyncAlarmNeeded.
  ///
  /// In zh, this message translates to:
  /// **'需要定时同步权限'**
  String get calendarSyncAlarmNeeded;

  /// No description provided for @calendarSyncAlarmHint.
  ///
  /// In zh, this message translates to:
  /// **'允许精确闹钟后，才能按时自动同步。'**
  String get calendarSyncAlarmHint;

  /// No description provided for @calendarSyncGrantCalendar.
  ///
  /// In zh, this message translates to:
  /// **'允许日历访问'**
  String get calendarSyncGrantCalendar;

  /// No description provided for @calendarSyncGrantAlarm.
  ///
  /// In zh, this message translates to:
  /// **'允许定时同步'**
  String get calendarSyncGrantAlarm;

  /// No description provided for @calendarSyncAllowed.
  ///
  /// In zh, this message translates to:
  /// **'已允许'**
  String get calendarSyncAllowed;

  /// No description provided for @calendarSyncNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'未允许'**
  String get calendarSyncNotAllowed;

  /// No description provided for @calendarSyncCalendarPurpose.
  ///
  /// In zh, this message translates to:
  /// **'用于读写本应用创建的日程'**
  String get calendarSyncCalendarPurpose;

  /// No description provided for @calendarSyncAlarmPurpose.
  ///
  /// In zh, this message translates to:
  /// **'用于在设定时间自动同步'**
  String get calendarSyncAlarmPurpose;

  /// No description provided for @calendarSyncHelp.
  ///
  /// In zh, this message translates to:
  /// **'同步说明'**
  String get calendarSyncHelp;

  /// No description provided for @calendarSyncRecurrenceHint.
  ///
  /// In zh, this message translates to:
  /// **'常规课程使用系统重复日程。调课、停课和隐藏只调整对应课次，重复同步不会重复添加。'**
  String get calendarSyncRecurrenceHint;

  /// No description provided for @calendarSyncPauseHelp.
  ///
  /// In zh, this message translates to:
  /// **'关闭同步或退出账号会停止更新，已经写入的日程保留。可以在本页底部删除本应用创建的全部日程。'**
  String get calendarSyncPauseHelp;

  /// No description provided for @calendarSyncClearSummary.
  ///
  /// In zh, this message translates to:
  /// **'删除所有账号的已同步日程，并关闭同步'**
  String get calendarSyncClearSummary;

  /// No description provided for @calendarSyncClearConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除日程'**
  String get calendarSyncClearConfirm;

  /// No description provided for @calendarSyncClearing.
  ///
  /// In zh, this message translates to:
  /// **'正在删除日程…'**
  String get calendarSyncClearing;

  /// No description provided for @calendarExport.
  ///
  /// In zh, this message translates to:
  /// **'导出到日历'**
  String get calendarExport;

  /// No description provided for @calendarExportDescription.
  ///
  /// In zh, this message translates to:
  /// **'将缓存课程与考试导出为日历文件'**
  String get calendarExportDescription;

  /// No description provided for @calendarExportSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'使用北京时间，包含自定义课程、调课和隐藏记录的处理结果；课表变化后需重新导出。'**
  String get calendarExportSnapshot;

  /// No description provided for @calendarExportMissingData.
  ///
  /// In zh, this message translates to:
  /// **'请先在首页刷新校历和课表。'**
  String get calendarExportMissingData;

  /// No description provided for @calendarExportIncludeExams.
  ///
  /// In zh, this message translates to:
  /// **'包含考试'**
  String get calendarExportIncludeExams;

  /// No description provided for @calendarExportReminder.
  ///
  /// In zh, this message translates to:
  /// **'日程提醒'**
  String get calendarExportReminder;

  /// No description provided for @calendarExportNoReminder.
  ///
  /// In zh, this message translates to:
  /// **'不提醒'**
  String get calendarExportNoReminder;

  /// No description provided for @calendarExportReminderMinutes.
  ///
  /// In zh, this message translates to:
  /// **'提前 {minutes} 分钟'**
  String calendarExportReminderMinutes(int minutes);

  /// No description provided for @calendarExportEventCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条日程'**
  String calendarExportEventCount(int count);

  /// No description provided for @calendarExportSkippedExams.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条考试安排无法解析，已跳过。'**
  String calendarExportSkippedExams(int count);

  /// No description provided for @calendarExportSave.
  ///
  /// In zh, this message translates to:
  /// **'导出日历文件'**
  String get calendarExportSave;

  /// No description provided for @calendarExportBusy.
  ///
  /// In zh, this message translates to:
  /// **'正在导出…'**
  String get calendarExportBusy;

  /// No description provided for @calendarExportSaved.
  ///
  /// In zh, this message translates to:
  /// **'日历文件已导出'**
  String get calendarExportSaved;

  /// No description provided for @academicChanges.
  ///
  /// In zh, this message translates to:
  /// **'学业动态'**
  String get academicChanges;

  /// No description provided for @academicChangesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看课表、成绩和考试变化'**
  String get academicChangesSubtitle;

  /// No description provided for @academicChangesDescription.
  ///
  /// In zh, this message translates to:
  /// **'显示首次查询后的最近 100 条变化，点击记录标为已读'**
  String get academicChangesDescription;

  /// No description provided for @academicChangesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无变化记录'**
  String get academicChangesEmpty;

  /// No description provided for @academicChangeCourseAdded.
  ///
  /// In zh, this message translates to:
  /// **'新增课程'**
  String get academicChangeCourseAdded;

  /// No description provided for @academicChangeCourseChanged.
  ///
  /// In zh, this message translates to:
  /// **'课程安排变更'**
  String get academicChangeCourseChanged;

  /// No description provided for @academicChangeCourseRemoved.
  ///
  /// In zh, this message translates to:
  /// **'课程已移除'**
  String get academicChangeCourseRemoved;

  /// No description provided for @academicCourseWeeks.
  ///
  /// In zh, this message translates to:
  /// **'第 {start}–{end} 周'**
  String academicCourseWeeks(int start, int end);

  /// No description provided for @academicCourseCancelled.
  ///
  /// In zh, this message translates to:
  /// **'停课'**
  String get academicCourseCancelled;

  /// No description provided for @academicChangesMarkRead.
  ///
  /// In zh, this message translates to:
  /// **'全部标为已读'**
  String get academicChangesMarkRead;

  /// No description provided for @academicChangeGradeAdded.
  ///
  /// In zh, this message translates to:
  /// **'新成绩'**
  String get academicChangeGradeAdded;

  /// No description provided for @academicChangeGradeChanged.
  ///
  /// In zh, this message translates to:
  /// **'成绩变更'**
  String get academicChangeGradeChanged;

  /// No description provided for @academicChangeExamAdded.
  ///
  /// In zh, this message translates to:
  /// **'新增考试安排'**
  String get academicChangeExamAdded;

  /// No description provided for @academicChangeExamChanged.
  ///
  /// In zh, this message translates to:
  /// **'考试安排变更'**
  String get academicChangeExamChanged;

  /// No description provided for @academicChangeExamRemoved.
  ///
  /// In zh, this message translates to:
  /// **'考试安排已撤回'**
  String get academicChangeExamRemoved;

  /// No description provided for @academicChangeCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条未读学业变化'**
  String academicChangeCount(int count);

  /// No description provided for @academicChangeFromTo.
  ///
  /// In zh, this message translates to:
  /// **'{before} → {after}'**
  String academicChangeFromTo(String before, String after);

  /// No description provided for @themeMyThemes.
  ///
  /// In zh, this message translates to:
  /// **'我的主题'**
  String get themeMyThemes;

  /// No description provided for @themeCreate.
  ///
  /// In zh, this message translates to:
  /// **'创建主题'**
  String get themeCreate;

  /// No description provided for @themeImport.
  ///
  /// In zh, this message translates to:
  /// **'导入主题'**
  String get themeImport;

  /// No description provided for @themeExport.
  ///
  /// In zh, this message translates to:
  /// **'导出主题'**
  String get themeExport;

  /// No description provided for @themeShare.
  ///
  /// In zh, this message translates to:
  /// **'分享主题'**
  String get themeShare;

  /// No description provided for @themeDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'复制主题'**
  String get themeDuplicate;

  /// No description provided for @themeCopy.
  ///
  /// In zh, this message translates to:
  /// **'副本'**
  String get themeCopy;

  /// No description provided for @themeDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除主题'**
  String get themeDelete;

  /// No description provided for @themeDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'删除后将移除此主题；当前正在使用时恢复默认色卡。'**
  String get themeDeleteMessage;

  /// No description provided for @themeUntitled.
  ///
  /// In zh, this message translates to:
  /// **'新主题'**
  String get themeUntitled;

  /// No description provided for @themeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'创建自己的配色，或导入他人分享的主题。'**
  String get themeEmpty;

  /// No description provided for @themeImportHelp.
  ///
  /// In zh, this message translates to:
  /// **'导入包含背景图片的主题包或主题 JSON 文件'**
  String get themeImportHelp;

  /// No description provided for @themeImported.
  ///
  /// In zh, this message translates to:
  /// **'主题已导入，点击即可应用。'**
  String get themeImported;

  /// No description provided for @themeExported.
  ///
  /// In zh, this message translates to:
  /// **'主题包已导出'**
  String get themeExported;

  /// No description provided for @themePackageHelp.
  ///
  /// In zh, this message translates to:
  /// **'主题包包含亮暗配色、样式和背景图片'**
  String get themePackageHelp;

  /// No description provided for @themeEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑主题'**
  String get themeEdit;

  /// No description provided for @themeBasicInfo.
  ///
  /// In zh, this message translates to:
  /// **'基础信息'**
  String get themeBasicInfo;

  /// No description provided for @themeName.
  ///
  /// In zh, this message translates to:
  /// **'主题名称'**
  String get themeName;

  /// No description provided for @themeBasePalette.
  ///
  /// In zh, this message translates to:
  /// **'基础色卡'**
  String get themeBasePalette;

  /// No description provided for @themeCustomPalette.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get themeCustomPalette;

  /// No description provided for @themeColorSource.
  ///
  /// In zh, this message translates to:
  /// **'主题色'**
  String get themeColorSource;

  /// No description provided for @themeSourceSystem.
  ///
  /// In zh, this message translates to:
  /// **'手机壁纸取色'**
  String get themeSourceSystem;

  /// No description provided for @themeSourceSystemHelp.
  ///
  /// In zh, this message translates to:
  /// **'使用系统提供的动态配色'**
  String get themeSourceSystemHelp;

  /// No description provided for @themeSourceSystemUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前系统不支持动态配色'**
  String get themeSourceSystemUnavailable;

  /// No description provided for @themeSourceImage.
  ///
  /// In zh, this message translates to:
  /// **'App 壁纸取色'**
  String get themeSourceImage;

  /// No description provided for @themeSourceSeed.
  ///
  /// In zh, this message translates to:
  /// **'自选主题色'**
  String get themeSourceSeed;

  /// No description provided for @themeCustomSeed.
  ///
  /// In zh, this message translates to:
  /// **'自定义颜色'**
  String get themeCustomSeed;

  /// No description provided for @themeReplacePalette.
  ///
  /// In zh, this message translates to:
  /// **'重新生成配色？'**
  String get themeReplacePalette;

  /// No description provided for @themeReplacePaletteMessage.
  ///
  /// In zh, this message translates to:
  /// **'将替换{appearance}的主题配色，保留背景与课表样式'**
  String themeReplacePaletteMessage(String appearance);

  /// No description provided for @themeBackground.
  ///
  /// In zh, this message translates to:
  /// **'背景图片'**
  String get themeBackground;

  /// No description provided for @themeChooseImage.
  ///
  /// In zh, this message translates to:
  /// **'选择图片'**
  String get themeChooseImage;

  /// No description provided for @themeRemoveImage.
  ///
  /// In zh, this message translates to:
  /// **'移除图片'**
  String get themeRemoveImage;

  /// No description provided for @themeBackgroundDim.
  ///
  /// In zh, this message translates to:
  /// **'背景压暗'**
  String get themeBackgroundDim;

  /// No description provided for @themeBackgroundBlur.
  ///
  /// In zh, this message translates to:
  /// **'背景模糊'**
  String get themeBackgroundBlur;

  /// No description provided for @themeSurfaceOpacity.
  ///
  /// In zh, this message translates to:
  /// **'面板不透明度'**
  String get themeSurfaceOpacity;

  /// No description provided for @themeCourseStyle.
  ///
  /// In zh, this message translates to:
  /// **'课表与卡片'**
  String get themeCourseStyle;

  /// No description provided for @themeCoursePalette.
  ///
  /// In zh, this message translates to:
  /// **'课程卡片色卡'**
  String get themeCoursePalette;

  /// No description provided for @themeCoursePaletteCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get themeCoursePaletteCustom;

  /// No description provided for @themeCoursePaletteEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑色卡'**
  String get themeCoursePaletteEdit;

  /// No description provided for @themeCoursePaletteAdd.
  ///
  /// In zh, this message translates to:
  /// **'新增颜色'**
  String get themeCoursePaletteAdd;

  /// No description provided for @themeCoursePaletteFromWallpaper.
  ///
  /// In zh, this message translates to:
  /// **'从壁纸生成'**
  String get themeCoursePaletteFromWallpaper;

  /// No description provided for @themeCoursePaletteRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除颜色 {index}'**
  String themeCoursePaletteRemove(int index);

  /// No description provided for @themeCoursePaletteCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 色'**
  String themeCoursePaletteCount(int count);

  /// No description provided for @themeCoursePaletteColor.
  ///
  /// In zh, this message translates to:
  /// **'颜色 {index}'**
  String themeCoursePaletteColor(int index);

  /// No description provided for @themeCourseOpacity.
  ///
  /// In zh, this message translates to:
  /// **'课程卡片不透明度'**
  String get themeCourseOpacity;

  /// No description provided for @themeCardRadius.
  ///
  /// In zh, this message translates to:
  /// **'界面卡片圆角'**
  String get themeCardRadius;

  /// No description provided for @themeCourseRadius.
  ///
  /// In zh, this message translates to:
  /// **'课程卡片圆角'**
  String get themeCourseRadius;

  /// No description provided for @themeDividerWidth.
  ///
  /// In zh, this message translates to:
  /// **'分割线宽度'**
  String get themeDividerWidth;

  /// No description provided for @themeScheduleColors.
  ///
  /// In zh, this message translates to:
  /// **'课表颜色'**
  String get themeScheduleColors;

  /// No description provided for @themeResetColor.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认'**
  String get themeResetColor;

  /// No description provided for @themeColorHex.
  ///
  /// In zh, this message translates to:
  /// **'颜色值'**
  String get themeColorHex;

  /// No description provided for @themeColorHexHelp.
  ///
  /// In zh, this message translates to:
  /// **'支持 #RRGGBB 或 #AARRGGBB'**
  String get themeColorHexHelp;

  /// No description provided for @themePreview.
  ///
  /// In zh, this message translates to:
  /// **'预览'**
  String get themePreview;

  /// No description provided for @themeSaveApply.
  ///
  /// In zh, this message translates to:
  /// **'保存并应用'**
  String get themeSaveApply;

  /// No description provided for @themeUnsavedTitle.
  ///
  /// In zh, this message translates to:
  /// **'放弃修改？'**
  String get themeUnsavedTitle;

  /// No description provided for @themeUnsavedMessage.
  ///
  /// In zh, this message translates to:
  /// **'未保存的主题修改将丢失。'**
  String get themeUnsavedMessage;

  /// No description provided for @themeDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃修改'**
  String get themeDiscard;

  /// No description provided for @themeKeepEditing.
  ///
  /// In zh, this message translates to:
  /// **'继续编辑'**
  String get themeKeepEditing;

  /// No description provided for @themeSaved.
  ///
  /// In zh, this message translates to:
  /// **'主题已保存并应用'**
  String get themeSaved;

  /// No description provided for @themeNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入 1 至 80 个字符的主题名称'**
  String get themeNameRequired;

  /// No description provided for @themeColorInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的十六进制颜色'**
  String get themeColorInvalid;

  /// No description provided for @themeImageHelp.
  ///
  /// In zh, this message translates to:
  /// **'分别设置浅色和深色背景图片'**
  String get themeImageHelp;

  /// No description provided for @academicChangeDetectedAt.
  ///
  /// In zh, this message translates to:
  /// **'发现时间（北京时间）：{time}'**
  String academicChangeDetectedAt(String time);

  /// No description provided for @classroomUsage.
  ///
  /// In zh, this message translates to:
  /// **'教室全天占用'**
  String get classroomUsage;

  /// No description provided for @classroomUsageSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看教室全天空闲与占用节次'**
  String get classroomUsageSubtitle;

  /// No description provided for @usageFilters.
  ///
  /// In zh, this message translates to:
  /// **'查询条件'**
  String get usageFilters;

  /// No description provided for @usageCampus.
  ///
  /// In zh, this message translates to:
  /// **'校区'**
  String get usageCampus;

  /// No description provided for @usageBuilding.
  ///
  /// In zh, this message translates to:
  /// **'教学楼'**
  String get usageBuilding;

  /// No description provided for @usageLegend.
  ///
  /// In zh, this message translates to:
  /// **'数字为节次，带圆点表示占用；展开查看详情'**
  String get usageLegend;

  /// No description provided for @usagePeriod.
  ///
  /// In zh, this message translates to:
  /// **'节次'**
  String get usagePeriod;

  /// No description provided for @usageOccupied.
  ///
  /// In zh, this message translates to:
  /// **'占用'**
  String get usageOccupied;

  /// No description provided for @usageFree.
  ///
  /// In zh, this message translates to:
  /// **'空闲'**
  String get usageFree;

  /// No description provided for @usageAllFree.
  ///
  /// In zh, this message translates to:
  /// **'当天暂无占用安排'**
  String get usageAllFree;

  /// No description provided for @downloadLibrary.
  ///
  /// In zh, this message translates to:
  /// **'已下载试卷'**
  String get downloadLibrary;

  /// No description provided for @downloadLibrarySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'管理本地试卷、离线打开与分享'**
  String get downloadLibrarySubtitle;

  /// No description provided for @downloadSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索已下载试卷'**
  String get downloadSearch;

  /// No description provided for @downloadEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无已下载试卷'**
  String get downloadEmpty;

  /// No description provided for @downloadDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除文件'**
  String get downloadDelete;

  /// No description provided for @downloadDeletePrompt.
  ///
  /// In zh, this message translates to:
  /// **'删除本机文件后，可从历年卷重新下载'**
  String get downloadDeletePrompt;

  /// No description provided for @downloadCopyPath.
  ///
  /// In zh, this message translates to:
  /// **'复制文件路径'**
  String get downloadCopyPath;

  /// No description provided for @downloadPathCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制文件路径'**
  String get downloadPathCopied;

  /// No description provided for @downloadActionFailed.
  ///
  /// In zh, this message translates to:
  /// **'文件操作失败'**
  String get downloadActionFailed;

  /// No description provided for @courseLiveUpdates.
  ///
  /// In zh, this message translates to:
  /// **'实况通知'**
  String get courseLiveUpdates;

  /// No description provided for @courseLiveUpdatesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'课程进度、下节课与时段结束提醒'**
  String get courseLiveUpdatesSubtitle;

  /// No description provided for @courseLiveUpdatesDescription.
  ///
  /// In zh, this message translates to:
  /// **'上课时显示课程进度，课间提醒同一时段的下节课'**
  String get courseLiveUpdatesDescription;

  /// No description provided for @courseLiveUpdatesEnabled.
  ///
  /// In zh, this message translates to:
  /// **'课程实况通知'**
  String get courseLiveUpdatesEnabled;

  /// No description provided for @courseLiveUpdatesRule.
  ///
  /// In zh, this message translates to:
  /// **'上午、下午或晚上的最后一门课结束后，直接发送结束通知'**
  String get courseLiveUpdatesRule;

  /// No description provided for @courseLiveUpdatesFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法更新课程实况通知'**
  String get courseLiveUpdatesFailed;

  /// No description provided for @courseLiveInProgress.
  ///
  /// In zh, this message translates to:
  /// **'上课中'**
  String get courseLiveInProgress;

  /// No description provided for @courseLiveEnded.
  ///
  /// In zh, this message translates to:
  /// **'课程结束'**
  String get courseLiveEnded;

  /// No description provided for @courseLiveNext.
  ///
  /// In zh, this message translates to:
  /// **'下节课'**
  String get courseLiveNext;

  /// No description provided for @courseLiveMorningEnded.
  ///
  /// In zh, this message translates to:
  /// **'上午课程已结束'**
  String get courseLiveMorningEnded;

  /// No description provided for @courseLiveAfternoonEnded.
  ///
  /// In zh, this message translates to:
  /// **'下午课程已结束'**
  String get courseLiveAfternoonEnded;

  /// No description provided for @courseLiveEveningEnded.
  ///
  /// In zh, this message translates to:
  /// **'晚间课程已结束'**
  String get courseLiveEveningEnded;

  /// No description provided for @courseLiveStartsInMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{minutes} 分钟后上课'**
  String courseLiveStartsInMinutes(int minutes);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
