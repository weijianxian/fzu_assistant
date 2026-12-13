import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/constants/sp_keys.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/main.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/guest/welcome_page.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_form.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_mascot.dart';
import 'package:fzu_assistant/service/app_themes.dart';
import 'package:fzu_assistant/service/course_reminder_service.dart';
import 'package:fzu_assistant/service/desktop_window.dart';
import 'package:fzu_assistant/service/first_launch_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:fzu_assistant/service/windows_background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures/windows_background.dart';

class _Reminder extends CourseReminderService {
  bool notifications = false;
  bool exact = false;
  final requests = <String>[];
  int syncs = 0;

  @override
  Future<Map<String, bool>> permissions() async => {
    'notifications': notifications,
    'exact': exact,
  };

  @override
  Future<void> requestPermission(String permission) async {
    requests.add(permission);
    if (permission == 'requestNotifications') notifications = true;
    if (permission == 'requestExact') exact = true;
  }

  @override
  Future<void> sync(AppSettings settings) async {
    syncs++;
  }
}

class _FailingFirstLaunch extends FirstLaunchService {
  bool failOnce = true;

  @override
  Future<void> complete(AppSettings settings) async {
    if (failOnce) {
      failOnce = false;
      throw StateError('Storage unavailable');
    }
    await super.complete(settings);
  }
}

