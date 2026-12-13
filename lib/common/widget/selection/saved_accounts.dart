import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/common/widget/layout/app_expansion_tile.dart';
import 'package:fzu_assistant/common/widget/layout/app_section.dart';
import 'package:fzu_assistant/constants/breakpoints.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/account_service.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

/// 登录页与账号管理共用已保存账号入口，只有管理页提供添加和移除。
class SavedAccounts extends HookWidget {
  const SavedAccounts({
    super.key,
    required this.service,
    required this.busy,
    this.current,
    this.manage = false,
  });

  final AccountService service;
  final ValueNotifier<bool> busy;
  final String? current;
  final bool manage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final accounts = useAsyncData(service.savedAccounts);
    final pending = useState<String?>(null);
    final disabled = useValueListenable(busy);
    final others = (accounts.data ?? const <String>[])
        .where((name) => name != current)
        .toList();
    if (accounts.loading) return const SizedBox.shrink();

    Future<void> switchTo(String name) async {
      if (busy.value) return;
      final root = Navigator.of(context, rootNavigator: true);
      final settings = context
          .getInheritedWidgetOfExactType<AppSettingsProvider>()
          ?.settings;
      busy.value = true;
      pending.value = name;
      try {
        final success = await service.switchTo(name);
        if (!root.mounted) return;
        if (!success) {
          if (context.mounted) {
            context.pushNamed(
              AppRoutes.addAccount,
              arguments: name,
              rootNavigator: true,
            );
          }
          return;
        }
        await settings?.bindAcademicAccount(name);
        if (root.mounted) root.context.replaceAllNamed(AppRoutes.home);
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(userErrorMessage(error, l10n))),
          );
        }
      } finally {
        if (context.mounted) {
          busy.value = false;
          pending.value = null;
        }
      }
    }

    Future<void> remove(String name) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(l10n.accountRemove),
          content: Text(l10n.accountRemoveDescription(name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(l10n.learningCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(l10n.accountRemove),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted || busy.value) return;
      busy.value = true;
      try {
        await service.removeAccount(name);
        if (context.mounted) await accounts.refresh();
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(userErrorMessage(error, l10n))),
          );
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Widget accountTile({
      required String title,
      required IconData icon,
      required VoidCallback onTap,
      bool switching = false,
      Widget? trailing,
    }) => LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final compact = constraints.maxWidth < kAccountIconMinWidth * scale;
        final leading = switching
            ? SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  semanticsLabel: l10n.accountSwitching,
                ),
              )
            : Icon(icon);
        return ListTile(
          leading: compact ? null : leading,
          title: Text(title),
          enabled: !disabled,
          onTap: onTap,
          trailing: compact && switching ? leading : trailing,
        );
      },
    );

    final items = [
      if (accounts.error != null)
        ListTile(
          title: Text(l10n.accountListFailed),
          trailing: TextButton(
            onPressed: accounts.refresh,
            child: Text(l10n.retry),
          ),
        ),
      for (final name in others)
        accountTile(
          title: name,
          icon: Icons.switch_account_outlined,
          switching: pending.value == name,
          onTap: () => switchTo(name),
          trailing: manage
              ? IconButton(
                  tooltip: l10n.accountRemoveLabel(name),
                  onPressed: disabled ? null : () => remove(name),
                  icon: const Icon(Icons.person_remove_outlined),
                )
              : const Icon(Icons.chevron_right),
        ),
      if (manage)
        accountTile(
          icon: Icons.person_add_alt_outlined,
          title: l10n.accountAdd,
          onTap: () =>
              context.pushNamed(AppRoutes.addAccount, rootNavigator: true),
        ),
    ];
    if (!manage && context.isLandscape && others.isNotEmpty) {
      return AppSection(
        child: AppExpansionTile(
          title: Text(l10n.accountSaved),
          leading: const Icon(Icons.switch_account_outlined),
          children: items,
        ),
      );
    }
    return AppSection.list(
      title: others.isNotEmpty
          ? (manage ? l10n.accountSwitch : l10n.accountSaved)
          : null,
      children: items,
    );
  }
}
