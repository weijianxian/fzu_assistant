import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../fixtures/next_course_widget_channel.dart';
import '../../fixtures/reminder_channel.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/widget/layout/split_navigation_page.dart';
import 'package:fzu_assistant/common/widget/navigation/chevron_list_tile.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/my/my.dart';
import 'package:fzu_assistant/screen/my/account_management_page.dart';
import 'package:fzu_assistant/screen/my/calendar/calendar_page.dart';
import 'package:fzu_assistant/screen/my/profile_page.dart';
import 'package:fzu_assistant/screen/settings/general_settings_page.dart';
import 'package:fzu_assistant/screen/settings/settings_page.dart';
import 'package:fzu_assistant/screen/toolbox/gpa/gpa_page.dart';
import 'package:fzu_assistant/screen/toolbox/marks/marks_page.dart';
import 'package:fzu_assistant/screen/toolbox/toolbox.dart';
import 'package:fzu_assistant/screen/toolbox/widgets/toolbox_menu.dart';
import 'package:fzu_assistant/screen/toolbox/empty_room/empty_room_page.dart';
import 'package:fzu_assistant/service/api/academic_calendar_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/service/next_course_widget_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Calendar extends Fake implements AcademicCalendarService {
  int requests = 0;

  @override
  Future<SchoolCalendar> getSchoolCalendar() async => const SchoolCalendar(
    currentTerm: '202601',
    terms: [
      CalTerm(
        termId: '2026012026083120270124',
        schoolYear: '2026',
        term: '202601',
        startDate: '2026-08-31',
        endDate: '2027-01-24',
      ),
    ],
  );

  @override
  Future<CalTermEvents> loadOrFetchTermEvents(
    String termId, {
    bool useCache = true,
  }) async {
    if (++requests == 1) throw StateError('校历加载中断');
    return CalTermEvents(
      termId: termId,
      events: const [
        CalTermEvent(name: '开学', startDate: '8月31日', endDate: '8月31日'),
      ],
    );
  }
}

Widget _app(
  AppSettings settings,
  Widget home,
  GlobalKey<NavigatorState> root, {
  RouteFactory? routeFactory,
}) => AppSettingsProvider(
  settings: settings,
  child: MaterialApp(
    navigatorKey: root,
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    onGenerateRoute: routeFactory ?? AppRouter.onGenerateRoute,
    home: home,
  ),
);

