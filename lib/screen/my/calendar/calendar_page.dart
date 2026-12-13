import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/service/api/academic_calendar_service.dart';

class CalendarPage extends HookWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final expandedIds = useState<Set<String>>({});
    final eventsMap = useState<Map<String, CalTermEvents>>({});
    final eventsLoadingMap = useState<Map<String, bool>>({});
    final eventsErrorMap = useState<Map<String, String>>({});
    final service = useMemoized(() => AcademicCalendarService());

    final result = useAsyncData(service.getSchoolCalendar);
    final calendar = result.data;

    return AppScaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.calendar)),
      body: ToolPageWrapper(
        onRefresh: result.refresh,
        loading: result.loading,
        error: result.error,
        refreshTime: result.updatedAt,
        hasData: calendar != null && calendar.terms.isNotEmpty,
        emptyText: AppLocalizations.of(context)!.noCalendarData,
        child: calendar != null
            ? _buildContent(
                calendar,
                service,
                expandedIds,
                eventsMap,
                eventsLoadingMap,
                eventsErrorMap,
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Future<void> _loadEvents(
    String termId,
    AcademicCalendarService service,
    ValueNotifier<Map<String, CalTermEvents>> eventsMap,
    ValueNotifier<Map<String, bool>> loadingMap,
    ValueNotifier<Map<String, String>> errorMap,
  ) async {
    if (eventsMap.value.containsKey(termId)) return;
    loadingMap.value = {...loadingMap.value, termId: true};
    try {
      final data = await service.loadOrFetchTermEvents(termId);
      eventsMap.value = {...eventsMap.value, termId: data};
    } catch (e) {
      errorMap.value = {...errorMap.value, termId: e.toString()};
    }
    loadingMap.value = {...loadingMap.value, termId: false};
  }

  Widget _buildContent(
    SchoolCalendar cal,
    AcademicCalendarService service,
    ValueNotifier<Set<String>> expandedIds,
    ValueNotifier<Map<String, CalTermEvents>> eventsMap,
    ValueNotifier<Map<String, bool>> loadingMap,
    ValueNotifier<Map<String, String>> errorMap,
  ) {
    return AppListView.grouped(
      itemCount: cal.terms.length,
      itemBuilder: (context, i) {
        final t = cal.terms[i];
        final isCurrent = t.termId == cal.currentTerm;
        return _TermCard(
          term: t,
          isCurrent: isCurrent,
          expanded: expandedIds.value.contains(t.termId),
          events: eventsMap.value[t.termId],
          eventsLoading: loadingMap.value[t.termId] ?? false,
          eventsError: errorMap.value[t.termId],
          onExpansionChanged: (open) {
            final next = Set<String>.of(expandedIds.value);
            if (open) {
              next.add(t.termId);
              _loadEvents(t.termId, service, eventsMap, loadingMap, errorMap);
            } else {
              next.remove(t.termId);
            }
            expandedIds.value = next;
          },
        );
      },
    );
  }
}

class _TermCard extends StatelessWidget {
  final CalTerm term;
  final bool isCurrent;
  final bool expanded;
  final CalTermEvents? events;
  final bool eventsLoading;
  final String? eventsError;
  final ValueChanged<bool> onExpansionChanged;

  const _TermCard({
    required this.term,
    required this.isCurrent,
    required this.expanded,
    required this.events,
    required this.eventsLoading,
    required this.eventsError,
    required this.onExpansionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currentColor = theme.brightness == Brightness.dark
        ? Colors.green.shade300
        : Colors.green.shade800;
    return AppExpansionTile(
      key: ValueKey(term.termId),
      initiallyExpanded: expanded,
      onExpansionChanged: onExpansionChanged,
      title: Row(
        children: [
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.academicYearTerm(
                term.schoolYear,
                '${int.parse(term.schoolYear) + 1}',
                term.term.substring(4, 6),
              ),
              style: TextStyle(
                fontSize: 15,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
          if (isCurrent)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                AppLocalizations.of(context)!.current,
                style: TextStyle(fontSize: 11, color: currentColor),
              ),
            ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 14,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              '${term.startDate} ～ ${term.endDate}',
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
      children: [
        if (eventsLoading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (eventsError != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              AppLocalizations.of(context)!.loadingFailed(eventsError ?? ''),
              style: TextStyle(color: colors.error, fontSize: 13),
            ),
          )
        else if (events != null && events!.events.isNotEmpty)
          _EventsTable(events: events!.events)
        else
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              AppLocalizations.of(context)!.noScheduleEvents,
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

class _EventsTable extends StatelessWidget {
  final List<CalTermEvent> events;

  const _EventsTable({required this.events});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Table(
        columnWidths: const {
          0: IntrinsicColumnWidth(),
          1: FixedColumnWidth(12),
          2: FlexColumnWidth(),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: events.map((e) {
          final hasDate = e.startDate.isNotEmpty;
          final dateText = hasDate
              ? (e.startDate == e.endDate
                    ? e.startDate
                    : '${e.startDate} ～ ${e.endDate}')
              : '';
          return TableRow(
            children: [
              Text(dateText, style: TextStyle(fontSize: 12, color: muted)),
              const SizedBox(),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(e.name, style: const TextStyle(fontSize: 14)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
