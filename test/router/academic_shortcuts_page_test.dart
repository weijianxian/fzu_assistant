import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/academic/academic_shortcuts_page.dart';

void main() {
  for (final locale in ['zh', 'en']) {
    testWidgets(
      'academic shortcuts open readable, WebView and lecture routes ($locale)',
      (tester) async {
        AcademicReadableArgs? args;
        RouteSettings? openedRoute;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AcademicShortcutsPage(),
            onGenerateRoute: (settings) {
              openedRoute = settings;
              args = settings.name == AppRoutes.academicReadable
                  ? settings.arguments as AcademicReadableArgs
                  : null;
              return MaterialPageRoute<void>(
                builder: (_) =>
                    const Scaffold(body: Text('destination-placeholder')),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(AcademicShortcutsPage));
        final l10n = AppLocalizations.of(context)!;
        await tester.tap(find.text(l10n.evalTabXqxk));
        await tester.pumpAndSettle();
        expect(openedRoute!.name, AppRoutes.academicReadable);
        expect(args!.path, 'glxk/xqxk/xqxk_cszt.aspx');
        expect(args!.title, l10n.evalTabXqxk);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l10n.specialSupplementarySelection),
          150,
        );
        await tester.tap(find.text(l10n.specialSupplementarySelection));
        await tester.pumpAndSettle();
        expect(openedRoute!.name, AppRoutes.webview);
        final webView = openedRoute!.arguments as WebViewArgs;
        expect(
          webView.url,
          'https://jwcjwxt2.fzu.edu.cn:81/student/glxk/bxk/bxk_cszt.aspx',
        );
        expect(webView.title, l10n.specialSupplementarySelection);
        expect(webView.injectCookies, isTrue);
        expect(webView.injectSsoCookies, isFalse);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l10n.jiaxiLectures).hitTestable(),
          250,
        );
        await tester.tap(find.text(l10n.jiaxiLectures));
        await tester.pumpAndSettle();
        expect(openedRoute!.name, AppRoutes.lectures);
        expect(openedRoute!.arguments, isNull);
        expect(args, isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
