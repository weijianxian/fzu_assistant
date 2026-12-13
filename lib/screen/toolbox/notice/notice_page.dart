import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/notice.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';

class NoticePage extends HookWidget {
  const NoticePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notices = useState<List<NoticeInfo>>([]);
    final loading = useState(false);
    final error = useState<String?>(null);
    final refreshTime = useState<DateTime?>(null);
    final currentPage = useState(1);
    final failedPage = useRef<int?>(null);
    final totalPages = useState(1);
    final service = useMemoized(() => AcademicService());

    Future<void> load([int? page]) async {
      if (loading.value) return;
      final p = page ?? failedPage.value ?? currentPage.value;
      loading.value = true;
      error.value = null;
      try {
        final (list, total) = await service.getNotices(p);
        if (!context.mounted) return;
        notices.value = list;
        totalPages.value = total;
        currentPage.value = p;
        failedPage.value = null;
        refreshTime.value = DateTime.now();
        error.value = null;
      } catch (e) {
        if (!context.mounted) return;
        failedPage.value = p;
        error.value = userErrorMessage(e, l10n);
      }
      if (context.mounted) loading.value = false;
    }

    useEffect(() {
      load(1);
      return null;
    }, []);

    return AppScaffold(
      appBar: AppBar(title: Text(l10n.officeNotice)),
      body: Column(
        children: [
          if (loading.value && notices.value.isNotEmpty)
            const LinearProgressIndicator(),
          Expanded(
            child: ToolPageWrapper(
              onRefresh: load,
              loading: loading.value && notices.value.isEmpty,
              error: error.value,
              refreshTime: refreshTime.value,
              hasData: notices.value.isNotEmpty,
              emptyText: l10n.noNoticeData,
              slivers: [
                MasonrySliverGrid.grouped(
                  childCount: notices.value.length,
                  itemBuilder: (context, i) {
                    final notice = notices.value[i];
                    return ListTile(
                      title: Text(
                        notice.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        notice.department.isNotEmpty
                            ? '${notice.department} · ${notice.date}'
                            : notice.date,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushNamed(
                        AppRoutes.noticeDetail,
                        arguments: notice,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          if (totalPages.value > 1)
            AppBottomBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppDivider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .previousPageTooltip,
                          onPressed: currentPage.value > 1 && !loading.value
                              ? () => load(currentPage.value - 1)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text(
                          '${currentPage.value} / ${totalPages.value}',
                          style: const TextStyle(fontSize: 14),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .nextPageTooltip,
                          onPressed:
                              currentPage.value < totalPages.value &&
                                  !loading.value
                              ? () => load(currentPage.value + 1)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
