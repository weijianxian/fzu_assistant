import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/settings/widgets/platform_settings_section.dart';

class SettingsPage extends HookWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final showPlatform = PlatformSettingsSection.supported;
    return AppScaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: AppListView(
        children: [
          SettingsSection.list(
            title: showPlatform ? l10n.settingsAppSection : null,
            children: [
              ChevronListTile(
                leading: const Icon(Icons.home_outlined),
                title: Text(l10n.homeSettings),
                subtitle: Text(l10n.homeSettingsSubtitle),
                onTap: () => context.pushNamed(AppRoutes.homeSettings),
              ),
              ChevronListTile(
                leading: const Icon(Icons.tune),
                title: Text(l10n.generalSettings),
                subtitle: Text(l10n.generalSettingsSubtitle),
                onTap: () => context.pushNamed(AppRoutes.generalSettings),
              ),
              ChevronListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(l10n.themeSettings),
                subtitle: Text(l10n.themeSettingsSubtitle),
                onTap: () => context.pushNamed(AppRoutes.themeSettings),
              ),
              ChevronListTile(
                leading: const Icon(Icons.settings_ethernet),
                title: Text(l10n.advancedSettings),
                subtitle: Text(l10n.advancedSettingsSubtitle),
                onTap: () => context.pushNamed(AppRoutes.advancedSettings),
              ),
              ChevronListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: Text(l10n.thirdPartyServices),
                subtitle: Text(l10n.thirdPartyDescription),
                onTap: () => context.pushNamed(AppRoutes.thirdPartySettings),
              ),
              ChevronListTile(
                leading: const Icon(Icons.sync),
                title: Text(l10n.webdavSync),
                subtitle: Text(l10n.webdavDescription),
                onTap: () => context.pushNamed(AppRoutes.webDavSettings),
              ),
            ],
          ),
          if (showPlatform) ...[
            const SettingsDivider(),
            const PlatformSettingsSection(),
          ],
        ],
      ),
    );
  }
}
