import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The welcome flow is local to this installation and survives account changes.
class FirstLaunchService {
  Future<bool> isComplete() async =>
      (await SharedPreferences.getInstance()).getBool(
        SpKeys.welcomeCompleted,
      ) ??
      false;

  /// Save selected preferences before marking the flow complete.
  Future<void> complete(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    for (final (key, value) in [
      (SpKeys.showExamOnSchedule, settings.showExamOnSchedule.value),
      (
        SpKeys.showNonCurrentWeekCourses,
        settings.showNonCurrentWeekCourses.value,
      ),
      (SpKeys.courseReminderEnabled, settings.courseReminderEnabled.value),
    ]) {
      if (!await preferences.setBool(key, value)) {
        throw StateError('Could not save welcome preferences');
      }
    }
    if (!await preferences.setBool(SpKeys.welcomeCompleted, true)) {
      throw StateError('Could not finish welcome flow');
    }
  }
}
