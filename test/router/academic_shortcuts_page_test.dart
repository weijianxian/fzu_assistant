import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/academic/academic_shortcut_detail_page.dart';
import 'package:fzu_assistant/screen/toolbox/academic/academic_shortcuts_page.dart';
import 'package:fzu_assistant/service/api/academic_readable_service.dart';

void main() {
  test('the readable route accepts only whitelisted shortcut arguments', () {
    for (final args in [
      null,
      'glxk/xqxk/xqxk_cszt.aspx',
      const AcademicReadableArgs(path: '../index.aspx', title: 'test'),
    ]) {
      expect(
        AppRouter.onGenerateRoute(
          RouteSettings(name: AppRoutes.academicReadable, arguments: args),
        ),
        isNull,
      );
    }
  });

  for (final locale in ['zh', 'en']) {
    testWidgets(
      '16 shortcuts open the matching reader and Jiaxi opens natively ($locale)',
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
        final paths = {
          l10n.evalTabXqxk: 'glxk/xqxk/xqxk_cszt.aspx',
          l10n.campusElectiveSelection: 'glxk/xxk/xxk_cszt.aspx',
          l10n.retakeSelection: 'glxk/cxxk/cxxk_cszt.aspx',
          l10n.minorSelection: 'glxk/erzyxk/erzyxk_cszt.aspx',
          l10n.majorTransferApplication: 'glsq/zzysq/zzyapplication.aspx',
          l10n.examDeferralApplication: 'glsq/hksq/hkapplication.aspx',
          l10n.courseExemptionApplication: 'glsq/mxsq/mxapplication.aspx',
          l10n.minorApplication: 'glsq/fxsq/fxapplication.aspx',
          l10n.classroomApplication: 'glsq/jssq/classroomapplication.aspx',
          l10n.creditRecognition: 'glsq/xftd/xftd_cszt.aspx',
          l10n.majorAllocation: 'glsq/majordistribution/major_cszt.aspx',
          l10n.electiveCreditConversion: 'glsq/xxzcy/xxzcy_cszt.aspx',
          l10n.replaceStudentCard: 'xszfk/xsz_bk.aspx',
          l10n.replaceSupplementaryCard: 'xszfk/xsz_bfk.aspx',
          l10n.changeTravelRoute: 'xszfk/xsz_gg.aspx',
          l10n.graduationProject: 'bylw/bylw_list.aspx',
        };
        expect(paths.values.toSet(), AcademicReadableService.allowedPaths);
        for (final entry in paths.entries) {
          final tile = find.widgetWithText(ListTile, entry.key);
          await tester.scrollUntilVisible(tile, 180);
          await tester.tap(tile);
          await tester.pumpAndSettle();
          expect(openedRoute!.name, AppRoutes.academicReadable);
          expect(args!.path, entry.value);
          expect(args!.title, entry.key);
          final route = AppRouter.onGenerateRoute(openedRoute!)!;
          final page = (route as MaterialPageRoute<void>).builder(context);
          expect((page as AcademicShortcutDetailPage).args, same(args));
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await tester.pumpAndSettle();
        }
        await tester.scrollUntilVisible(find.text(l10n.jiaxiLectures), 250);
        await tester.tap(find.text(l10n.jiaxiLectures));
        await tester.pumpAndSettle();
        expect(openedRoute!.name, AppRoutes.lectures);
        expect(openedRoute!.arguments, isNull);
        expect(args, isNull);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        final special = find.text(l10n.specialSupplementarySelection);
        await tester.scrollUntilVisible(special, -180);
        await tester.tap(special);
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
        expect(tester.takeException(), isNull);
      },
    );
  }
}
