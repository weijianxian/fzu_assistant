import 'dart:convert';
import 'dart:ui';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/next_course_widget.dart';
import 'package:fzu_assistant/service/android_task_scheduler.dart';
import 'package:fzu_assistant/service/course_live_updates_controller.dart';
import 'package:fzu_assistant/service/course_reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('headless course reminder', () {
    const notifications = MethodChannel(
      'dexterous.com/flutter/local_notifications',
    );
    const plansKey = 'android_course_reminder_plans';
    const generationKey = 'android_course_reminder_generation';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final alarms = <MethodCall>[];
    final shown = <Map>[];
    final activityCalls = <String>[];
    late DateTime fire;
    late String? snapshot;
    late String? owner;
    late int reads;
    Future<void> Function()? beforeSecondRead;

    String timetable({
      bool known = true,
      bool signedIn = true,
      String locale = 'zh',
      int dayOffset = 1,
      List<String> names = const ['新课', '并行课'],
    }) {
      const offset = NextCourseWidgetSnapshot.beijingOffset;
      final date = fire.toUtc().add(offset);
      final day = DateTime.utc(
        date.year,
        date.month,
        date.day + dayOffset,
      ).subtract(offset);
      NextCourseWidgetEntry course(String name, int period, int hour) =>
          NextCourseWidgetEntry(
            name: name,
            location: '西楼',
            start: day.add(Duration(hours: hour)),
            end: day.add(Duration(hours: hour, minutes: 45)),
            startClass: period,
            endClass: period,
            week: 9,
          );
      return jsonEncode(
        NextCourseWidgetSnapshot(
          generatedAt: fire.subtract(const Duration(hours: 2)),
          locale: locale,
          signedIn: signedIn,
          days: [
            NextCourseWidgetDay(
              start: day,
              known: known,
              courses: [
                for (final name in names) course(name, 5, 14),
                if (names.isNotEmpty) course('晚课', 9, 19),
              ],
            ),
          ],
        ).toJson(),
      );
    }

    Future<void> dispatch() =>
        dispatchAndroidTask(AndroidTaskScheduler.courseTaskId, {
          'task': 'courseReminder',
          'generation': 'plan',
          'at': fire.millisecondsSinceEpoch,
          'title': 'Old title',
          'body': 'Old class',
        });

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      alarms.clear();
      shown.clear();
      activityCalls.clear();
      reads = 0;
      beforeSecondRead = null;
      owner = 'widget-owner';
      fire = DateTime.now().toUtc().subtract(const Duration(seconds: 1));
      snapshot = timetable();
      SharedPreferences.setMockInitialValues({
        SpKeys.courseReminderEnabled: true,
        SpKeys.courseLiveUpdatesEnabled: false,
        SpKeys.localeKey: 'zh',
        generationKey: 'plan',
        plansKey: jsonEncode([
          {
            'at': fire.add(const Duration(days: 1)).millisecondsSinceEpoch,
            'title': 'Old title',
            'body': 'Another old class',
          },
        ]),
      });
      AndroidAlarmManager.setTestOverrides(
        getCallbackHandle: (_) => CallbackHandle.fromRawHandle(1),
      );
      messenger.setMockMethodCallHandler(AndroidAlarmManager.channel, (
        call,
      ) async {
        alarms.add(call);
        return true;
      });
      messenger.setMockMethodCallHandler(notifications, (call) async {
        if (call.method == 'show') shown.add(call.arguments as Map);
        return true;
      });
      messenger.setMockMethodCallHandler(CourseReminderService.channel, (
        call,
      ) async {
        activityCalls.add(call.method);
        throw MissingPluginException();
      });
      messenger.setMockMethodCallHandler(CourseLiveUpdatesController.channel, (
        call,
      ) async {
        if (call.method != 'readLiveUpdateSnapshot') {
          throw MissingPluginException();
        }
        if (++reads == 2) await beforeSecondRead?.call();
        return {'generation': owner, 'snapshot': snapshot};
      });
    });
    tearDown(() {
      for (final channel in [
        notifications,
        AndroidAlarmManager.channel,
        CourseReminderService.channel,
        CourseLiveUpdatesController.channel,
      ]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
      debugDefaultTargetPlatformOverride = null;
      expect(activityCalls, isEmpty);
    });

    test('a nightly snapshot replaces stale alarm text and preserves the next wake', () async {
      await dispatch();
      final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
      expect(shown.single['title'], l10n.courseReminderTitle);
      expect(
        shown.single['body'],
        [
          l10n.courseReminderCourse('14:00', '新课', '西楼'),
          l10n.courseReminderCourse('14:00', '并行课', '西楼'),
        ].join('\n'),
      );
      expect(alarms.single.method, 'Alarm.oneShotAt');
      final next = alarms.single.arguments as List;
      expect(next[5], fire.add(const Duration(days: 1)).millisecondsSinceEpoch);
      expect(next[8], {
        'task': 'courseReminder',
        'generation': 'plan',
        'at': next[5],
      });
    });

    test(
      'missing, damaged or out-of-range snapshots report unknown and rearm',
      () async {
        final l10n = await AppLocalizations.delegate.load(const Locale('zh'));
        for (final raw in [
          null,
          '',
          '{',
          '{}',
          '{"version":1,"signedIn":true,"days":[]}',
          timetable(dayOffset: 0),
          timetable(dayOffset: 2),
        ]) {
          snapshot = raw;
          alarms.clear();
          shown.clear();
          await dispatch();
          expect(alarms.single.method, 'Alarm.oneShotAt');
          expect(shown.single['title'], l10n.courseReminderTitle);
          expect(shown.single['body'], l10n.courseReminderUnknown);
        }
      },
    );

    test('known empty and unknown days use distinct messages across Beijing New Year', () async {
      fire = DateTime.utc(2026, 12, 31, 16); // Jan 1, 00:00 in Beijing.
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      for (final known in [true, false]) {
        snapshot = timetable(known: known, names: [], locale: 'en');
        final reminder = await CourseReminderService.reminderForAlarm(fire);
        expect(
          reminder?.body,
          known ? l10n.courseReminderRest : l10n.courseReminderUnknown,
        );
      }
    });

    test(
      'a refresh finishing during delivery uses the latest accepted timetable',
      () async {
        beforeSecondRead = () async {
          snapshot = timetable(names: ['已调课']);
        };
        await dispatch();
        expect(shown.single['body'], contains('已调课'));
        expect(shown.single['body'], isNot(contains('新课')));
      },
    );

    test(
      'a replaced native account invalidates the pending notification',
      () async {
        beforeSecondRead = () async {
          owner = 'other-owner';
          snapshot = timetable(names: ['其他账号']);
        };
        await dispatch();
        expect(reads, 2);
        expect(shown, isEmpty);
      },
    );

    test(
      'a replaced reminder plan invalidates the pending notification',
      () async {
        beforeSecondRead = () async {
          final sp = await SharedPreferences.getInstance();
          await sp.setString(generationKey, 'replacement');
          await sp.setString(plansKey, '[]');
        };
        await dispatch();
        expect(reads, 2);
        expect(shown, isEmpty);
        expect(
          (await SharedPreferences.getInstance()).getString(plansKey),
          '[]',
        );
      },
    );

    test(
      'revocation or a signed-out snapshot never falls back to stale text',
      () async {
        owner = null;
        await dispatch();
        snapshot = null;
        await dispatch();
        owner = 'owner';
        snapshot = timetable(signedIn: false);
        await dispatch();
        expect(shown, isEmpty);
      },
    );

    test(
      'logout during an empty snapshot read also suppresses unknown',
      () async {
        snapshot = null;
        beforeSecondRead = () async {
          owner = null;
          await (await SharedPreferences.getInstance()).remove(generationKey);
        };
        await dispatch();
        expect(reads, 2);
        expect(shown, isEmpty);
      },
    );

    test(
      'disabled or superseded alarms cannot rearm or read the timetable',
      () async {
        final sp = await SharedPreferences.getInstance();
        await sp.setBool(SpKeys.courseReminderEnabled, false);
        await dispatch();
        await sp.setBool(SpKeys.courseReminderEnabled, true);
        await sp.setString(generationKey, 'replacement');
        await dispatch();
        expect(alarms, isEmpty);
        expect(reads, 0);
        expect(shown, isEmpty);
      },
    );
  });

  test('one-minute test uses a distinct exact waking background Dart alarm and logout cancels both tasks', () async {
    SharedPreferences.setMockInitialValues({'unrelated': 'keep'});
    AndroidAlarmManager.setTestOverrides(
      getCallbackHandle: (_) => CallbackHandle.fromRawHandle(1),
    );
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(AndroidAlarmManager.channel, (
      call,
    ) async {
      calls.add(call);
      return true;
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.weijx.fzu_assistant/reminders'),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (_) async => true,
    );
    final before = DateTime.now().millisecondsSinceEpoch;
    await AndroidTaskScheduler.testNotification();
    final args =
        calls.singleWhere((c) => c.method == 'Alarm.oneShotAt').arguments
            as List;
    expect(args[0], AndroidTaskScheduler.testTaskId);
    expect(args[2], isTrue); // allowWhileIdle
    expect(args[3], isTrue); // exact
    expect(args[4], isTrue); // wakeup
    expect(args[6], isTrue); // rescheduleOnReboot
    expect(args[5], greaterThanOrEqualTo(before + 60000));
    expect((args[8] as Map)['task'], 'notificationTest');
    await AndroidTaskScheduler.cancelAll();
    final canceled = calls
        .where((c) => c.method == 'Alarm.cancel')
        .map((c) => (c.arguments as List).first);
    expect(
      canceled,
      containsAll([
        AndroidTaskScheduler.courseTaskId,
        AndroidTaskScheduler.testTaskId,
      ]),
    );
    expect(
      (await SharedPreferences.getInstance()).getString('unrelated'),
      'keep',
    );
  });
}
