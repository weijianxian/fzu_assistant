import 'package:material_ui/material_ui.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/api/sso_service.dart';
import 'package:fzu_assistant/common/widget/layout/app_scaffold.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';

Future<void> showLearningSeatGuide(BuildContext context) => showDialog<void>(
  context: context,
  useSafeArea: false,
  builder: (context) => Dialog.fullscreen(
    child: AppScaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: () => Navigator.of(context).pop()),
        title: Text(AppLocalizations.of(context)!.learningSeatGuide),
      ),
      body: AppSafeContent(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 8,
          child: Image.asset(
            'assets/learning_center/seat-guide.jpg',
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.contain,
            semanticLabel: AppLocalizations.of(context)!.learningSeatGuide,
          ),
        ),
      ),
    ),
  ),
);

Future<bool> confirmLearningAction(
  BuildContext context, {
  required String seat,
  required String period,
  required String action,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(seat),
          content: Text(period),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).backButtonTooltip),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

Future<void> showLearningError(BuildContext context, Object error) async {
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  if (error is SsoLoginRequired) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.ssoSessionExpired)));
    await context.pushNamed(AppRoutes.ssoLogin);
    return;
  }
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(userErrorMessage(error, l10n))));
}

class LearningLoginPrompt extends StatelessWidget {
  const LearningLoginPrompt({super.key, required this.onLogin});
  final VoidCallback onLogin;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppSection(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(l10n.ssoLoginDescription),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onLogin,
              icon: const Icon(Icons.login),
              label: Text(l10n.ssoLogin),
            ),
          ],
        ),
      ),
    );
  }
}
