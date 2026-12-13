import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/hooks/use_async_data.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/common/utils/error_message.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/academic_change.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/service/academic_changes_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:intl/intl.dart';

class AcademicChangesPage extends HookWidget {
  const AcademicChangesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final service = AcademicChangesService.instance;
    final changes = useValueListenable(service);
    final failure = useState<String?>(null);
    final busy = useState(false);
    final query = useAsyncData(() async {
      await service.load(ApiClient.instance.studentId ?? '');
      return true;
    });
    Future<void> markRead({String? id}) async {
      if (busy.value) return;
      busy.value = true;
      failure.value = null;
      try {
        await service.markRead(id: id);
      } catch (error) {
        if (context.mounted) failure.value = userErrorMessage(error, l10n);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    String label(AcademicChangeType type) => switch (type) {
      AcademicChangeType.gradeAdded => l10n.academicChangeGradeAdded,
      AcademicChangeType.gradeChanged => l10n.academicChangeGradeChanged,
      AcademicChangeType.examAdded => l10n.academicChangeExamAdded,
      AcademicChangeType.examChanged => l10n.academicChangeExamChanged,
      AcademicChangeType.examRemoved => l10n.academicChangeExamRemoved,
      AcademicChangeType.courseAdded => l10n.academicChangeCourseAdded,
      AcademicChangeType.courseChanged => l10n.academicChangeCourseChanged,
      AcademicChangeType.courseRemoved => l10n.academicChangeCourseRemoved,
    };
    String termLabel(String term) {
      final match = RegExp(r'^(\d{4})(\d{2})$').firstMatch(term);
      if (match == null) return term;
      return l10n.academicYearTerm(
        match[1]!,
        '${int.parse(match[1]!) + 1}',
        '${int.parse(match[2]!)}',
      );
    }

    final dateFormat = DateFormat.yMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm();
    return AppScaffold(
      appBar: AppBar(
        title: Text(l10n.academicChanges),
        actions: [
          IconButton(
            tooltip: l10n.academicChangesMarkRead,
            onPressed: busy.value || changes.every((e) => e.read)
                ? null
                : () => markRead(),
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: ToolPageWrapper(
        loading: query.loading,
        error: query.error,
        hasData: query.data == true,
        emptyText: l10n.academicChangesEmpty,
        onRefresh: query.refresh,
        slivers: [
          SliverToBoxAdapter(
            child: AppInfoCard(title: Text(l10n.academicChangesDescription)),
          ),
          if (failure.value != null)
            SliverToBoxAdapter(
              child: ListTile(title: Text(l10n.loadingFailed(failure.value!))),
            ),
          if (changes.isEmpty)
            SliverToBoxAdapter(
              child: ListTile(title: Text(l10n.academicChangesEmpty)),
            ),
          AppSliverList(
            itemCount: changes.length,
            itemBuilder: (context, index) {
              final item = changes[index];
              final detail = _changeDetail(item, l10n);
              return ListTile(
                leading: Icon(
                  switch (item.type.category) {
                    AcademicChangeCategory.exam => Icons.event_note_outlined,
                    AcademicChangeCategory.grade => Icons.school_outlined,
                    AcademicChangeCategory.course =>
                      Icons.calendar_month_outlined,
                  },
                  color: item.read
                      ? null
                      : Theme.of(context).colorScheme.primary,
                ),
                title: Text(
                  item.course,
                  style: TextStyle(
                    fontWeight: item.read ? FontWeight.normal : FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  [
                    label(item.type),
                    if (item.term.isNotEmpty) termLabel(item.term),
                    if (detail.isNotEmpty) detail,
                    l10n.academicChangeDetectedAt(
                      dateFormat.format(
                        item.detectedAt.toUtc().add(const Duration(hours: 8)),
                      ),
                    ),
                  ].join('\n'),
                ),
                onTap: item.read || busy.value
                    ? null
                    : () => markRead(id: item.id),
              );
            },
          ),
        ],
      ),
    );
  }
}

String _changeDetail(AcademicChange item, AppLocalizations l10n) {
  if (item.type.category != AcademicChangeCategory.course) {
    if (item.before.isEmpty) return item.after;
    if (item.after.isEmpty) return item.before;
    return l10n.academicChangeFromTo(item.before, item.after);
  }
  final before = _courseLines(item.before, l10n);
  final after = _courseLines(item.after, l10n);
  if (item.type == AcademicChangeType.courseAdded) {
    return after.map((line) => line.text).join('\n');
  }
  if (item.type == AcademicChangeType.courseRemoved) {
    return before.map((line) => line.text).join('\n');
  }
  final removed = before.difference(after);
  final added = after.difference(before);
  if (removed.length == 1 && added.length == 1) {
    final from = removed.single;
    final to = added.single;
    if (from.label == to.label &&
        from.location.isNotEmpty &&
        to.location.isNotEmpty) {
      return '${from.label} ${l10n.academicChangeFromTo(from.location, to.location)}';
    }
    return l10n.academicChangeFromTo(from.text, to.text);
  }
  return [
    for (final line in removed) '− ${line.text}',
    for (final line in added) '+ ${line.text}',
  ].join('\n');
}

typedef _CourseLine = ({String label, String location});

extension on _CourseLine {
  String get text => location.isEmpty ? label : '$label $location';
}

Set<_CourseLine> _courseLines(String value, AppLocalizations l10n) {
  if (value.isEmpty) return {};
  final course = Course.fromJson(jsonDecode(value));
  final weekdays = [
    l10n.monday,
    l10n.tuesday,
    l10n.wednesday,
    l10n.thursday,
    l10n.friday,
    l10n.saturday,
    l10n.sunday,
  ];
  String slot(
    int startWeek,
    int endWeek,
    int day,
    int start,
    int end, {
    String location = '',
    String parity = '',
  }) {
    return [
      startWeek == endWeek
          ? l10n.weekN(startWeek)
          : l10n.academicCourseWeeks(startWeek, endWeek),
      if (parity.isNotEmpty) parity,
      if (day >= 1 && day <= 7) weekdays[day - 1],
      l10n.classPeriodRange(start, end),
      if (location.isNotEmpty) location,
    ].join(' ');
  }

  final lines = <_CourseLine>{
    if (course.teacher.isNotEmpty) (label: course.teacher, location: ''),
  };
  for (final rule in course.scheduleRules) {
    lines.add((
      label: slot(
        rule.startWeek,
        rule.endWeek,
        rule.weekday,
        rule.startClass,
        rule.endClass,
        parity: rule.single == rule.double
            ? ''
            : rule.single
            ? l10n.customCourseOddWeeks
            : l10n.customCourseEvenWeeks,
      ),
      location: rule.location,
    ));
  }
  for (final rule in course.adjustRules) {
    final from = slot(
      rule.oldWeek,
      rule.oldWeek,
      rule.oldWeekday,
      rule.oldStartClass,
      rule.oldEndClass,
    );
    final to = rule.canceled
        ? l10n.academicCourseCancelled
        : slot(
            rule.newWeek,
            rule.newWeek,
            rule.newWeekday,
            rule.newStartClass,
            rule.newEndClass,
            location: rule.newLocation,
          );
    lines.add((label: l10n.academicChangeFromTo(from, to), location: ''));
  }
  return lines;
}
