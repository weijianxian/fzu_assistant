import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/learning_center.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/toolbox/learning_center/learning_center_widgets.dart';
import 'package:fzu_assistant/service/api/learning_center_service.dart';
import 'package:fzu_assistant/service/api/sso_service.dart'
    show SsoLoginRequired;

class LearningAppointmentsPage extends HookWidget {
  const LearningAppointmentsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final records = useState<List<LearningAppointment>>([]);
    final page = useRef(0);
    final loading = useState(false);
    final acting = useState(false);
    final more = useState(true);
    final error = useState<({int page, String message})?>(null);
    final confirmed = useState(<String, LearningAppointmentStatus>{});
    final updatedAt = useState<DateTime?>(null);
    final now = useState(DateTime.now());
    final api = LearningCenterService.instance;

    Future<void> fetch([int next = 1]) async {
      if (loading.value) return;
      loading.value = true;
      error.value = null;
      try {
        final result = await api.appointments(page: next);
        if (!context.mounted) return;
        final fetchedAt = DateTime.now();
        // Keep a confirmed action locked until the list reflects it.
        final pending = {...confirmed.value};
        for (final item in result) {
          if (!pending.containsKey(item.id)) continue;
          final status = item.statusAt(fetchedAt);
          if (status == pending[item.id] ||
              status == LearningAppointmentStatus.cancelled ||
              status == LearningAppointmentStatus.completed) {
            pending.remove(item.id);
          }
        }
        confirmed.value = pending;
        records.value = (next == 1 ? result : [...records.value, ...result])
          ..sort(LearningAppointment.compareNewestFirst);
        page.value = next;
        more.value = result.length == 30;
        updatedAt.value = fetchedAt;
        now.value = fetchedAt;
      } catch (e) {
        if (context.mounted) {
          error.value = (page: next, message: userErrorMessage(e, l10n));
          if (e is SsoLoginRequired) await showLearningError(context, e);
        }
      } finally {
        if (context.mounted) loading.value = false;
      }
    }

    useEffect(() {
      fetch();
      final timer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (context.mounted) now.value = DateTime.now();
      });
      return timer.cancel;
    }, const []);

    Future<void> act(
      LearningAppointment appointment,
      LearningAppointmentStatus status,
    ) async {
      if (acting.value ||
          loading.value ||
          confirmed.value.containsKey(appointment.id)) {
        return;
      }
      acting.value = true;
      try {
        if (status == LearningAppointmentStatus.pending) {
          final signedIn = await context.pushNamed(
            AppRoutes.learningScanner,
            arguments: LearningScannerArgs(appointmentId: appointment.id),
          );
          if (context.mounted && signedIn == true) {
            confirmed.value = {
              ...confirmed.value,
              appointment.id: LearningAppointmentStatus.signedIn,
            };
          }
        } else {
          final checkingOut = status == LearningAppointmentStatus.signedIn;
          if (!await confirmLearningAction(
            context,
            seat: l10n.learningSeatLabel(
              appointment.floor,
              appointment.seatName.padLeft(3, '0'),
            ),
            period:
                '${appointment.date} ${appointment.beginTime}–${appointment.endTime}',
            action: checkingOut
                ? l10n.learningSignOut
                : l10n.learningCancelAppointment,
          )) {
            return;
          }
          if (checkingOut) {
            await api.signOut(appointment.id);
          } else {
            await api.cancel(appointment.id);
          }
          if (!context.mounted) return;
          confirmed.value = {
            ...confirmed.value,
            appointment.id: checkingOut
                ? LearningAppointmentStatus.completed
                : LearningAppointmentStatus.cancelled,
          };
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                checkingOut ? l10n.learningCompleted : l10n.learningCancelled,
              ),
            ),
          );
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        if (context.mounted) await fetch();
      } catch (e) {
        if (context.mounted) await showLearningError(context, e);
      } finally {
        if (context.mounted) acting.value = false;
      }
    }

    String statusText(LearningAppointmentStatus status) => switch (status) {
      LearningAppointmentStatus.upcoming => l10n.learningUpcoming,
      LearningAppointmentStatus.pending => l10n.learningPending,
      LearningAppointmentStatus.signedIn => l10n.learningSignedIn,
      LearningAppointmentStatus.missed => l10n.learningMissed,
      LearningAppointmentStatus.cancelled => l10n.learningCancelled,
      LearningAppointmentStatus.completed => l10n.learningCompleted,
      LearningAppointmentStatus.unknown => l10n.learningUnknown,
    };

    final failure = error.value;
    final loadMoreFailed = failure != null && failure.page > 1;
    return AppScaffold(
      appBar: AppBar(
        title: Text(l10n.learningAppointments),
        actions: [
          IconButton(
            tooltip: l10n.learningSeatGuide,
            icon: const Icon(Icons.map_outlined),
            onPressed: () => showLearningSeatGuide(context),
          ),
          IconButton(
            onPressed: loading.value || acting.value ? null : fetch,
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refresh,
          ),
        ],
      ),
      body: ToolPageWrapper(
        loading: loading.value && records.value.isEmpty,
        error: loadMoreFailed ? null : failure?.message,
        hasData: records.value.isNotEmpty,
        emptyText: l10n.learningNoAppointments,
        onRefresh: () async {
          if (!acting.value) await fetch();
        },
        refreshTime: updatedAt.value,
        slivers: [
          if (acting.value || (loading.value && records.value.isNotEmpty))
            const SliverToBoxAdapter(child: LinearProgressIndicator()),
          MasonrySliverGrid.grouped(
            padding: const EdgeInsets.all(16),
            childCount: records.value.length,
            itemBuilder: (context, index) {
              final item = records.value[index];
              final status = item.statusAt(now.value);
              final confirmedStatus = confirmed.value[item.id];
              final action = switch (status) {
                LearningAppointmentStatus.upcoming =>
                  l10n.learningCancelAppointment,
                LearningAppointmentStatus.pending => l10n.learningScanSignIn,
                LearningAppointmentStatus.signedIn => l10n.learningSignOut,
                _ => null,
              };
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: l10n.learningSeatLabel(
                          item.floor,
                          item.seatName.padLeft(3, '0'),
                        ),
                        children: [
                          TextSpan(
                            text: ' #${item.id}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.date} ${item.beginTime}–${item.endTime}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusText(confirmedStatus ?? status),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (action != null) ...[
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed:
                            acting.value ||
                                loading.value ||
                                confirmedStatus != null
                            ? null
                            : () => act(item, status),
                        child: Text(action),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          if (loadMoreFailed)
            SliverToBoxAdapter(
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: Semantics(
                  liveRegion: true,
                  child: Text(failure.message),
                ),
                trailing: TextButton(
                  onPressed: loading.value || acting.value
                      ? null
                      : () => fetch(failure.page),
                  child: Text(l10n.retry),
                ),
              ),
            )
          else if (more.value && records.value.isNotEmpty)
            SliverToBoxAdapter(
              child: TextButton(
                onPressed: loading.value || acting.value
                    ? null
                    : () => fetch(page.value + 1),
                child: Text(l10n.learningLoadMore),
              ),
            ),
        ],
      ),
    );
  }
}
