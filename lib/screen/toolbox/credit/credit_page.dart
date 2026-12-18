import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/credit.dart';
import 'package:fzu_assistant/service/api/academic_service.dart';

class CreditPage extends HookWidget {
  const CreditPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = useMemoized(() => AcademicService());
    final result = useAsyncData(
      service.getCredit,
      initialData: const <CreditStatistics>[],
    );
    final credits = result.data!;

    return AppScaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.creditStats)),
      body: ToolPageWrapper(
        onRefresh: result.refresh,
        loading: result.loading,
        error: result.error,
        refreshTime: result.updatedAt,
        hasData: credits.isNotEmpty,
        emptyText: AppLocalizations.of(context)!.noCreditData,
        child: _buildList(credits),
      ),
    );
  }

  Widget _buildList(List<CreditStatistics> credits) {
    return AppListView.grouped(
      itemCount: credits.length,
      itemBuilder: (context, i) {
        final c = credits[i];
        final gain = double.tryParse(c.gain) ?? 0;
        final total = double.tryParse(c.total) ?? 1;
        final progress = (total > 0) ? (gain / total).clamp(0.0, 1.0) : 0.0;
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final completedColor = theme.brightness == Brightness.dark
            ? Colors.green.shade300
            : Colors.green.shade800;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.type,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${c.gain} / ${c.total}',
                    style: TextStyle(
                      fontSize: 14,
                      color: progress >= 1.0
                          ? completedColor
                          : colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: colors.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
