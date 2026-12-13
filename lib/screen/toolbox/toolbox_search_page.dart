import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/campus_service.dart';
import 'package:fzu_assistant/model/feature_access.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/academic/academic_shortcuts_page.dart';
import 'package:fzu_assistant/screen/toolbox/campus_services/campus_services_page.dart';
import 'package:fzu_assistant/screen/toolbox/toolbox_destinations.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';

class _SearchEntry {
  _SearchEntry(
    this.title,
    this.icon,
    this.destination, {
    Iterable<String> aliases = const [],
    this.primary = false,
  }) : _keywords = [title, ...aliases].join(' ').toLowerCase();

  final String title;
  final IconData icon;
  final RouteSettings destination;
  final String _keywords;
  final bool primary;

  bool matches(List<String> words) {
    if (words.isEmpty) return primary;
    return words.every(_keywords.contains);
  }
}

List<_SearchEntry> _entries(AppLocalizations l10n, FeatureAccess papers) {
  final sections = toolboxSections(l10n, papers);
  final tools = [
    for (final section in sections)
      for (final tool in section.destinations) tool,
  ];
  final primaryRoutes = tools.map((tool) => tool.route).toSet();
  // 按路由和教务路径关联翻译，当前语言的入口决定可见性与跳转参数。
  final names = <String, Set<String>>{};
  final translations = AppLocalizations.supportedLocales
      .map(lookupAppLocalizations)
      .toList();
  for (final language in translations) {
    for (final section in toolboxSections(language, papers)) {
      for (final tool in section.destinations) {
        (names[tool.route] ??= {}).addAll([tool.title, ?tool.menuTitle]);
      }
    }
    for (final section in academicShortcutSections(language)) {
      for (final (title, path) in section.$2) {
        (names[path] ??= {}).add(title);
      }
    }
  }
  return [
    for (final tool in tools)
      _SearchEntry(
        tool.title,
        tool.icon,
        RouteSettings(name: tool.route),
        primary: true,
        aliases: [
          ...?names[tool.route],
          switch (tool.route) {
            AppRoutes.academicChanges => '调课 课表变更 出分 schedule changes',
            AppRoutes.notice => 'office notices',
            AppRoutes.unifiedExam => '四六级 四级 六级 CET4 CET6 CET-4 CET-6',
            AppRoutes.learningCenter => '预约座位 自习室 seat booking',
            AppRoutes.papers => '历年试卷 真题 past exams',
            AppRoutes.lectures => '讲座学分 嘉锡讲座 lecture credits',
            AppRoutes.utilityPayment =>
              '电费 水费 充电费 electricity water bill utility bills',
            AppRoutes.evaluation =>
              '一键评议 评教 教师评议 教师评价 teacher evaluation one-key evaluation',
            _ => '',
          },
        ],
      ),
    _SearchEntry(
      l10n.textbookEvaluation,
      Icons.menu_book_outlined,
      const RouteSettings(name: AppRoutes.textbookEvaluation),
      aliases: [
        for (final language in translations) language.textbookEvaluation,
        '教材评价 课本评议 课本评价 textbook feedback',
      ],
    ),
    for (final service in CampusService.values)
      _SearchEntry(
        service.title(l10n),
        service.icon,
        RouteSettings(
          name: AppRoutes.webview,
          arguments: service.webViewArgs(l10n),
        ),
        aliases: [
          for (final language in translations) ...[
            service.title(language),
            service.description(language),
          ],
          switch (service) {
            CampusService.dormRepair => '宿舍报修 宿舍维修 dorm repair',
            CampusService.networkRepair => '网络报修 网络维修 network repair',
            CampusService.libraryReservation => '图书馆座位 图书馆占座 library seat',
            _ => '',
          },
        ],
      ),
    for (final section in academicShortcutSections(l10n))
      for (final shortcut in section.$2)
        if (!primaryRoutes.contains(shortcut.destination.name))
          _SearchEntry(
            shortcut.$1,
            Icons.school_outlined,
            shortcut.destination,
            aliases: names[shortcut.$2] ?? const [],
          ),
  ];
}

class ToolboxSearchPage extends HookWidget {
  const ToolboxSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final papers = useValueListenable(
      AppSettingsProvider.of(context).papersAccess,
    );
    final entries = useMemoized(() => _entries(l10n, papers), [l10n, papers]);
    final controller = useTextEditingController();
    final query = useListenable(controller).text.trim().toLowerCase();
    final words = query.isEmpty ? <String>[] : query.split(RegExp(r'\s+'));
    final results = entries.where((entry) => entry.matches(words)).toList();
    final focus = useFocusNode();

    return AppScaffold(
      appBar: AppBar(
        title: TextField(
          controller: controller,
          focusNode: focus,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.toolboxSearch,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .clearButtonTooltip,
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      controller.clear();
                      focus.requestFocus();
                    },
                  ),
          ),
        ),
      ),
      body: results.isEmpty
          ? Center(child: Text(l10n.toolboxSearchEmpty))
          : AppListView.grouped(
              key: ValueKey(query),
              itemCount: results.length,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemBuilder: (context, index) {
                final entry = results[index];
                return ListTile(
                  leading: Icon(entry.icon),
                  title: Text(entry.title),
                  trailing: Icon(
                    entry.destination.name == AppRoutes.webview
                        ? Icons.open_in_new
                        : Icons.chevron_right,
                  ),
                  onTap: () {
                    focus.unfocus();
                    context.pushNamed(
                      entry.destination.name!,
                      arguments: entry.destination.arguments,
                    );
                  },
                );
              },
            ),
    );
  }
}
