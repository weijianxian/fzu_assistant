import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/common/widget/input/password_field.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:fzu_assistant/common/widget/selection/saved_accounts.dart';
import 'package:fzu_assistant/constants/breakpoints.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/account_service.dart';
import 'package:fzu_assistant/service/app_themes.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

/// Shared academic login form for the login page and the last guide step.
class LoginForm extends HookWidget {
  const LoginForm({
    super.key,
    this.passwordFocusNode,
    this.onAuthenticated,
    this.adding = false,
    this.initialAccount,
    this.service,
  });

  final FocusNode? passwordFocusNode;
  final VoidCallback? onAuthenticated;
  final bool adding;
  final String? initialAccount;
  final AccountService? service;

  @override
  Widget build(BuildContext context) {
    final accounts = service ?? AccountService.instance;
    final candidate = useMemoized(accounts.createLoginClient, [accounts]);
    final usernameController = useTextEditingController(text: initialAccount);
    final passwordController = useTextEditingController();
    final ownPasswordFocus = useFocusNode();
    final passwordFocus = passwordFocusNode ?? ownPasswordFocus;
    final captchaController = useTextEditingController();
    final isLoading = useState(false);
    final submitting = useRef(false);
    final errorMessage = useState<String?>(null);
    final captchaFailed = useState(false);
    final captchaImage = useState<Uint8List?>(null);
    final fetching = useRef(false);
    final filledFor = useRef<String?>(null);
    final l10n = AppLocalizations.of(context)!;

    Future<void> refreshCaptcha() async {
      if (fetching.value) return;
      fetching.value = true;
      captchaImage.value = null;
      captchaController.clear();
      try {
        final (image, solution) = await candidate.getCaptchaWithSolution();
        final codec = await ui.instantiateImageCodec(image);
        codec.dispose();
        if (!context.mounted) return;
        captchaFailed.value = false;
        captchaImage.value = image;
        captchaController.text = solution?.toString() ?? '';
      } catch (_) {
        if (context.mounted) captchaFailed.value = true;
      } finally {
        fetching.value = false;
      }
    }

    Future<void> fillSavedAccount() async {
      try {
        final creds = await accounts.auth.loadCredentials();
        if (!context.mounted ||
            creds == null ||
            usernameController.text.isNotEmpty ||
            passwordController.text.isNotEmpty) {
          return;
        }
        filledFor.value = creds.username;
        usernameController.text = creds.username;
        passwordController.text = creds.password;
      } catch (_) {
        // 手动登录仍可用，提交时再次检查本机存储。
      }
    }

    useEffect(() {
      if (!adding && initialAccount == null) fillSavedAccount();
      refreshCaptcha();
      return () => candidate.dio.close(force: true);
    }, [candidate]);

    Future<void> handleLogin() async {
      if (isLoading.value) return;
      final username = initialAccount ?? usernameController.text.trim();
      final password = passwordController.text.trim();
      final captcha = captchaController.text.trim();
      if (username.isEmpty || password.isEmpty || captcha.isEmpty) {
        errorMessage.value = l10n.loginValidationError;
        return;
      }

      submitting.value = true;
      isLoading.value = true;
      errorMessage.value = null;
      final root = Navigator.of(context, rootNavigator: true);
      final settings = context
          .getInheritedWidgetOfExactType<AppSettingsProvider>()
          ?.settings;
      try {
        await accounts.login(
          candidate,
          username: username,
          password: password,
          captcha: captcha,
          adding: adding,
        );
        await settings?.bindAcademicAccount(username);
        if (onAuthenticated case final callback? when context.mounted) {
          callback();
        } else if (root.mounted) {
          root.context.replaceAllNamed(AppRoutes.home);
        }
      } catch (e) {
        if (!context.mounted) return;
        errorMessage.value = userErrorMessage(e, l10n);
        await refreshCaptcha();
      } finally {
        if (context.mounted) {
          submitting.value = false;
          isLoading.value = false;
        }
      }
    }

    final captcha = TextField(
      enabled: !isLoading.value,
      controller: captchaController,
      decoration: InputDecoration(
        labelText: l10n.captcha,
        prefixIcon: const Icon(Icons.verified_outlined),
      ),
    );
    final refresh = InkWell(
      onTap: isLoading.value ? null : refreshCaptcha,
      child: Semantics(
        button: true,
        label: captchaImage.value == null
            ? l10n.getCaptcha
            : l10n.refreshCaptcha,
        excludeSemantics: true,
        child: Container(
          width: 120,
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: captchaImage.value != null
              ? Image.memory(
                  captchaImage.value!,
                  fit: BoxFit.contain,
                  height: 48,
                )
              : Center(
                  child: Text(
                    l10n.getCaptcha,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
        ),
      ),
    );
    final error = captchaFailed.value
        ? l10n.captchaFetchFailed
        : errorMessage.value;
    final form = AppSection(
      child: Padding(
        padding: InterfaceTheme.of(context).style.isCard
            ? const EdgeInsets.all(16)
            : EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: usernameController,
              readOnly: initialAccount != null,
              enabled: !isLoading.value,
              onChanged: (value) {
                if (filledFor.value != null && filledFor.value != value) {
                  passwordController.clear();
                  filledFor.value = null;
                }
              },
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.studentId,
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            PasswordField(
              enabled: !isLoading.value,
              controller: passwordController,
              focusNode: passwordFocus,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                if (constraints.maxWidth < kLoginCaptchaRowMinWidth * scale) {
                  return Column(
                    children: [captcha, const SizedBox(height: 8), refresh],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: captcha),
                    const SizedBox(width: 12),
                    refresh,
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FilledButton(
                onPressed: isLoading.value ? null : handleLogin,
                child: submitting.value
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        adding
                            ? l10n.accountSignInAndSwitch
                            : onAuthenticated == null
                            ? l10n.welcomeLoginTitle
                            : l10n.login,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
    return PopScope(
      canPop: !isLoading.value,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!adding && onAuthenticated == null)
            SavedAccounts(service: accounts, busy: isLoading),
          form,
        ],
      ),
    );
  }
}
