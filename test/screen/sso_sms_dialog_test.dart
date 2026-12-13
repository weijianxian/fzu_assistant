import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/screen/guest/widgets/sso_sms_dialog.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';
import 'package:fzu_assistant/service/app_themes.dart';

const _qaFont = String.fromEnvironment('FZU_QA_FONT');

Future<void> _openDialog(
  WidgetTester tester, {
  required Future<void> Function() sendSms,
  required ValueChanged<String?> onResult,
  String phone = '13800000000',
  Locale locale = const Locale('zh'),
  double textScale = 1,
  Brightness brightness = Brightness.dark,
  GlobalKey? captureKey,
}) async {
  final theme = buildTheme(const Color(0xff2d667f), brightness: brightness);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: _qaFont.isEmpty
          ? theme
          : theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamily: 'QaFont'),
            ),
      builder: (context, child) => RepaintBoundary(
        key: captureKey,
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final result = await showDialog<String>(
                context: context,
                builder: (_) => SsoSmsDialog(
                  phone: phone,
                  tip: locale.languageCode == 'zh'
                      ? '校外登录需要进行手机验证'
                      : 'Verify your phone when signing in off campus.',
                  sendSms: sendSms,
                ),
              );
              onResult(result);
            },
            child: const Text('Open verification'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open verification'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    if (_qaFont.isEmpty) return;
    final font = FontLoader('QaFont')
      ..addFont(File(_qaFont).readAsBytes().then(ByteData.sublistView));
    await font.load();
  });

  testWidgets('masks the number and controls confirmation and SMS resend', (
    tester,
  ) async {
    final firstSend = Completer<void>();
    var sendCount = 0;
    String? result;
    await _openDialog(
      tester,
      sendSms: () async {
        sendCount++;
        if (sendCount == 1) await firstSend.future;
      },
      onResult: (code) => result = code,
    );

    expect(find.text('验证码将发送至 138****0000'), findsOneWidget);
    expect(find.textContaining('13800000000'), findsNothing);
    final verify = find.widgetWithText(FilledButton, '验证');
    expect(tester.widget<FilledButton>(verify).onPressed, isNull);

    await tester.tap(find.widgetWithText(TextButton, '发送'));
    await tester.pump();
    final sending = find.widgetWithText(TextButton, '发送中');
    expect(tester.widget<TextButton>(sending).onPressed, isNull);
    expect(sendCount, 1);
    firstSend.complete();
    await tester.pumpAndSettle();
    expect(find.text('验证码已发送至 138****0000'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
    final cooldown = find.widgetWithText(TextButton, '120 秒');
    expect(tester.widget<TextButton>(cooldown).onPressed, isNull);
    await tester.pump(const Duration(seconds: 120));
    await tester.tap(find.widgetWithText(TextButton, '重发'));
    await tester.pump();
    expect(sendCount, 2);

    final codeField = find.byType(TextField);
    await tester.enterText(codeField, '123');
    await tester.pump();
    expect(tester.widget<FilledButton>(verify).onPressed, isNull);
    await tester.enterText(codeField, '1a234567');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(result, '123456');
    expect(find.byType(SsoSmsDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rate limit starts a cooldown without marking the SMS sent', (
    tester,
  ) async {
    var sendCount = 0;
    await _openDialog(
      tester,
      sendSms: () async {
        sendCount++;
        if (sendCount == 1) throw const SsoSmsRateLimited();
      },
      onResult: (_) {},
    );

    final send = find.widgetWithText(TextButton, '发送');
    await tester.tap(send);
    await tester.pumpAndSettle();
    final notice = find.text('发送过于频繁，请在倒计时结束后重试');
    expect(notice, findsOneWidget);
    expect(find.text('验证码将发送至 138****0000'), findsOneWidget);
    expect(find.text('验证码已发送至 138****0000'), findsNothing);
    final cooldown = find.widgetWithText(TextButton, '120 秒');
    expect(tester.widget<TextButton>(cooldown).onPressed, isNull);
    await tester.pump(const Duration(seconds: 119));
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '1 秒'))
          .onPressed,
      isNull,
    );
    expect(sendCount, 1);

    await tester.pump(const Duration(seconds: 1));
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(sendCount, 2);
    expect(notice, findsNothing);
    expect(find.text('验证码已发送至 138****0000'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '取消'));
    await tester.pumpAndSettle();
  });

  for (final locale in [const Locale('zh'), const Locale('en')]) {
    testWidgets('SMS dialog stays usable with large text in $locale', (
      tester,
    ) async {
      final isChinese = locale.languageCode == 'zh';
      tester.view.physicalSize = isChinese
          ? const Size(390, 844)
          : const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final captureKey = GlobalKey();
      await _openDialog(
        tester,
        phone: '+8613800000000',
        locale: locale,
        textScale: isChinese ? 1 : 1.4,
        brightness: isChinese ? Brightness.dark : Brightness.light,
        captureKey: captureKey,
        sendSms: () async => throw Exception('Send failed'),
        onResult: (_) {},
      );
      expect(find.textContaining('+86138****0000'), findsOneWidget);
      expect(find.textContaining('13800000000'), findsNothing);

      if (_qaFont.isNotEmpty) {
        await tester.runAsync(() async {
          final boundary =
              captureKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/qa/sso-sms-${locale.languageCode}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(png!.buffer.asUint8List());
          image.dispose();
        });
      }

      final send = find.widgetWithText(TextButton, isChinese ? '发送' : 'Send');
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.textContaining('Send failed'), findsOneWidget);
      expect(tester.widget<TextButton>(send).onPressed, isNotNull);
      await tester.ensureVisible(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