void main() {
  late List<MethodCall> widgetCalls;
  testWidgets('空教室横屏矮窗口查询条件可滚动且不溢出', (tester) async {
    tester.view.physicalSize = const Size(640, 280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: EmptyRoomPage(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(FilledButton, '查询').hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  setUp(() async {
    mockReminderChannel();
    widgetCalls = mockNextCourseWidgetChannel();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await ApiClient.instance.clearSession();
  });

  testWidgets('校历按学期编号标记当前学期，重新展开成功后清除旧错误', (tester) async {
    final settings = AppSettings();
    addTearDown(settings.dispose);
    final api = _Calendar();
    await tester.pumpWidget(
      _app(settings, CalendarPage(service: api), GlobalKey<NavigatorState>()),
    );
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CalendarPage)),
    )!;
    final term = find.text(l10n.academicYearTerm('2026', '2027', '1'));
    expect(find.text(l10n.current), findsOneWidget);
    await tester.tap(term);
    await tester.pumpAndSettle();
    expect(find.text(l10n.loadingFailed('校历加载中断')), findsOneWidget);
    await tester.tap(term);
    await tester.pumpAndSettle();
    await tester.tap(term);
    await tester.pumpAndSettle();
    expect(api.requests, 2);
    expect(find.textContaining('校历加载中断'), findsNothing);
    expect(find.text('开学'), findsOneWidget);
  });

  test('widget cleanup does not retain a completed write from an old zone', () async {
    final oldMicrotasks = <void Function()>[];
    final oldZone = Zone.current.fork(
      specification: ZoneSpecification(
        scheduleMicrotask: (self, parent, zone, task) {
          oldMicrotasks.add(() => zone.run(task));
        },
      ),
    );
    final service = oldZone.run(NextCourseWidgetService.new);
    addTearDown(service.error.dispose);
    addTearDown(service.snapshot.dispose);
    widgetCalls.clear();

    void flushOldMicrotasks() {
      for (var i = 0; oldMicrotasks.isNotEmpty && i < 1000; i++) {
        oldMicrotasks.removeAt(0)();
      }
      expect(oldMicrotasks, isEmpty);
    }

    var firstCompleted = false;
    oldZone.run(() {
      unawaited(
        service.clear().then<void>((_) {
          firstCompleted = true;
        }),
      );
    });
    flushOldMicrotasks();
    expect(firstCompleted, isTrue);

    // Simulate the next widget test: the previous zone is no longer pumped.
    final second = service.clear();
    final scheduledIntoOldZone = oldMicrotasks.isNotEmpty;
    // Drain before asserting, so the original bug fails without hanging tests.
    flushOldMicrotasks();
    await second;
    expect(scheduledIntoOldZone, isFalse);
    expect(widgetCalls.where((call) => call.method == 'clear'), hasLength(2));
  });

  testWidgets(
    'portrait account management remains accessible when profile loading fails',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final settings = AppSettings();
      addTearDown(settings.dispose);
      final root = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_app(settings, const MyPage(), root));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('设置')).dy,
        lessThan(tester.getTopLeft(find.text('账号管理')).dy),
      );
      expect(
        tester.getTopLeft(find.text('账号管理')).dy,
        lessThan(tester.getTopLeft(find.text('关于')).dy),
      );
      await tester.tap(find.text('账号管理'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountManagementPage), findsOneWidget);
      expect(find.text('教务处'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('landscape toolbox switches tools inside the right pane', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    final root = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(settings, const ToolboxPage(), root));
    await tester.pumpAndSettle();

    expect(find.byType(SplitNavigationPage), findsOneWidget);
    expect(find.byType(GpaPage), findsOneWidget);
    await tester.tap(find.widgetWithText(ToolboxFeatureCard, '成绩查询'));
    await tester.pumpAndSettle();

    expect(find.byType(MarksPage), findsOneWidget);
    expect(root.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape my page keeps settings subpages in the right pane', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    final root = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(settings, const MyPage(), root));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.widgetWithText(ListTile, '个人资料'), findsNothing);
    expect(find.byType(CalendarPage), findsOneWidget);
    expect(tester.getSize(find.byType(ProfilePage)).width, lessThan(410));
    await tester.tap(find.widgetWithText(ListTile, '设置'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.widgetWithIcon(ChevronListTile, Icons.tune));
    await tester.pumpAndSettle();

    expect(find.byType(GeneralSettingsPage), findsOneWidget);
    expect(find.byType(SplitNavigationPage), findsOneWidget);
    expect(root.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape logout replaces the entire app session', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    final root = GlobalKey<NavigatorState>();
    await AuthStorage().saveCredentials('academic-a', 'password');
    await tester.pumpWidget(
      _app(
        settings,
        const MyPage(),
        root,
        routeFactory: (route) => route.name == AppRoutes.login
            ? MaterialPageRoute<void>(
                settings: route,
                builder: (_) => const Scaffold(body: Text('Signed out')),
              )
            : AppRouter.onGenerateRoute(route),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('设置')).dy,
      lessThan(tester.getTopLeft(find.text('账号管理')).dy),
    );
    expect(
      tester.getTopLeft(find.text('账号管理')).dy,
      lessThan(tester.getTopLeft(find.text('关于')).dy),
    );
    await tester.tap(find.widgetWithText(ListTile, '账号管理'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, '教务处'),
        matching: find.byType(TextButton),
      ),
    );
    await tester.pumpAndSettle();
    widgetCalls.clear();
    expect(find.widgetWithText(AlertDialog, '退出教务账号'), findsOneWidget);
    expect(find.textContaining('自定义课程和隐藏记录会保留'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '退出登录'));
    await tester.pumpAndSettle();

    expect(widgetCalls.where((call) => call.method == 'clear'), hasLength(1));
    expect(find.text('Signed out'), findsOneWidget);
    expect(find.byType(MyPage), findsNothing);
    expect(find.byType(SplitNavigationPage), findsNothing);
    expect(root.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait toolbox keeps full-page route navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    final root = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(settings, const ToolboxPage(), root));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithIcon(ToolboxFeatureCard, Icons.school_outlined),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SplitNavigationPage), findsNothing);
    expect(find.byType(GpaPage), findsOneWidget);
    expect(root.currentState!.canPop(), isTrue);
    expect(tester.takeException(), isNull);
  });
}
