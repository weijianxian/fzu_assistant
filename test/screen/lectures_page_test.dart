import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/academic/lectures_page.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures/lectures_fixture.dart';
import '../fixtures/reminder_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient.instance;
  late HttpClientAdapter previousAdapter;
  late LecturesFixtureAdapter adapter;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    mockReminderChannel();
    previousAdapter = api.dio.httpClientAdapter;
    adapter = LecturesFixtureAdapter();
    api.dio.httpClientAdapter = adapter;
    await api.login('20230001', 'fixture-password', '1234');
    adapter.requests.clear();
  });

  tearDown(() async {
    await api.clearSession();
    api.dio.httpClientAdapter = previousAdapter;
  });

  Widget app({
    String locale = 'zh',
    double textScale = 1,
    void Function(WebViewArgs args)? onOpenOfficial,
  }) => MaterialApp(
    locale: Locale(locale),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: const LecturesPage(),
    onGenerateRoute: (settings) {
      expect(settings.name, AppRoutes.webview);
      onOpenOfficial?.call(settings.arguments as WebViewArgs);
      return MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('official-page-fixture')),
      );
    },
  );

  for (final locale in ['zh', 'en']) {
    testWidgets('renders all lecture fields and Beijing time ($locale)', (
      tester,
    ) async {
      await tester.pumpWidget(app(locale: locale));
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(LecturesPage)),
      )!;
      expect(find.byType(AppScaffold), findsOneWidget);
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(ToolPageWrapper), findsOneWidget);
      expect(find.byType(AppCustomScrollView), findsOneWidget);
      expect(find.byType(Table), findsNWidgets(2));
      for (final text in [
        l10n.jiaxiLectures,
        l10n.lectureCategory,
        l10n.lectureIssueNumber,
        l10n.lectureSpeaker,
        l10n.lectureDateTime,
        l10n.lectureLocation,
        l10n.lectureAttendance,
        '人工智能与校园生活',
        '科技',
        '36',
        '李老师',
        '2026-11-05 19:30',
        '旗山校区图书馆报告厅',
        '已听取',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('credits and registration share one refresh and keep actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    adapter.lecturesHtml =
        LecturesFixtureAdapter.registrationHtml +
        LecturesFixtureAdapter.creditsHtml;
    await tester.pumpWidget(app(textScale: 1.3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('讲座学分'));
    await tester.pumpAndSettle();
    expect(find.text('已获学分'), findsOneWidget);
    expect(find.text('听取次数'), findsOneWidget);
    expect(find.text('学分认定方式'), findsOneWidget);
    expect(find.text('4至7次'), findsOneWidget);
    expect(find.text('0.5'), findsNWidgets(2));
    expect(find.text('请留意登记时间。'), findsOneWidget);
    expect(adapter.lectureRequests.single.method, 'GET');

    adapter.failLectureRequests = true;
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('听取次数'), findsOneWidget);
    adapter.failLectureRequests = false;
    adapter.lecturesHtml = adapter.lecturesHtml
        .replaceAll('示例讲坛', '更新后的讲坛')
        .replaceAll('人工智能与校园生活', '更新后的讲座');
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('更新后的讲坛'), findsNWidgets(2));
    await tester.tap(find.text('讲座列表'));
    await tester.pumpAndSettle();
    expect(find.text('更新后的讲座'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '报名'), findsOneWidget);
    expect(adapter.lectureRequests.map((request) => request.method), [
      'GET',
      'GET',
      'GET',
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('credit rules remain readable without earned records', (
    tester,
  ) async {
    const page =
        LecturesFixtureAdapter.registeredHtml +
        LecturesFixtureAdapter.creditsHtml;
    adapter.lecturesHtml = page.replaceFirst('获得学分', '未知列');
    await tester.pumpWidget(app(locale: 'en'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Credits'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not load credit records'),
      findsOneWidget,
    );
    expect(find.text('Credit requirements'), findsOneWidget);
    expect(find.text('Open academic website'), findsOneWidget);
    adapter.lecturesHtml = page.replaceFirst(
      RegExp(r'<tr><td>示例讲坛</td><td>5</td>.*?</tr>'),
      '',
    );
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('No lecture credit records'), findsOneWidget);
    expect(find.text('Credit requirements'), findsOneWidget);
    adapter.lecturesHtml = LecturesFixtureAdapter.registeredHtml;
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('已听取'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('official link preserves academic cookie/session injection', (
    tester,
  ) async {
    WebViewArgs? opened;
    await tester.pumpWidget(app(onOpenOfficial: (args) => opened = args));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(LecturesPage)),
    )!;
    await tester.tap(find.text(l10n.lecturesOpenOfficial));
    await tester.pumpAndSettle();
    expect(opened, isNotNull);
    expect(opened!.url, AcademicService.lecturesUrl);
    expect(opened!.title, l10n.jiaxiLectures);
    expect(opened!.injectCookies, isTrue);
    expect(opened!.injectSsoCookies, isFalse);
    expect(find.text('official-page-fixture'), findsOneWidget);
    adapter.lecturesHtml = LecturesFixtureAdapter.registeredHtml.replaceAll(
      '人工智能与校园生活',
      '网页报名的讲座',
    );
    Navigator.of(tester.element(find.text('official-page-fixture'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('网页报名的讲座'), findsOneWidget);
    expect(adapter.lectureRequests.map((r) => r.method), ['GET', 'GET']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'registration requires confirmation and shows the verified result',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      adapter.lecturesHtml = LecturesFixtureAdapter.registrationHtml;
      adapter.lecturePostHtml = '<script>alert("报名成功");</script>';
      adapter.lecturesHtmlAfterPost = LecturesFixtureAdapter.registeredHtml;
      await tester.pumpWidget(app(textScale: 1.3));
      await tester.pumpAndSettle();
      final register = find.widgetWithText(FilledButton, '报名');
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: dialog, matching: find.text('人工智能与校园生活')),
        findsOneWidget,
      );
      expect(adapter.lectureRequests.map((request) => request.method), ['GET']);
      await tester.tap(
        find.descendant(of: dialog, matching: find.byType(TextButton)),
      );
      await tester.pumpAndSettle();
      expect(adapter.lectureRequests, hasLength(1));
      await tester.tap(register);
      await tester.pumpAndSettle();
      final confirm = find.descendant(of: dialog, matching: register);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('报名成功'), findsOneWidget);
      expect(find.text('已听取'), findsOneWidget);
      expect(adapter.lectureRequests.map((request) => request.method), [
        'GET',
        'GET',
        'POST',
        'GET',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cancellation is hidden without an exact same-form native action',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, '取消报名'), findsNothing);
      expect(find.text('取消报名'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('出勤记录截断时保留旧数据并提示重试，不显示取消成功', (tester) async {
    adapter.lecturesHtml = LecturesFixtureAdapter.cancellableHtml();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final cancel = find.widgetWithText(FilledButton, '取消报名');
    await tester.scrollUntilVisible(cancel, 120);
    await tester.pumpAndSettle();
    await tester.tap(cancel.hitTestable());
    await tester.pumpAndSettle();
    adapter.lecturesHtml = adapter.lecturesHtml.replaceFirst(
      '<td>未听取</td>',
      '',
    );
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: cancel),
    );
    await tester.pumpAndSettle();
    expect(find.text('已取消报名'), findsNothing);
    expect(find.text('未听取'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(adapter.lectureRequests.every((r) => r.method == 'GET'), isTrue);
  });

  testWidgets(
    'native cancellation requires confirmation and the verified result',
    (tester) async {
      adapter.lecturesHtml = LecturesFixtureAdapter.cancellableHtml();
      adapter.lecturePostHtml = '<script>alert("取消报名成功");</script>';
      adapter.lecturesHtmlAfterPost = LecturesFixtureAdapter.registeredHtml
          .replaceAll('人工智能与校园生活', '已取消的讲座');
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final cancel = find.widgetWithText(FilledButton, '取消报名');
      await tester.scrollUntilVisible(cancel, 120);
      await tester.pumpAndSettle();
      await tester.tap(cancel.hitTestable());
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      final context = tester.element(dialog);
      final l10n = AppLocalizations.of(context)!;
      expect(find.text(l10n.lectureCancelConfirm), findsOneWidget);
      final back = MaterialLocalizations.of(context).backButtonTooltip;
      await tester.tap(find.widgetWithText(TextButton, back));
      await tester.pumpAndSettle();
      expect(adapter.lectureRequests.map((request) => request.method), ['GET']);
      await tester.tap(cancel.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: dialog, matching: cancel));
      await tester.pumpAndSettle();
      expect(find.text('已取消报名'), findsOneWidget);
      expect(find.text('已取消的讲座'), findsOneWidget);
      expect(adapter.lectureRequests.map((request) => request.method), [
        'GET',
        'GET',
        'POST',
        'GET',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'refresh keeps previous registrations visible until replacement',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(LecturesPage)),
      )!;
      final pending = Completer<ResponseBody>();
      adapter.nextLectureResponse = pending.future;
      await tester.tap(find.byTooltip(l10n.refresh));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('人工智能与校园生活'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      pending.complete(
        adapter.htmlResponse(
          LecturesFixtureAdapter.registeredHtml.replaceAll(
            '人工智能与校园生活',
            '更新后的讲座',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('人工智能与校园生活'), findsNothing);
      expect(find.text('更新后的讲座'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed refresh retains old data with a visible retry', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(LecturesPage)),
    )!;
    adapter.failLectureRequests = true;
    await tester.tap(find.byTooltip(l10n.refresh));
    await tester.pumpAndSettle();
    expect(find.text('人工智能与校园生活'), findsOneWidget);
    expect(find.text(l10n.retry), findsOneWidget);
    expect(find.text(l10n.lecturesEmpty), findsNothing);
    adapter.failLectureRequests = false;
    await tester.tap(find.text(l10n.retry));
    await tester.pumpAndSettle();
    expect(find.text(l10n.retry), findsNothing);
    expect(find.text('人工智能与校园生活'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty records still expose the official registration action', (
    tester,
  ) async {
    adapter.lecturesHtml =
        '<table id="ContentPlaceHolder1_DataList_xxk"></table>';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(
      tester.element(find.byType(LecturesPage)),
    )!;
    expect(find.text(l10n.lecturesEmpty), findsOneWidget);
    expect(find.text(l10n.lecturesOpenOfficial), findsOneWidget);
    expect(find.byType(Table), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'initial error remains distinct from an empty registration list',
    (tester) async {
      adapter.lecturesHtml = '<p>服务暂时不可用</p>';
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(LecturesPage)),
      )!;
      expect(find.textContaining('未找到已报名讲座表格'), findsOneWidget);
      expect(find.text(l10n.lecturesEmpty), findsNothing);
      expect(find.text(l10n.lecturesOpenOfficial), findsOneWidget);
      adapter.lecturesHtml = LecturesFixtureAdapter.registeredHtml;
      await tester.tap(find.byTooltip(l10n.refresh));
      await tester.pumpAndSettle();
      expect(find.text('人工智能与校园生活'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('unknown dates retain the original text and all other fields', (
    tester,
  ) async {
    adapter.lecturesHtml = LecturesFixtureAdapter.registeredHtml.replaceAll(
      '2026-11-05&nbsp;&nbsp;19：30',
      '待定',
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('待定'), findsOneWidget);
    expect(find.text('人工智能与校园生活'), findsOneWidget);
    expect(find.textContaining('1970'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English metadata fits a narrow screen with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app(locale: 'en', textScale: 1.5));
    await tester.pumpAndSettle();
    expect(find.text('人工智能与校园生活'), findsOneWidget);
    expect(find.text('2026-11-05 19:30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
