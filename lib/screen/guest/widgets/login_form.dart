import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widget/input/password_field.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/auth_storage.dart';
import 'package:fzu_assistant/service/app_themes.dart';

/// Shared academic login form for the login page and the last guide step.
class LoginForm extends HookWidget {
  const LoginForm({super.key, this.passwordFocusNode, this.onAuthenticated});

  final FocusNode? passwordFocusNode;
  final VoidCallback? onAuthenticated;

  @override
  Widget build(BuildContext context) {
    final usernameController = useTextEditingController();
    final passwordController = useTextEditingController();
    final ownPasswordFocus = useFocusNode();
    final passwordFocus = passwordFocusNode ?? ownPasswordFocus;
    final captchaController = useTextEditingController();
    final isLoading = useState(false);
    final errorMessage = useState<String?>(null);
    final captchaImage = useState<Uint8List?>(null);
    final l10n = AppLocalizations.of(context)!;

    Future<void> refreshCaptcha() async {
      try {
        final (image, solution) = await ApiClient.instance
            .getCaptchaWithSolution();
        final codec = await ui.instantiateImageCodec(image);
        codec.dispose();
        if (!context.mounted) return;
        captchaImage.value = image;
        if (solution != null) captchaController.text = solution.toString();
      } catch (e) {
        if (!context.mounted) return;
        errorMessage.value = AppLocalizations.of(context)!
            .captchaFetchFailed(e.toString());
      }
    }

    useEffect(() {
      AuthStorage().loadCredentials().then((creds) {
        if (!context.mounted) return;
        if (creds != null) {
          usernameController.text = creds.username;
          passwordController.text = creds.password;
        }
      });
      refreshCaptcha();
      return null;
    }, []);

    Future<void> handleLogin() async {
      final username = usernameController.text.trim();
      final password = passwordController.text.trim();
      final captcha = captchaController.text.trim();
      if (username.isEmpty || password.isEmpty || captcha.isEmpty) {
        errorMessage.value = AppLocalizations.of(context)!.loginValidationError;
        return;
      }

      isLoading.value = true;
      errorMessage.value = null;
      void goHome() {
        if (onAuthenticated case final callback?) {
          callback();
        } else {
          context.pushReplacementNamed(AppRoutes.home);
        }
      }

      try {
        await ApiClient.instance.login(username, password, captcha);
        await AuthStorage().saveCredentials(username, password);
        if (!context.mounted) return;
        goHome();
      } catch (e) {
        if (!context.mounted) return;
        errorMessage.value = e.toString().replaceFirst('Exception: ', '');
        if (await ApiClient.instance.restoreCachedSession(username: username)) {
          if (!context.mounted) return;
          goHome();
          return;
        }
        if (!context.mounted) return;
        await refreshCaptcha();
      } finally {
        if (context.mounted) isLoading.value = false;
      }
    }

    return AppSurface(
      child: Padding(
        padding: InterfaceTheme.of(context).style.isCard
            ? const EdgeInsets.all(16)
            : EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: usernameController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.studentId,
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: passwordController,
              focusNode: passwordFocus,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: captchaController,
                    decoration: InputDecoration(
                      labelText: l10n.captcha,
                      prefixIcon: const Icon(Icons.verified_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: refreshCaptcha,
                  child: Container(
                    width: 120,
                    height: 35,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: captchaImage.value != null
                        ? Image.memory(captchaImage.value!, fit: BoxFit.fill)
                        : Center(
                            child: Text(
                              l10n.getCaptcha,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (errorMessage.value != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  errorMessage.value!,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                ),
              ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: isLoading.value ? null : handleLogin,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isLoading.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(l10n.login, style: const TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
