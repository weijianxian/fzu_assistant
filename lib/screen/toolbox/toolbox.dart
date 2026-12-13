import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_router.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/toolbox_destinations.dart';
import 'package:fzu_assistant/screen/toolbox/widgets/toolbox_menu.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

class ToolboxPage extends HookWidget {
  const ToolboxPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final paperAccess = useValueListenable(
      AppSettingsProvider.of(context).papersAccess,
    );
    final destinations = toolboxSections(l10n, paperAccess);
    Widget searchButton(ValueChanged<String> open) => IconButton(
      tooltip: l10n.toolboxSearch,
      icon: const Icon(Icons.search),
      onPressed: () => open(AppRoutes.toolboxSearch),
    );

    if (context.isLandscape) {
      return SplitNavigationPage(
        title: l10n.navToolbox,
        sections: destinations,
        initialRoute: AppRoutes.gpa,
        onGenerateRoute: AppRouter.onGenerateRoute,
        isActive: isActive,
        navigationBackgroundColor: Theme.of(context).scaffoldBackgroundColor,
        navigationActionBuilder: searchButton,
        menuBuilder: (context, selectedRoute, onSelected) => ToolboxMenu(
          sections: destinations,
          selectedRoute: selectedRoute,
          onSelected: onSelected,
        ),
      );
    }

    void open(String route) => context.pushNamed(route);
    return AppScaffold(
      appBar: AppBar(
        title: Text(l10n.navToolbox),
        actions: [searchButton(open)],
      ),
      body: ToolboxMenu(sections: destinations, onSelected: open),
    );
  }
}
