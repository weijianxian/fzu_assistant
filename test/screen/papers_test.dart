import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/feature_access.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/paper/paper_download_sheet.dart';
import 'package:fzu_assistant/screen/toolbox/paper/papers_page.dart';
import 'package:fzu_assistant/service/api/paper_service.dart';
import 'package:fzu_assistant/service/app_themes.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

class _Service extends PaperService {
  _Service(AppSettings settings)
    : super(access: () => settings.papersAccess.value);
  int requests = 0;
  int downloads = 0;
  String? downloadedPath;
  Completer<PaperDirectory>? pending;
  @override
  Future<PaperDirectory> list(String path) async {
    requests++;
    if (pending != null) return pending!.future;
    if (path == '/高等数学') {
      return PaperDirectory(
        path: path,
        entries: const [PaperEntry(name: 'Exam.PDF', isFolder: false)],
      );
    }
    return PaperDirectory(
      path: path,
      entries: const [
        PaperEntry(name: '高等数学', isFolder: true),
        PaperEntry(name: '2025数学.pdf', isFolder: false),
        PaperEntry(name: '2024物理.pdf', isFolder: false),
      ],
    );
  }

  @override
  Future<Uri> download(String filepath) async {
    downloads++;
    downloadedPath = filepath;
    return Uri.parse('https://papers.example.org/exam.pdf');
  }
}

Widget _app(
  AppSettings settings,
  _Service service, {
  Locale locale = const Locale('zh'),
  void Function(RouteSettings)? onRoute,
}) => AppSettingsProvider(
  settings: settings,
  child: AnimatedBuilder(
    animation: settings.interfaceStyle,
    builder: (_, _) => MaterialApp(
      theme: settings.lightTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: PapersPage(service: service),
      onGenerateRoute: (route) {
        onRoute?.call(route);
        if (route.name == AppRoutes.papers) {
          return MaterialPageRoute<void>(
            settings: route,
            builder: (_) => PapersPage(
              path: (route.arguments as PapersArgs).path,
              service: service,
            ),
          );
        }
        return MaterialPageRoute<void>(builder: (_) => const Scaffold());
      },
    ),
  ),
);

