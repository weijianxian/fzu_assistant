import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/my/profile_page.dart';

class MyPage extends HookWidget {
  const MyPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final destinations = [
      NavigationPaneDestination(
        icon: Icons.calendar_month_outlined,
        title: l10n.calendar,
        route: AppRoutes.calendar,
      ),
      NavigationPaneDestination(
        icon: Icons.settings_outlined,
        title: l10n.settings,
        route: AppRoutes.settings,
      ),
      NavigationPaneDestination(
        icon: Icons.manage_accounts_outlined,
        title: l10n.accountManagement,
        route: AppRoutes.accountManagement,
      ),
      NavigationPaneDestination(
        icon: Icons.info_outline,
        title: l10n.about,
        route: AppRoutes.about,
      ),
    ];

    if (context.isLandscape) {
      return SplitNavigationPage(
        title: l10n.navMy,
        sections: [NavigationPaneSection(destinations: destinations)],
        initialRoute: AppRoutes.calendar,
        onGenerateRoute: AppRouter.onGenerateRoute,
        isActive: isActive,
        menuBuilder: (context, selectedRoute, onSelected) => ProfilePage(
          showAppBar: false,
          footer: Column(
            children: [
              const AppDivider(),
              AppSection.list(
                children: [
                  for (final destination in destinations)
                    ListTile(
                      selected: selectedRoute == destination.route,
                      selectedTileColor: Theme.of(context)
                          .colorScheme
                          .secondaryContainer,
                      selectedColor: Theme.of(context)
                          .colorScheme
                          .onSecondaryContainer,
                      leading: Icon(destination.icon),
                      title: Text(destination.title),
                      onTap: () => onSelected(destination.route),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return AppScaffold(
      appBar: AppBar(title: Text(l10n.navMy)),
      body: ProfilePage(
        showAppBar: false,
        footer: Column(
          children: [
            const AppDivider(),
            AppSection.list(
              children: [
                for (final destination in destinations)
                  ChevronListTile(
                    leading: Icon(destination.icon),
                    title: Text(destination.title),
                    onTap: () => context.pushNamed(destination.route),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
