import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/widget/layout/app_scaffold.dart';
import 'package:fzu_assistant/common/widget/layout/app_scroll_view.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_form.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_mascot.dart';
import 'package:fzu_assistant/service/account_service.dart';
import 'package:fzu_assistant/service/app_themes.dart';

class LoginPage extends HookWidget {
  const LoginPage({
    super.key,
    this.adding = false,
    this.initialAccount,
    this.service,
  });
  final bool adding;
  final String? initialAccount;
  final AccountService? service;

  @override
  Widget build(BuildContext context) {
    final passwordFocus = useFocusNode();
    final formKey = useMemoized(() => GlobalKey());
    final l10n = AppLocalizations.of(context)!;
    useListenable(passwordFocus);
    final form = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AppSingleChildScrollView(
          padding: InterfaceTheme.of(context).style.isCard
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (adding)
                const SizedBox(height: 8)
              else if (!context.isLandscape) ...[
                const SizedBox(height: 60),
                Center(
                  child: Hero(
                    tag: 'app-icon',
                    child: Image.asset(
                      'assets/icon/icon.png',
                      width: 80,
                      height: 80,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
              LoginForm(
                key: formKey,
                passwordFocusNode: passwordFocus,
                adding: adding,
                initialAccount: initialAccount,
                service: service,
              ),
            ],
          ),
        ),
      ),
    );

    return AppScaffold(
      appBar: adding
          ? AppBar(
              title: Text(
                initialAccount == null
                    ? l10n.accountAdd
                    : l10n.accountLoginRequired,
              ),
            )
          : null,
      body: context.isLandscape
          ? Row(
              children: [
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: LoginMascot(eyesClosed: passwordFocus.hasFocus),
                    ),
                  ),
                ),
                const SizedBox(height: 240, child: AppVerticalDivider()),
                Expanded(child: form),
              ],
            )
          : form,
    );
  }
}
