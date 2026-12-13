import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';

class SsoSmsDialog extends HookWidget {
  const SsoSmsDialog({
    super.key,
    required this.phone,
    required this.tip,
    required this.sendSms,
  });

  final String phone;
  final String tip;
  final Future<void> Function() sendSms;

  static const _codeLength = 6;
  static final _mobileNumber = RegExp(
    r'\b((?:86[ -]?)?1[0-9]{2}[ -]?)[0-9]{4}([ -]?[0-9]{4})\b',
  );

  static String _maskPhone(String text) => text.replaceAllMapped(
    _mobileNumber,
    (match) => '${match[1]}****${match[2]}',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final code = useTextEditingController();
    final codeFocus = useFocusNode();
    useListenable(code);
    final sending = useState(false);
    final sent = useState(false);
    final secondsLeft = useState(0);
    final sendError = useState<String?>(null);
    final resendTimer = useRef<Timer?>(null);
    useEffect(
      () =>
          () => resendTimer.value?.cancel(),
      const [],
    );

    final canVerify = !sending.value && code.text.length == _codeLength;
    final canSend = !sending.value && secondsLeft.value == 0;
    final maskedPhone = _maskPhone(phone.trim());
    final verificationTip = _maskPhone(tip.trim());
    final sendLabel = switch ((sending.value, secondsLeft.value, sent.value)) {
      (true, _, _) => l10n.ssoSmsSending,
      (_, final seconds, _) when seconds > 0 => l10n.ssoSmsResendIn(seconds),
      (_, _, true) => l10n.ssoResendSms,
      _ => l10n.ssoSendSms,
    };

    void verify() {
      if (!sending.value && code.text.length == _codeLength) {
        Navigator.of(context).pop(code.text);
      }
    }

    void startCooldown() {
      final duration = SsoSmsRateLimited.retryAfter.inSeconds;
      secondsLeft.value = duration;
      resendTimer.value = Timer.periodic(const Duration(seconds: 1), (timer) {
        final remaining = duration - timer.tick;
        secondsLeft.value = remaining > 0 ? remaining : 0;
        if (remaining <= 0) timer.cancel();
      });
    }

    Future<void> send() async {
      if (sending.value || secondsLeft.value > 0) return;
      sending.value = true;
      sendError.value = null;
      try {
        await sendSms();
        if (!context.mounted) return;
        sent.value = true;
        startCooldown();
        codeFocus.requestFocus();
      } on SsoSmsRateLimited {
        if (!context.mounted) return;
        sendError.value = l10n.ssoSmsRateLimited;
        startCooldown();
      } catch (error) {
        if (context.mounted) {
          sendError.value = _maskPhone(userErrorMessage(error, l10n));
        }
      } finally {
        if (context.mounted) sending.value = false;
      }
    }

    return AlertDialog(
      title: Text(l10n.ssoSmsVerification),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (verificationTip.isNotEmpty) ...[
            Text(
              verificationTip,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Semantics(
            liveRegion: true,
            child: Text(
              sent.value
                  ? l10n.ssoSmsSentTo(maskedPhone)
                  : l10n.ssoSmsRecipient(maskedPhone),
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: code,
            focusNode: codeFocus,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_codeLength),
            ],
            onSubmitted: (_) => verify(),
            decoration: InputDecoration(
              labelText: l10n.ssoSmsCode,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              suffixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: TextButton(
                  onPressed: canSend ? send : null,
                  child: Text(sendLabel, maxLines: 1),
                ),
              ),
            ),
          ),
          if (sendError.value case final message?) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: sending.value ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.learningCancel),
        ),
        FilledButton(
          onPressed: canVerify ? verify : null,
          child: Text(l10n.ssoVerifySms),
        ),
      ],
    );
  }
}
