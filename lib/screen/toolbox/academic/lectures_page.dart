import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/lecture.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/api/lecture_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';

class LecturesPage extends HookWidget {
  const LecturesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final service = useMemoized(() => LectureService());
    final result = useAsyncData(service.getLectureSchedule);
    final refreshing = useState(false);
    final submitting = useState(false);
    final confirming = useRef(false);

    Future<void> refresh() async {
      if (refreshing.value) return;
      refreshing.value = true;
      try {
        await result.refresh();
      } finally {
        if (context.mounted) refreshing.value = false;
      }
    }

    Future<void> submit(Lecture lecture, {required bool cancel}) async {
      if (confirming.value || submitting.value || refreshing.value) return;
      final session = ApiClient.instance.captureSession();
      confirming.value = true;
      try {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              cancel ? l10n.lectureCancelConfirm : l10n.lectureRegisterConfirm,
            ),
            content: Text(lecture.title),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  cancel
                      ? MaterialLocalizations.of(context).backButtonTooltip
                      : MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(cancel ? l10n.lectureCancel : l10n.lectureRegister),
              ),
            ],
          ),
        );
        if (!context.mounted || confirmed != true) return;
        session.check();
        submitting.value = true;
        final updated = cancel
            ? await service.cancelLecture(lecture)
            : await service.registerLecture(lecture);
        if (!context.mounted) return;
        await result.refresh(load: () async => updated);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cancel ? l10n.lectureCancelSuccess : l10n.lectureRegisterSuccess,
            ),
          ),
        );
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(userErrorMessage(error, l10n))),
          );
          await refresh();
        }
      } finally {
        confirming.value = false;
        if (context.mounted) submitting.value = false;
      }
    }

    Future<void> openOfficial() async {
      await context.pushNamed(
        AppRoutes.webview,
        arguments: WebViewArgs(
          url: LectureService.lecturesUrl,
          title: l10n.jiaxiLectures,
        ),
      );
      if (context.mounted && !submitting.value) await refresh();
    }

    Future<void> onRefresh() async {
      if (!submitting.value) await refresh();
    }

    final credits = result.data?.credits;
    final lectures = ToolPageWrapper(
      key: const PageStorageKey('lecture-list'),
      loading: result.loading && result.data == null,
      error: result.data == null ? result.error : null,
      hasData: result.data != null,
      onRefresh: onRefresh,
      refreshTime: result.updatedAt,
      emptyText: l10n.lecturesEmpty,
      slivers: [
        if (result.data case final schedule?) ...[
          AppSliverList(
            title: l10n.lecturesAvailable,
            itemCount: schedule.available.isEmpty
                ? 1
                : schedule.available.length,
            itemBuilder: (context, index) {
              if (schedule.available.isEmpty) {
                return ListTile(title: Text(l10n.lecturesAvailableEmpty));
              }
              final entry = schedule.available[index];
              final registered = schedule.registered.any(entry.lecture.matches);
              return _LectureDetails(
                lecture: entry.lecture,
                registration: entry,
                action: entry.canRegister && !registered
                    ? FilledButton.tonal(
                        onPressed: refreshing.value || submitting.value
                            ? null
                            : () => submit(entry.lecture, cancel: false),
                        child: Text(l10n.lectureRegister),
                      )
                    : Text(
                        registered
                            ? l10n.lecturesRegistered
                            : l10n.lectureRegistrationUnavailable,
                      ),
              );
            },
          ),
          AppSliverList(
            title: l10n.lecturesRegistered,
            itemCount: schedule.registered.isEmpty
                ? 1
                : schedule.registered.length,
            itemBuilder: (context, index) => schedule.registered.isEmpty
                ? ListTile(title: Text(l10n.lecturesEmpty))
                : _LectureDetails(
                    lecture: schedule.registered[index],
                    action:
                        schedule.cancellable.contains(
                          schedule.registered[index],
                        )
                        ? FilledButton.tonal(
                            onPressed: refreshing.value || submitting.value
                                ? null
                                : () => submit(
                                    schedule.registered[index],
                                    cancel: true,
                                  ),
                            child: Text(l10n.lectureCancel),
                          )
                        : null,
                  ),
          ),
        ],
      ],
    );

    final scaffold = AppScaffold(
      appBar: AppBar(
        title: Text(l10n.jiaxiLectures),
        bottom: credits == null
            ? null
            : TabBar(
                tabs: [
                  Tab(text: l10n.lectureListTab),
                  Tab(text: l10n.lectureCreditsTab),
                ],
              ),
        actions: [
          IconButton(
            onPressed: result.loading || refreshing.value || submitting.value
                ? null
                : refresh,
            tooltip: l10n.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (refreshing.value || submitting.value)
            const LinearProgressIndicator(),
          if (result.error != null && result.data != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.loadingFailed(result.error!))),
                  TextButton(
                    onPressed: refreshing.value || submitting.value
                        ? null
                        : refresh,
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          Expanded(
            child: credits == null
                ? lectures
                : TabBarView(
                    children: [
                      lectures,
                      _LectureCreditsTab(
                        credits: credits,
                        onRefresh: onRefresh,
                        refreshTime: result.updatedAt,
                      ),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TextButton.icon(
            onPressed: openOfficial,
            icon: const Icon(Icons.open_in_new),
            label: Text(l10n.lecturesOpenOfficial),
          ),
        ),
      ),
    );
    return credits == null
        ? scaffold
        : DefaultTabController(length: 2, child: scaffold);
  }
}

class _LectureCreditsTab extends StatelessWidget {
  const _LectureCreditsTab({
    required this.credits,
    required this.onRefresh,
    required this.refreshTime,
  });

  final LectureCredits credits;
  final Future<void> Function() onRefresh;
  final DateTime? refreshTime;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final earned = credits.earned;
    Widget section(String title, List<LectureCreditRow> rows) => AppSliverList(
      title: title,
      itemCount: rows.length,
      itemBuilder: (context, index) => _LectureFields(
        title: rows[index].category,
        details: rows[index].fields,
      ),
    );

    return ToolPageWrapper(
      key: const PageStorageKey('lecture-credits'),
      loading: false,
      onRefresh: onRefresh,
      refreshTime: refreshTime,
      emptyText: l10n.lectureNoCreditRecords,
      slivers: [
        if (earned != null && earned.isNotEmpty)
          section(l10n.lectureEarnedCredits, earned)
        else
          AppSliverList(
            title: l10n.lectureEarnedCredits,
            itemCount: 1,
            itemBuilder: (context, index) => ListTile(
              title: Text(
                earned == null
                    ? l10n.lectureCreditsUnavailable
                    : l10n.lectureNoCreditRecords,
              ),
            ),
          ),
        if (credits.rules case final rules?)
          section(l10n.lectureCreditRules, rules),
        if (credits.note.isNotEmpty)
          SliverToBoxAdapter(child: AppInfoCard(title: Text(credits.note))),
      ],
    );
  }
}

class _LectureDetails extends StatelessWidget {
  const _LectureDetails({
    required this.lecture,
    this.registration,
    this.action,
  });

  final Lecture lecture;
  final LectureRegistration? registration;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    String value(String text) => text.isEmpty ? l10n.lectureUnknown : text;
    final time = lecture.beijingStartTime;
    String pad(int number) => number.toString().padLeft(2, '0');
    final dateTime = time == null
        ? value(lecture.rawDateTime)
        : '${time.year}-${pad(time.month)}-${pad(time.day)} '
              '${pad(time.hour)}:${pad(time.minute)}';
    final details = [
      (l10n.lectureCategory, value(lecture.category)),
      (
        l10n.lectureIssueNumber,
        lecture.issueNumber?.toString() ?? l10n.lectureUnknown,
      ),
      (l10n.lectureSpeaker, value(lecture.speaker)),
      (l10n.lectureDateTime, dateTime),
      (l10n.lectureLocation, value(lecture.location)),
      if (registration case final entry?) ...[
        if (entry.registrationTime.isNotEmpty)
          (l10n.lectureRegistrationTime, entry.registrationTime),
        if (entry.remainingSeats case final seats?)
          (l10n.lectureRemainingSeats, seats.toString()),
      ] else
        (l10n.lectureAttendance, value(lecture.attendanceStatus)),
    ];

    return _LectureFields(
      title: lecture.title.isEmpty ? l10n.lectureUntitled : lecture.title,
      details: details,
      action: action,
    );
  }
}

class _LectureFields extends StatelessWidget {
  const _LectureFields({
    required this.title,
    required this.details,
    this.action,
  });

  final String title;
  final List<(String, String)> details;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (context.isLandscape && details.length > 4)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _detailsTable(context, details.take(4))),
                const SizedBox(width: 24),
                Expanded(child: _detailsTable(context, details.skip(4))),
              ],
            )
          else
            _detailsTable(context, details),
          if (action case final registrationAction?) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: registrationAction,
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailsTable(
    BuildContext context,
    Iterable<(String, String)> details,
  ) {
    final theme = Theme.of(context);
    return Table(
      columnWidths: const {
        0: MinColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(0.45)),
        1: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (final detail in details)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 16, bottom: 6),
                child: Text(
                  detail.$1,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(detail.$2),
              ),
            ],
          ),
      ],
    );
  }
}
