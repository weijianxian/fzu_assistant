import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/widget/layout/app_theme_background.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/feature_access.dart';
import 'package:fzu_assistant/model/campus_service.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/academic/academic_shortcuts_page.dart';
import 'package:fzu_assistant/screen/toolbox/toolbox.dart';
import 'package:fzu_assistant/screen/toolbox/widgets/toolbox_menu.dart';
import 'package:fzu_assistant/service/api/academic_readable_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

Widget _app(
  AppSettings settings, {
  Widget child = const ToolboxPage(),
  GlobalKey<NavigatorState>? navigatorKey,
  RouteFactory? onGenerateRoute,
  Locale locale = const Locale('zh'),
  double textScale = 1,
  ThemeData? theme,
}) => AppSettingsProvider(
  settings: settings,
  child: MaterialApp(
    navigatorKey: navigatorKey,
    theme: theme ?? settings.lightTheme,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    onGenerateRoute: onGenerateRoute,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: RepaintBoundary(
        key: const ValueKey('toolbox-capture'),
        child: AppThemeBackground(child: child!),
      ),
    ),
    home: child,
  ),
);

Future<void> _capture(WidgetTester tester, String name) async {
  const directory = String.fromEnvironment('TOOLBOX_CAPTURE_DIR');
  if (directory.isEmpty) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('toolbox-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$directory/toolbox-$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

Future<void> _reveal(WidgetTester tester, String label) async {
  final scrollable = find
      .descendant(
        of: find.byType(ToolboxMenu),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(
    find.text(label),
    180,
    scrollable: scrollable,
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    const font = String.fromEnvironment('TOOLBOX_CAPTURE_FONT');
    if (font.isEmpty) return;
    await (FontLoader('Roboto')..addFont(
          File(font).readAsBytes().then((bytes) => bytes.buffer.asByteData()),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets('each toolbox card opens its original full-page route', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 860);
    addTearDown(tester.view.reset);
    final settings = AppSettings()..papersAccess.value = FeatureAccess.allow;
    addTearDown(settings.dispose);
    final root = GlobalKey<NavigatorState>();
    String? opened;
    await tester.pumpWidget(
      _app(
        settings,
        navigatorKey: root,
        onGenerateRoute: (route) {
          opened = route.name;
          return MaterialPageRoute<void>(
            settings: route,
            builder: (_) => const Scaffold(),
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(ToolboxPage)))!;
    final destinations = [
      (l10n.academicChanges, AppRoutes.academicChanges),
      (l10n.gpaInfo, AppRoutes.gpa),
      (l10n.marksQuery, AppRoutes.marks),
      (l10n.creditStats, AppRoutes.credit),
      (l10n.cultivatePlan, AppRoutes.cultivatePlan),
      (l10n.unifiedExam, AppRoutes.unifiedExam),
      (l10n.examRoom, AppRoutes.examRoom),
      (l10n.pastPapers, AppRoutes.papers),
      (l10n.emptyClassroom, AppRoutes.emptyRoom),
      (l10n.classroomUsage, AppRoutes.classroomUsage),
      (l10n.learningCenter, AppRoutes.learningCenter),
      (l10n.officeNotice, AppRoutes.notice),
      (l10n.jobFairTitle, AppRoutes.jobFair),
      (l10n.jiaxiLectures, AppRoutes.lectures),
      (l10n.evaluation, AppRoutes.evaluation),
      (l10n.academicShortcuts, AppRoutes.academicShortcuts),
      (l10n.campusServices, AppRoutes.campusServices),
      (l10n.utilityPayment, AppRoutes.utilityPayment),
    ];
    for (final (formalTitle, route) in destinations) {
      final label = switch (route) {
        AppRoutes.emptyRoom => '空教室',
        AppRoutes.jobFair => '招聘会',
        AppRoutes.classroomUsage => '教室占用',
        AppRoutes.academicShortcuts => '教务入口',
        _ => formalTitle,
      };
      await _reveal(tester, label);
      final tile = find.widgetWithText(ToolboxFeatureCard, label);
      final semanticsNode = tester.getSemantics(find.text(label));
      expect(semanticsNode.label, startsWith(formalTitle));
      expect(
        semanticsNode,
        isSemantics(
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      final card = find.descendant(of: tile, matching: find.byType(Card));
      expect(card, findsOneWidget);
      // The corner area is actionable too, not only the label / icon.
      await tester.tapAt(
        tester.getRect(card).bottomRight - const Offset(16, 16),
      );
      await tester.pumpAndSettle();
      expect(opened, route);
      expect(root.currentState!.canPop(), isTrue);
      root.currentState!.pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text(l10n.downloadLibrary), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'search opens service routes with their original session policy',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 860);
      addTearDown(tester.view.reset);
      final settings = AppSettings()..papersAccess.value = FeatureAccess.hide;
      addTearDown(settings.dispose);
      final root = GlobalKey<NavigatorState>();
      RouteSettings? opened;
      await tester.pumpWidget(
        _app(
          settings,
          navigatorKey: root,
          onGenerateRoute: (route) {
            if (route.name == AppRoutes.toolboxSearch) {
              return AppRouter.onGenerateRoute(route);
            }
            opened = route;
            return MaterialPageRoute<void>(
              settings: route,
              builder: (_) => const Scaffold(),
            );
          },
        ),
      );
      await tester.tap(find.byTooltip('搜索工具和服务'));
      await tester.pumpAndSettle();
      final input = find.byType(TextField);
      Future<void> search(String query) async {
        await tester.enterText(input, query);
        await tester.pumpAndSettle();
      }

      Future<void> openResult(String label) async {
        await tester.tap(find.widgetWithText(ListTile, label));
        await tester.pumpAndSettle();
        root.currentState!.pop();
        await tester.pumpAndSettle();
      }

      await search('  GpA   绩点 ');
      expect(find.byType(ListTile), findsOneWidget);
      await openResult('绩点信息');
      expect(opened!.name, AppRoutes.gpa);
      await search('CET-6');
      await openResult('统考成绩');
      expect(opened!.name, AppRoutes.unifiedExam);
      final l10n = AppLocalizations.of(tester.element(input))!;
      await search('网络故障');
      await openResult(l10n.campusNetworkRepair);
      expect(
        (opened!.arguments as WebViewArgs).url,
        CampusService.networkRepair.url,
      );
      for (final query in ['一键评议', 'one-key evaluation']) {
        await search(query);
        await openResult(l10n.evaluation);
        expect(opened!.name, AppRoutes.evaluation);
      }
      await search('office notices');
      await openResult(l10n.officeNotice);
      expect(opened!.name, AppRoutes.notice);
      await search('  Library  预约 ');
      await openResult('图书馆预约');
      final library = opened!.arguments as WebViewArgs;
      expect(library.title, '图书馆预约');
      expect(library.url, CampusService.libraryReservation.url);
      expect(library.injectCookies, isFalse);
      expect(
        library.injectSsoCookies,
        CampusService.libraryReservation.requiresSso,
      );
      await search('defer exam');
      await openResult('缓考申请');
      final deferral = opened!.arguments as AcademicReadableArgs;
      expect(deferral.title, '缓考申请');
      expect(deferral.path, 'glsq/hksq/hkapplication.aspx');
      await search('报修');
      expect(find.byType(ListTile), findsNWidgets(2));
      await _capture(tester, 'search-phone');
      await openResult('公寓报修');
      final dorm = opened!.arguments as WebViewArgs;
      expect(opened!.name, AppRoutes.webview);
      expect(dorm.url, CampusService.dormRepair.url);
      expect(dorm.injectCookies, isFalse);
      expect(dorm.injectSsoCookies, CampusService.dormRepair.requiresSso);
      expect(tester.widget<TextField>(input).controller!.text, '报修');
      await openResult('校园网报修');
      expect(
        (opened!.arguments as WebViewArgs).url,
        CampusService.networkRepair.url,
      );
      await search('缓考');
      await openResult('缓考申请');
      expect(opened!.name, AppRoutes.academicReadable);
      expect(
        (opened!.arguments as AcademicReadableArgs).path,
        'glsq/hksq/hkapplication.aspx',
      );
      final openedPaths = <String>[];
      for (final section in academicShortcutSections(l10n)) {
        for (final (title, path) in section.$2) {
          if (!AcademicReadableService.allowedPaths.contains(path)) continue;
          await search(title);
          await openResult(title);
          expect(opened!.name, AppRoutes.academicReadable);
          final args = opened!.arguments as AcademicReadableArgs;
          expect(args.title, title);
          expect(args.path, path);
          openedPaths.add(args.path);
        }
      }
      expect(
        openedPaths,
        unorderedEquals(AcademicReadableService.allowedPaths),
      );
      await search('特殊补选');
      await openResult('特殊补选');
      expect(opened!.name, AppRoutes.webview);
      final special = opened!.arguments as WebViewArgs;
      expect(special.url, endsWith('/student/glxk/bxk/bxk_cszt.aspx'));
      expect(special.injectCookies, isTrue);
      expect(special.injectSsoCookies, isFalse);
      await search('嘉锡讲坛');
      expect(find.byType(ListTile), findsOneWidget);
      await openResult('嘉锡讲坛');
      expect(opened!.name, AppRoutes.lectures);
      await search('电费');
      await openResult('水电缴费');
      expect(opened!.name, AppRoutes.utilityPayment);
      await search('课本评议');
      await openResult('教材评议');
      expect(opened!.name, AppRoutes.textbookEvaluation);
      await search('历年卷');
      expect(find.text(l10n.toolboxSearchEmpty), findsOneWidget);
      await search('past papers');
      expect(find.text(l10n.toolboxSearchEmpty), findsOneWidget);
      await search('真题');
      expect(find.text(l10n.toolboxSearchEmpty), findsOneWidget);
      settings.papersAccess.value = FeatureAccess.tip;
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, '历年卷'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('landscape search opens the textbook tab in the detail pane', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 480);
    addTearDown(tester.view.reset);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await tester.pumpWidget(_app(settings, locale: const Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search tools and services'));
    await tester.pumpAndSettle();
    for (final (query, title) in [
      ('缓考', 'Defer an exam'),
      ('图书馆 预约', 'Library reservations'),
      ('教室占用', 'Classroom availability'),
      ('嘉锡讲坛', 'Jiaxi lectures'),
      ('调课', 'Academic updates'),
    ]) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, title), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), '  TEXTBOOK  ');
    await tester.pumpAndSettle();
    await _capture(tester, 'search-landscape');
    await tester.tap(find.widgetWithText(ListTile, 'Textbook evaluation'));
    await tester.pumpAndSettle();
    expect(find.byType(ToolboxMenu), findsOneWidget);
    expect(
      DefaultTabController.of(tester.element(find.byType(TabBar))).index,
      1,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(ListTile, 'Textbook evaluation'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('English toolbox localizes all four short menu titles', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 860);
    addTearDown(tester.view.reset);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await tester.pumpWidget(_app(settings, locale: const Locale('en')));
    await tester.pumpAndSettle();

    for (final (route, englishTitle, chineseTitle) in [
      (AppRoutes.emptyRoom, 'Empty rooms', '空教室'),
      (AppRoutes.classroomUsage, 'Room usage', '教室占用'),
      (AppRoutes.jobFair, 'Job fairs', '招聘会'),
      (AppRoutes.academicShortcuts, 'Academics', '教务入口'),
    ]) {
      await _reveal(tester, englishTitle);
      final card = find.byKey(ValueKey('toolbox-card-$route'));
      expect(
        find.descendant(of: card, matching: find.text(englishTitle)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text(chineseTitle)),
        findsNothing,
      );
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('paper hide and consent state update the toolbox immediately', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await tester.pumpWidget(_app(settings));
    await tester.pumpAndSettle();
    await _reveal(tester, '历年卷');
    final l10n = AppLocalizations.of(tester.element(find.byType(ToolboxPage)))!;
    expect(
      tester.getSemantics(find.text('历年卷')).label,
      contains(l10n.thirdPartyDisabled),
    );
    settings.papersAccess.value = FeatureAccess.hide;
    await tester.pumpAndSettle();
    expect(find.text('历年卷'), findsNothing);
    settings.papersAccess.value = FeatureAccess.allow;
    await tester.pumpAndSettle();
    await _reveal(tester, '历年卷');
    final label = tester.getSemantics(find.text('历年卷')).label;
    expect(label, contains(l10n.pastPapersDescription));
    expect(label, isNot(contains(l10n.thirdPartyDisabled)));
    await tester.pumpWidget(const SizedBox());
  });

  if (const String.fromEnvironment('TOOLBOX_CAPTURE_DIR').isNotEmpty) {
    testWidgets('captures toolbox screens for visual review', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final (name, size, locale, scale, dark) in [
        ('phone-light', const Size(400, 860), const Locale('zh'), 1.0, false),
        ('phone-dark', const Size(400, 860), const Locale('zh'), 1.0, true),
        ('phone-large', const Size(360, 800), const Locale('en'), 2.0, false),
        ('wide-light', const Size(1200, 800), const Locale('zh'), 1.0, false),
        ('wide-dark', const Size(1200, 800), const Locale('en'), 1.4, true),
      ]) {
        tester.view.physicalSize = size;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        final settings = AppSettings()
          ..papersAccess.value = FeatureAccess.allow;
        await tester.pumpWidget(
          _app(
            settings,
            locale: locale,
            textScale: scale,
            theme: dark ? settings.darkTheme : settings.lightTheme,
          ),
        );
        await tester.pumpAndSettle();
        await _capture(tester, name);
        if (name == 'phone-light') {
          await _reveal(tester, '学习中心');
          await _capture(tester, 'phone-campus');
        }
        if (name == 'phone-large' || name == 'wide-dark') {
          final menuScroll = tester.state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(ToolboxMenu),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          // Settle lazy row extents before capturing the end of the menu.
          for (var pass = 0; pass < 3; pass++) {
            menuScroll.position.jumpTo(menuScroll.position.maxScrollExtent);
            await tester.pumpAndSettle();
          }
          await _capture(tester, '$name-campus');
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        settings.dispose();
      }
    });
  }
}
