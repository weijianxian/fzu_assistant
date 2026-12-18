import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/widget/layout/app_scaffold.dart';
import 'package:fzu_assistant/common/widget/layout/app_scroll_view.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_form.dart';
import 'package:fzu_assistant/screen/guest/widgets/login_mascot.dart';

class LoginPage extends HookWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final passwordFocus = useFocusNode();
    useListenable(passwordFocus);
    final form = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AppSingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              const SizedBox(height: 40),
              LoginForm(passwordFocusNode: passwordFocus),
            ],
          ),
        ),
      ),
    );

    return AppScaffold(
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
