import 'package:fzu_assistant/common/widget/layout/app_scroll_view.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/common/widget/input/password_field.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/screen/guest/widgets/sso_sms_dialog.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/common/widget/layout/app_scaffold.dart';

class SsoLoginPage extends HookWidget {
  const SsoLoginPage({super.key, this.loadStudyToken = true});
  final bool loadStudyToken;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final account = useTextEditingController();
    final password = useTextEditingController();
    final busy = useState(false);
    final error = useState<String?>(null);
    useEffect(() {
      AuthStorage().loadCredentials().then((credentials) {
        if (context.mounted && account.text.isEmpty) {
          account.text = credentials?.username ?? '';
        }
      });
      return null;
    }, const []);

    Future<void> login() async {
      if (busy.value) return;
      busy.value = true;
      error.value = null;
      try {
        await SsoService.instance.login(
          account.text,
          password.text,
          loadStudyToken: loadStudyToken,
          onSmsRequired: (phone, tip, sendSms) async {
            if (!context.mounted) return null;
            return showDialog<String>(
              context: context,
              barrierDismissible: false,
              builder: (_) =>
                  SsoSmsDialog(phone: phone, tip: tip, sendSms: sendSms),
            );
          },
        );
        if (context.mounted) Navigator.of(context).pop(true);
      } catch (e) {
        if (context.mounted) error.value = userErrorMessage(e, l10n);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    return PopScope(
      canPop: !busy.value,
      child: AppScaffold(
        appBar: AppBar(title: Text(l10n.accountSso)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                AppSection(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.ssoLoginDescription),
                        const SizedBox(height: 24),
                        TextField(
                          controller: account,
                          enabled: !busy.value,
                          autofillHints: const [AutofillHints.username],
                          decoration: InputDecoration(
                            labelText: l10n.studentId,
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 16),
                        PasswordField(
                          controller: password,
                          enabled: !busy.value,
                          onSubmitted: (_) => login(),
                        ),
                        if (error.value != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                error.value!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: busy.value ? null : login,
                          child: busy.value
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l10n.login),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
