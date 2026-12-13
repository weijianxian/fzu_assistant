import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/constants/breakpoints.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/account_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

class AccountManagementPage extends HookWidget {
  const AccountManagementPage({super.key, this.service});
  final AccountService? service;

  @override
  Widget build(BuildContext context) {
    final api = service ?? AccountService.instance;
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final status = useAsyncData(api.loadStatus);
    final busy = useState(false);

    Future<void> logout(bool academic) async {
      if (busy.value) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(academic ? l10n.accountAcademicLogout : l10n.ssoLogout),
          content: Text(
            academic
                ? l10n.accountAcademicLogoutDescription
                : l10n.ssoLogoutDescription,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.learningCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.logout),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      busy.value = true;
      final root = Navigator.of(context, rootNavigator: true);
      final settings = context
          .getInheritedWidgetOfExactType<AppSettingsProvider>()
          ?.settings;
      try {
        if (academic) {
          await api.logoutAcademic();
          await settings?.bindAcademicAccount(null);
          if (root.mounted) root.context.replaceAllNamed(AppRoutes.login);
        } else {
          await api.logoutSso();
          if (context.mounted) await status.refresh();
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(userErrorMessage(e, l10n))));
          await status.refresh();
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Widget sessionTile({
      required IconData icon,
      required String title,
      required String? detail,
      required String logoutLabel,
      required VoidCallback onLogout,
    }) => LayoutBuilder(
      builder: (context, constraints) {
        final enabled = !busy.value && detail != null;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        return ListTile(
          leading: constraints.maxWidth >= kAccountIconMinWidth * scale
              ? Icon(icon)
              : null,
          title: Text(title),
          subtitle: Text(detail ?? l10n.accountSignedOut),
          trailing: constraints.maxWidth < kAccountTextActionMinWidth * scale
              ? IconButton(
                  tooltip: logoutLabel,
                  color: colors.error,
                  onPressed: enabled ? onLogout : null,
                  icon: const Icon(Icons.logout),
                )
              : TextButton(
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  onPressed: enabled ? onLogout : null,
                  child: Text(l10n.logout, semanticsLabel: logoutLabel),
                ),
        );
      },
    );

    return PopScope(
      canPop: !busy.value,
      child: AppScaffold(
        appBar: AppBar(title: Text(l10n.accountManagement)),
        body: status.loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async {
                  if (!busy.value) await status.refresh();
                },
                child: AppListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    AppSection.list(
                      children: [
                        if (status.error != null)
                          ListTile(
                            title: Text(status.error!),
                            trailing: TextButton(
                              onPressed: status.refresh,
                              child: Text(l10n.retry),
                            ),
                          ),
                        sessionTile(
                          icon: Icons.school_outlined,
                          title: l10n.accountAcademic,
                          detail: status.data?.academicAccount,
                          logoutLabel: l10n.accountAcademicLogout,
                          onLogout: () => logout(true),
                        ),
                        sessionTile(
                          icon: Icons.account_circle_outlined,
                          title: l10n.accountSso,
                          detail: status.data?.ssoSignedIn == true
                              ? l10n.accountSsoDescription
                              : null,
                          logoutLabel: l10n.ssoLogout,
                          onLogout: () => logout(false),
                        ),
                      ],
                    ),
                    if (status.data != null) ...[
                      const AppDivider(),
                      SavedAccounts(
                        service: api,
                        current: status.data!.academicAccount,
                        busy: busy,
                        manage: true,
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
