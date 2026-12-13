import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/utility_payment.dart';
import 'package:fzu_assistant/screen/toolbox/utility_payment/utility_payment_page.dart';

Widget _app(Widget child, {Locale locale = const Locale('zh')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

void main() {
  testWidgets(
    'desktop platforms show mobile guidance without unusable campus actions',
    (tester) async {
      await tester.pumpWidget(_app(const UtilityPaymentPage()));
      final guidance = find.textContaining('中国建设银行');
      expect(
        tester.widget<Text>(guidance).data,
        allOf(contains('Android'), contains('iPhone'), contains('宿舍水电')),
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is ListTile && widget.onTap != null,
        ),
        findsNothing,
      );
      expect(find.byType(FilledButton), findsNothing);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.macOS,
    }),
  );

  testWidgets(
    'failed mobile launch offers a copyable campus link and official app download',
    (tester) async {
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? clipboard;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              clipboard = (call.arguments as Map)['text'] as String;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final opened = <Uri>[];
      await tester.pumpWidget(
        _app(
          UtilityPaymentPage(
            launcher: (uri) async {
              opened.add(uri);
              return uri.scheme == 'https';
            },
          ),
          locale: Locale(ios ? 'en' : 'zh'),
        ),
      );
      final l10n = AppLocalizations.of(
        tester.element(find.byType(UtilityPaymentPage)),
      )!;
      await tester.tap(find.text(l10n.utilityCampusQishan));
      // The selected campus keeps an animated progress indicator while the
      // failure dialog awaits user action.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(opened, [UtilityCampus.qishan.paymentUri]);
      expect(
        find.widgetWithText(AlertDialog, l10n.utilityOpenFailed),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(AlertDialog, l10n.utilityCampusQishan),
        findsOneWidget,
      );
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).data,
        UtilityCampus.qishan.paymentUri.toString(),
      );
      await tester.tap(find.widgetWithText(TextButton, l10n.utilityCopyLink));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(clipboard, UtilityCampus.qishan.paymentUri.toString());
      await tester.tap(find.widgetWithText(FilledButton, l10n.utilityInstall));
      await tester.pumpAndSettle();
      expect(opened.last, UtilityPaymentLinks.installationUri(ios: ios));
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