void main() {
  testWidgets(
    'style changes preserve directory search without another request',
    (tester) async {
      final settings = AppSettings()..papersAccess.value = FeatureAccess.allow;
      final service = _Service(settings);
      addTearDown(settings.dispose);
      addTearDown(service.close);
      await tester.pumpWidget(_app(settings, service));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '数学');
      await tester.pumpAndSettle();
      for (final style in [
        InterfaceStyle.cards,
        InterfaceStyle.classic,
        InterfaceStyle.cards,
      ]) {
        settings.interfaceStyle.value = style;
        await tester.pumpAndSettle();
        expect(service.requests, 1);
        expect(find.text('2025数学.pdf'), findsOneWidget);
        expect(find.text('2024物理.pdf'), findsNothing);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          '数学',
        );
        expect(
          find.byType(Card),
          style == InterfaceStyle.cards ? findsWidgets : findsNothing,
        );
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('tip and hidden direct routes never initialize a paper query', (
    tester,
  ) async {
    final settings = AppSettings();
    final service = _Service(settings);
    await tester.pumpWidget(_app(settings, service));
    await tester.pumpAndSettle();
    expect(service.requests, 0);
    expect(find.text('第三方服务'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    settings.papersAccess.value = FeatureAccess.hide;
    await tester.pumpAndSettle();
    expect(service.requests, 0);
    expect(find.text('历年卷入口已隐藏'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    settings.dispose();
    service.close();
  });

  testWidgets(
    'allow initializes lazily and revoked in-flight results never appear',
    (tester) async {
      final settings = AppSettings();
      final service = _Service(settings)..pending = Completer<PaperDirectory>();
      await tester.pumpWidget(_app(settings, service));
      await tester.pumpAndSettle();
      settings.papersAccess.value = FeatureAccess.allow;
      await tester.pump();
      expect(service.requests, 1);
      settings.papersAccess.value = FeatureAccess.tip;
      await tester.pumpAndSettle();
      service.pending!.complete(
        const PaperDirectory(
          path: '/',
          entries: [PaperEntry(name: '撤销后旧响应.pdf', isFolder: false)],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('撤销后旧响应.pdf'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      settings.dispose();
      service.close();
    },
  );

  testWidgets('revoking consent clears an already open download dialog', (
    tester,
  ) async {
    final settings = AppSettings()..papersAccess.value = FeatureAccess.allow;
    final service = _Service(settings);
    await tester.pumpWidget(_app(settings, service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025数学.pdf'));
    await tester.pumpAndSettle();
    expect(service.downloads, 1);
    expect(find.byType(PaperDownloadSheet), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    settings.papersAccess.value = FeatureAccess.hide;
    await tester.pumpAndSettle();
    expect(find.text('2025数学.pdf'), findsNothing);
    expect(find.text('复制链接'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    settings.dispose();
    service.close();
  });

  testWidgets('an empty directory has no synthetic list rows', (tester) async {
    final settings = AppSettings()..papersAccess.value = FeatureAccess.allow;
    final service = _Service(settings)..pending = Completer<PaperDirectory>();
    addTearDown(settings.dispose);
    addTearDown(service.close);
    await tester.pumpWidget(_app(settings, service));
    final l10n = AppLocalizations.of(tester.element(find.byType(PapersPage)))!;
    expect(find.text(l10n.papersEmpty), findsNothing);
    service.pending!.complete(const PaperDirectory(path: '/', entries: []));
    await tester.pumpAndSettle();
    expect(find.text(l10n.papersEmpty), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    expect(find.byType(AppListItem), findsNothing);
  });

  for (final (size, locale) in [
    (const Size(360, 740), const Locale('zh')),
    (const Size(1000, 600), const Locale('en')),
  ]) {
    testWidgets(
      'folder rows, search and both back actions at $size in $locale',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final settings = AppSettings()
          ..papersAccess.value = FeatureAccess.allow;
        final service = _Service(settings);
        addTearDown(settings.dispose);
        addTearDown(service.close);
        RouteSettings? navigated;
        await tester.pumpWidget(
          _app(
            settings,
            service,
            locale: locale,
            onRoute: (route) => navigated = route,
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(PapersPage));
        final noResults = WidgetsLocalizations.of(context).noResultsFound;
        final clear = MaterialLocalizations.of(context).clearButtonTooltip;
        final rows = find.byType(AppListItem);
        expect(find.byType(ListTile), findsNWidgets(3));
        expect(tester.widget<AppListItem>(rows.first).index, 0);
        expect(tester.widget<AppListItem>(rows.first).itemCount, 3);
        expect(service.requests, 1);
        expect(find.text('2024物理.pdf'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '数学');
        await tester.pumpAndSettle();
        expect(service.requests, 1);
        expect(tester.widget<AppListItem>(rows.first).itemCount, 2);
        expect(find.text('2024物理.pdf'), findsNothing);
        expect(find.text('2025数学.pdf'), findsOneWidget);
        await tester.tap(find.byType(ListTile).first);
        await tester.pumpAndSettle();
        expect(navigated?.name, AppRoutes.papers);
        expect((navigated?.arguments as PapersArgs).path, '/高等数学');
        expect(find.widgetWithText(AppBar, '高等数学'), findsOneWidget);
        expect(find.byType(ListTile), findsOneWidget);
        expect(tester.widget<AppListItem>(rows).itemCount, 1);
        await tester.enterText(find.byType(TextField), 'absent');
        await tester.pumpAndSettle();
        expect(find.text(noResults), findsOneWidget);
        expect(rows, findsNothing);
        await tester.enterText(find.byType(TextField), ' exam ');
        await tester.pumpAndSettle();
        expect(find.text('Exam.PDF'), findsOneWidget);
        await tester.tap(find.byTooltip(clear));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ListTile).first);
        await tester.pumpAndSettle();
        expect(service.downloadedPath, '/高等数学/Exam.PDF');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(service.requests, 2);
        expect(find.text('数学'), findsOneWidget);
        expect(find.byType(ListTile), findsNWidgets(2));
        await tester.tap(find.text('高等数学'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(service.requests, 3);
        expect(find.text('数学'), findsOneWidget);
        expect(find.byType(ListTile), findsNWidgets(2));
        await tester.tap(find.byTooltip(clear));
        await tester.pumpAndSettle();
        expect(find.byType(ListTile), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
