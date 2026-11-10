import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/service/first_launch_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'finishing the guide saves choices and only then marks it complete',
    () async {
      SharedPreferences.setMockInitialValues({});
      final firstLaunch = FirstLaunchService();
      final settings = AppSettings();
      addTearDown(settings.dispose);
      await settings.load();

      expect(await firstLaunch.isComplete(), isFalse);
      settings.showExamOnSchedule.value = false;
      settings.showNonCurrentWeekCourses.value = true;
      settings.courseReminderEnabled.value = true;
      await firstLaunch.complete(settings);

      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool(SpKeys.showExamOnSchedule), isFalse);
      expect(preferences.getBool(SpKeys.showNonCurrentWeekCourses), isTrue);
      expect(preferences.getBool(SpKeys.courseReminderEnabled), isTrue);
      expect(preferences.getBool(SpKeys.welcomeCompleted), isTrue);
      expect(await firstLaunch.isComplete(), isTrue);
    },
  );
}
