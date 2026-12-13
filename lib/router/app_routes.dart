import 'package:material_ui/material_ui.dart';
import 'package:fzu_assistant/model/custom_course.dart';
import 'package:fzu_assistant/service/theme_customization_service.dart';

abstract final class AppRoutes {
  static const welcome = '/welcome';
  static const login = '/login';
  static const addAccount = '/account-management/add';
  static const home = '/home';
  static const gpa = '/gpa';
  static const marks = '/marks';
  static const academicChanges = '/academic-changes';
  static const credit = '/credit';
  static const unifiedExam = '/unified-exam';
  static const examRoom = '/exam-room';
  static const emptyRoom = '/empty-room';
  static const classroomUsage = '/classroom-usage';
  static const paperLibrary = '/paper-library';
  static const notice = '/notice';
  static const noticeDetail = '/notice/detail';
  static const jobFair = '/job-fair';
  static const lectures = '/lectures';
  static const papers = '/papers';
  static const evaluation = '/evaluation';
  static const textbookEvaluation = '/evaluation/textbooks';
  static const toolboxSearch = '/toolbox/search';
  static const academicShortcuts = '/academic-shortcuts';
  static const academicReadable = '/academic-readable';
  static const cultivatePlan = '/cultivate-plan';
  static const learningCenter = '/learning-center';
  static const campusCode = '/campus-code';
  static const campusServices = '/campus-services';
  static const utilityPayment = '/utility-payment';
  static const campusServicesLogin = '/campus-services/login';
  static const campusCodeLogin = '/campus-code/login';
  static const learningSeats = '/learning-center/seats';
  static const learningAvailableSeats = '/learning-center/available-seats';
  static const learningSeatTimes = '/learning-center/seat-times';
  static const learningAppointments = '/learning-center/appointments';
  static const learningScanner = '/learning-center/scanner';
  static const ssoLogin = '/sso-login';
  static const devLearningCenter = '/dev/learning-center';
  static const calendar = '/calendar';
  static const profile = '/profile';
  static const settings = '/settings';
  static const thirdPartySettings = '/settings/third-party';
  static const webDavSettings = '/settings/webdav';
  static const courseReminderSettings = '/settings/course-reminder';
  static const courseLiveUpdates = '/settings/course-live-updates';
  static const nextCourseWidgetSettings = '/settings/next-course-widget';
  static const scheduleSyncSettings = '/settings/schedule-sync';
  static const androidPermissions = '/settings/permissions';
  static const windowsBackground = '/settings/windows-background';
  static const windowsNotifications = '/settings/windows-notifications';
  static const windowsCourseLiveUpdates =
      '/settings/windows-course-live-updates';
  static const accountManagement = '/account-management';
  static const homeSettings = '/settings/home';
  static const calendarExport = '/settings/calendar-export';
  static const customCourses = '/settings/custom-courses';
  static const hiddenCourses = '/settings/hidden-courses';
  static const customCourseEdit = '/settings/custom-courses/edit';
  static const generalSettings = '/settings/general';
  static const advancedSettings = '/settings/advanced';
  static const themeSettings = '/settings/theme';
  static const themeEdit = '/settings/theme/edit';
  static const about = '/about';
  static const dev = '/dev';
  static const devSharedPrefs = '/dev/shared-prefs';
  static const devSecureStorage = '/dev/secure-storage';
  static const webview = '/webview';
  static const editor = '/editor';
}

class WelcomeArgs {
  const WelcomeArgs({required this.destination});
  final String destination;
}

class LearningAvailableSeatsArgs {
  const LearningAvailableSeatsArgs({
    required this.date,
    required this.begin,
    required this.end,
    required this.floor,
  });
  final String date, begin, end, floor;
}

class LearningSeatTimesArgs {
  const LearningSeatTimesArgs({
    required this.spaceId,
    required this.date,
    required this.floor,
    required this.seatName,
  });
  final String spaceId, date, floor, seatName;
}

class LearningScannerArgs {
  const LearningScannerArgs({required this.appointmentId, this.token});
  final String appointmentId;
  final String? token;
}

class WebViewArgs {
  final String url;
  final String? title;
  final bool injectCookies;
  final bool injectSsoCookies;

  const WebViewArgs({
    required this.url,
    this.title,
    this.injectCookies = true,
    this.injectSsoCookies = false,
  });
}

class AcademicReadableArgs {
  const AcademicReadableArgs({required this.path, required this.title});

  final String path;
  final String title;
}

class EditorArgs {
  final String title;
  final String initialValue;
  final Future<bool> Function(String value) onSave;

  const EditorArgs({
    required this.title,
    required this.initialValue,
    required this.onSave,
  });
}

extension NavigationX on BuildContext {
  Future<T?> replaceAllNamed<T>(String routeName) => Navigator.of(
    this,
    rootNavigator: true,
  ).pushNamedAndRemoveUntil<T>(routeName, (_) => false);
  Future<T?> pushNamed<T>(
    String routeName, {
    Object? arguments,
    bool rootNavigator = false,
  }) => Navigator.of(
    this,
    rootNavigator: rootNavigator,
  ).pushNamed<T>(routeName, arguments: arguments);

  Future<T?> pushReplacementNamed<T, TO>(
    String routeName, {
    Object? arguments,
  }) =>
      Navigator.of(this)
          .pushReplacementNamed<T, TO>(routeName, arguments: arguments);
}

class CustomCourseEditArgs {
  const CustomCourseEditArgs({this.course, this.term = ''});
  final CustomCourse? course;
  final String term;
}

class PapersArgs {
  const PapersArgs({this.path = '/'});
  final String path;
}

class ThemeEditArgs {
  const ThemeEditArgs({required this.profile});
  final ThemeProfile profile;
}