Future<void> _captureWelcome(WidgetTester tester, String name) async {
  const directory = String.fromEnvironment('WELCOME_CAPTURE_DIR');
  if (directory.isEmpty) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('welcome-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File('$directory/$name.png').writeAsBytes(
        bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
    } finally {
      image.dispose();
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'startup routes new users through welcome and skips completed users',
    (tester) async {
      for (final completed in [false, true]) {
        SharedPreferences.setMockInitialValues({
          SpKeys.welcomeCompleted: completed,
        });
        await tester.pumpWidget(
          MaterialApp(
            home: SplashScreen(
              settingsReady: Future<void>.value(),
              authenticate: () async => false,
            ),
            onGenerateRoute: (settings) => MaterialPageRoute(
              settings: settings,
              builder: (_) => Text(settings.name ?? ''),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(completed ? AppRoutes.login : AppRoutes.welcome),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets(
    'Android guide reuses platform settings and validates reminder opt-in',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      addTearDown(settings.dispose);
      await settings.load();
      final reminder = _Reminder();
      await tester.pumpWidget(
        AppSettingsProvider(
          settings: settings,
          child: MaterialApp(
            theme: buildTheme(Colors.teal),
            locale: const Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            onGenerateRoute: (route) => MaterialPageRoute(
              settings: route,
              builder: (_) => Scaffold(body: Text(route.name ?? '')),
            ),
            home: WelcomePage(destination: AppRoutes.login, reminder: reminder),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(WelcomePage)),
      )!;
      expect(reminder.requests, isEmpty);
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.welcomeThemeTitle), findsOneWidget);
      await tester.tap(find.byKey(const Key('welcome-theme-blue')));
      await tester.pumpAndSettle();
      expect(settings.themeKey.value, 'blue');
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.showNonCurrentWeekCourses));
      expect(settings.showNonCurrentWeekCourses.value, isTrue);
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      expect(reminder.requests, isEmpty);
      expect(find.text(l10n.settingsPlatformSection), findsOneWidget);
      expect(find.text(l10n.welcomePlatformTitle), findsNothing);
      expect(find.text('通知权限'), findsNothing);
      await tester.ensureVisible(find.text(l10n.courseReminderSettings));
      await tester.tap(find.text(l10n.courseReminderSettings));
      await tester.pumpAndSettle();
      expect(find.text(AppRoutes.courseReminderSettings), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      settings.courseReminderEnabled.value = true;
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.reminderPermissionsRequired), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          SpKeys.welcomeCompleted,
        ),
        isNull,
      );
      reminder.notifications = true;
      reminder.exact = true;
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginForm), findsOneWidget);
      expect(find.text('登录教务系统'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          SpKeys.welcomeCompleted,
        ),
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets('other platforms end with the shared login form', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await settings.load();
    await tester.pumpWidget(
      AppSettingsProvider(
        settings: settings,
        child: MaterialApp(
          theme: buildTheme(Colors.blue),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateRoute: (route) => MaterialPageRoute(
            settings: route,
            builder: (_) => const Scaffold(body: Text('destination')),
          ),
          home: const WelcomePage(destination: AppRoutes.login),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Customize appearance'), findsOneWidget);
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
    expect(find.text('Background activity and notifications'), findsNothing);
    expect(find.text('Sign in to academic services'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool(SpKeys.welcomeCompleted),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('completion failure before login is visible and retryable', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await settings.load();
    final firstLaunch = _FailingFirstLaunch();
    await tester.pumpWidget(
      AppSettingsProvider(
        settings: settings,
        child: MaterialApp(
          theme: buildTheme(Colors.blue),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateRoute: (route) => MaterialPageRoute(
            settings: route,
            builder: (_) => const Scaffold(body: Text('destination')),
          ),
          home: WelcomePage(
            destination: AppRoutes.login,
            firstLaunch: firstLaunch,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    expect(
      find.text('Couldn’t save your settings. Try again.'),
      findsOneWidget,
    );
    expect(find.text('destination'), findsNothing);
    expect(
      (await SharedPreferences.getInstance()).getBool(SpKeys.welcomeCompleted),
      isNull,
    );
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool(SpKeys.welcomeCompleted),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
    'Windows tray choice uses existing service and actual readiness',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettings();
      addTearDown(settings.dispose);
      await settings.load();
      final native = FakeBackgroundWindow();
      final window = DesktopWindow.forTesting(native);
      final tray = FakeBackgroundTray();
      final background = WindowsBackgroundService.forTesting(
        window: window,
        tray: tray,
      );
      addTearDown(() {
        background.dispose();
        window.dispose();
      });
      await tester.pumpWidget(
        AppSettingsProvider(
          settings: settings,
          child: MaterialApp(
            theme: buildTheme(Colors.teal),
            locale: const Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WelcomePage(
              destination: AppRoutes.home,
              background: background,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      expect(tray.ready, isFalse);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(WelcomePage)),
      )!;
      expect(find.text(l10n.welcomePlatformTitle), findsOneWidget);
      expect(find.text(l10n.windowsBackgroundDisabled), findsOneWidget);
      await tester.tap(find.text(l10n.windowsBackgroundCloseToTray));
      await tester.pumpAndSettle();
      expect(background.enabled, isTrue);
      expect(background.trayReady, isTrue);
      expect(find.text(l10n.windowsBackgroundReady), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          SpKeys.windowsCloseToTray,
        ),
        isTrue,
      );
      await tester.tap(find.byKey(const Key('welcome-continue')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.welcomeSignedInDescription), findsOneWidget);
      expect(find.text(l10n.welcomeFinish), findsOneWidget);
      expect(find.text(l10n.welcomeLoginTitle), findsNothing);
      expect(find.byType(LoginForm), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets('compact phone and landscape layout keep controls usable', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await settings.load();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.viewPadding = tester.view.padding;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppSettingsProvider(
        settings: settings,
        child: MaterialApp(
          theme: buildTheme(Colors.blue),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: const Key('welcome-capture'),
            child: WelcomePage(
              destination: AppRoutes.login,
              reminder: _Reminder(),
            ),
          ),
        ),
      ),
    );
    for (final size in [const Size(320, 640), const Size(800, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      for (var step = 0; step < 4; step++) {
        expect(
          find.byKey(const Key('welcome-continue')).hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: '$size step $step');
        if (step == 0 || step == 3) {
          await _captureWelcome(tester, '${size.width.toInt()}-step-$step');
        }
        if (step < 3) {
          await tester.tap(find.byKey(const Key('welcome-continue')));
          await tester.pumpAndSettle();
        }
      }
      if (size.width == 320) {
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('wide Windows guide puts the login mascot beside the guide', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await settings.load();
    final window = DesktopWindow.forTesting(FakeBackgroundWindow());
    final background = WindowsBackgroundService.forTesting(
      window: window,
      tray: FakeBackgroundTray(),
    );
    addTearDown(() {
      background.dispose();
      window.dispose();
    });
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppSettingsProvider(
        settings: settings,
        child: MaterialApp(
          theme: buildTheme(Colors.teal),
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RepaintBoundary(
            key: const Key('welcome-capture'),
            child: WelcomePage(
              destination: AppRoutes.login,
              background: background,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginMascot), findsOneWidget);
    expect(
      tester.getCenter(find.byType(LoginMascot)).dx,
      lessThan(tester.getCenter(find.byType(LinearProgressIndicator)).dx),
    );
    expect(
      tester.getCenter(find.byKey(const Key('welcome-continue'))).dx,
      greaterThan(600),
    );
    await _captureWelcome(tester, 'windows-wide-step-0');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(300, 300));
    await mouse.moveTo(const Offset(1000, 300));
    await tester.pump(const Duration(milliseconds: 140));
    expect(
      tester.widget<LoginMascot>(find.byType(LoginMascot)).eyeOffset!.dx,
      greaterThan(0),
    );
    await tester.tap(find.byKey(const Key('welcome-mascot')));
    await tester.pump(const Duration(milliseconds: 180));
    expect(
      tester.widget<LoginMascot>(find.byType(LoginMascot)).eyesClosed,
      isTrue,
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      tester.widget<LoginMascot>(find.byType(LoginMascot)).eyesClosed,
      isFalse,
    );
    await mouse.removePointer();
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    await _captureWelcome(tester, 'windows-wide-step-2');
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpAndSettle();
    expect(find.byType(LoginMascot), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _captureWelcome(tester, 'windows-compact-step-2');

    tester.view.physicalSize = const Size(700, 600);
    await tester.pumpAndSettle();
    expect(find.byType(LoginMascot), findsNothing);
    expect(
      find.byKey(const Key('welcome-continue')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });
}
