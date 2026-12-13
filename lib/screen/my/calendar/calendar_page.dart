import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/calendar.dart';
import 'package:fzu_assistant/service/api/academic_calendar_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';

class CalendarPage extends HookWidget {
  const CalendarPage({super.key, this.service});

  final AcademicCalendarService? service;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final expandedIds = useState<Set<String>>({});
    final eventsMap = useState<Map<String, CalTermEvents>>({});
    final pendingEvents = useState<Map<String, Object>>({});
    final eventsErrorMap = useState<Map<String, String>>({});
    final api = useMemoized(() => service ?? AcademicCalendarService(), [
      service,
    ]);

    final client = ApiClient.instance;
    final offline = useValueListenable(client.usingCachedSession);
    Future<CalendarLoadResult> loadCalendar({bool useCache = true}) async {
      // 仅已登录或已恢复的会话可从页面读取共享校历缓存。
      if (client.studentId == null && !client.usingCachedSession.value) {
        return (calendar: await api.getSchoolCalendar(), fromCache: false);
      }
      return api.loadCalendar(useCache: useCache);
    }

    final result = useAsyncData(loadCalendar);
    final calendar = result.data?.calendar;
    final fromCache = result.data?.fromCache == true;

    Future<void> loadEvents(String termId, {bool useCache = true}) async {
      if (useCache &&
          (eventsMap.value.containsKey(termId) ||
              pendingEvents.value.containsKey(termId))) {
        return;
      }
      final request = Object();
      bool isLatest() =>
          context.mounted && pendingEvents.value[termId] == request;
      pendingEvents.value = {...pendingEvents.value, termId: request};
      eventsErrorMap.value = {...eventsErrorMap.value}..remove(termId);
      try {
        final events = await api.loadOrFetchTermEvents(
          termId,
          useCache: useCache,
        );
        if (!isLatest()) return;
        eventsMap.value = {...eventsMap.value, termId: events};
      } catch (error) {
        if (!isLatest()) return;
        eventsErrorMap.value = {
          ...eventsErrorMap.value,
          termId: userErrorMessage(error, l10n),
        };
      }
      pendingEvents.value = {...pendingEvents.value}..remove(termId);
    }

    Future<void> refresh() async {
      await Future.wait([
        result.refresh(load: () => loadCalendar(useCache: false)),
        for (final term in calendar?.terms ?? const <CalTerm>[])
          if (expandedIds.value.contains(term.termId))
            loadEvents(term.termId, useCache: false),
      ]);
    }

    useEffect(() {
      if (fromCache && !offline) refresh();
      return null;
    }, [fromCache, offline]);

    Widget termCard(BuildContext context, int index) {
      final term = calendar!.terms[index];
      final id = term.termId;
      return _TermCard(
        term: term,
        isCurrent:
            term.term == calendar.currentTerm || id == calendar.currentTerm,
        expanded: expandedIds.value.contains(id),
        events: eventsMap.value[id],
        eventsLoading: pendingEvents.value.containsKey(id),
        eventsError: eventsErrorMap.value[id],
        onRetry: () => loadEvents(id, useCache: false),
        onExpansionChanged: (open) {
          final next = Set<String>.of(expandedIds.value);
          if (open) {
            next.add(id);
            loadEvents(id);
          } else {
            next.remove(id);
          }
          expandedIds.value = next;
        },
      );
    }

    return AppScaffold(
      appBar: AppBar(title: Text(l10n.calendar)),
      body: ToolPageWrapper(
        onRefresh: refresh,
        loading: result.loading,
        error: result.error,
        refreshTime: fromCache ? null : result.updatedAt,
        hasData: calendar != null && calendar.terms.isNotEmpty,
        emptyText: l10n.noCalendarData,
        child: calendar != null
            ? AppListView.grouped(
                itemCount: calendar.terms.length,
                itemBuilder: termCard,
              )
            : const SizedBox.shrink(),
      ),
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
  final VoidCallback onRetry;
  final ValueChanged<bool> onExpansionChanged;

  const _TermCard({
    required this.term,
    required this.isCurrent,
    required this.expanded,
    required this.events,
    required this.eventsLoading,
    required this.eventsError,
    required this.onRetry,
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
                '${int.parse(term.term.substring(4, 6))}',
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
            Flexible(
              child: Text(
                '${term.startDate} – ${term.endDate}',
                style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
      children: [
        if (eventsLoading && events == null)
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
        else if (eventsError case final message?)
          ListTile(
            title: Text(
              AppLocalizations.of(context)!.loadingFailed(message),
              style: TextStyle(color: colors.error, fontSize: 13),
            ),
            trailing: TextButton(
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context)!.retry),
            ),
          ),
        if (events != null && events!.events.isNotEmpty)
          _EventsTable(events: events!.events)
        else if (!eventsLoading && eventsError == null)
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
          0: MinColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(0.5)),
          1: FixedColumnWidth(12),
          2: FlexColumnWidth(),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: events.map((e) {
          final hasDate = e.startDate.isNotEmpty;
          final dateText = hasDate
              ? (e.startDate == e.endDate
                    ? e.startDate
                    : '${e.startDate} – ${e.endDate}')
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
