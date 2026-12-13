import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/common/utils/context_ext.dart';
import 'package:fzu_assistant/common/utils/course_sessions.dart';
import 'package:fzu_assistant/common/utils/date_text.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/model/hidden_course_session.dart';
import 'package:fzu_assistant/model/exam_room.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/screen/schedule/widgets/course_card.dart';
import 'package:fzu_assistant/screen/schedule/widgets/horizontal_schedule_grid.dart';
import 'package:fzu_assistant/service/api/course_service.dart';
import 'package:fzu_assistant/service/api/api_client.dart';
import 'package:fzu_assistant/service/settings/app_settings.dart';
import 'package:fzu_assistant/service/theme_visuals.dart';

const _headerHeight = 48.0;
const _labelWidth = 44.0;
const _minCellHeight = 52.0;

typedef _GridEntry = ({CourseSession session, String title, String? examTime});

int _currentPeriodIndex(int minutes) => coursePeriodMinutes.indexWhere(
  (slot) => minutes >= slot.start && minutes <= slot.end,
);

List<String> _weekdays(AppLocalizations l10n) => [
  l10n.monday,
  l10n.tuesday,
  l10n.wednesday,
  l10n.thursday,
  l10n.friday,
  l10n.saturday,
  l10n.sunday,
];

class ScheduleGrid extends HookWidget {
  final String term;
  final List<Course> courses;
  final List<ExamRoomInfo> examRooms;
  final int week;
  final DateTime? firstMonday;
  final Future<void> Function() onRefresh;
  final DateTime? now;

  const ScheduleGrid({
    super.key,
    this.term = '',
    required this.courses,
    required this.examRooms,
    required this.week,
    required this.firstMonday,
    required this.onRefresh,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    useValueListenable(AppSettingsProvider.of(context).hiddenCourseSessions);
    useValueListenable(
      AppSettingsProvider.of(context).showNonCurrentWeekCourses,
    );
    final isLandscape = context.isLandscape;
    final minuteTick = useState(0);
    useEffect(() {
      if (now != null) return null;
      Timer? timer;
      void scheduleMinute() {
        final time = DateTime.now();
        final nextMinute = DateTime(
          time.year,
          time.month,
          time.day,
          time.hour,
          time.minute + 1,
        );
        timer = Timer(nextMinute.difference(time), () {
          minuteTick.value += 1;
          scheduleMinute();
        });
      }

      scheduleMinute();
      return () => timer?.cancel();
    }, [now]);
    final displayTime = now ?? DateTime.now();

    final weekDates = <DateTime>[];
    if (firstMonday != null) {
      final monday = firstMonday!.add(Duration(days: (week - 1) * 7));
      for (var i = 0; i < 7; i++) {
        weekDates.add(monday.add(Duration(days: i)));
      }
    }
    final weekdays = _weekdays(AppLocalizations.of(context)!);
    if (isLandscape) {
      return HorizontalScheduleGrid(
        week: week,
        weekdays: weekdays,
        weekDates: weekDates,
        now: displayTime,
        onRefresh: onRefresh,
        cardBuilder: (weekday, metrics) => _buildCards(
          context,
          courses,
          weekday,
          week,
          0,
          horizontalMetrics: metrics,
        ),
      );
    }

    final isWindows =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.windows;
    final textScale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(14) / 14,
    );
    final headerHeight = _headerHeight * textScale;
    final labelWidth = (isWindows ? 56.0 : _labelWidth) * textScale;
    final minCellHeight = _minCellHeight * textScale;
    final minGridHeight = maxCoursePeriod * minCellHeight;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxHeight - headerHeight;
        final canFill = available >= minGridHeight;
        final cellHeight = canFill
            ? available / maxCoursePeriod
            : minCellHeight;
        final gridHeight = maxCoursePeriod * cellHeight;

        final todayIndex = weekDates.indexWhere(
          (date) => DateUtils.isSameDay(date, displayTime),
        );
        final currentPeriod = todayIndex < 0
            ? -1
            : _currentPeriodIndex(displayTime.hour * 60 + displayTime.minute);
        final scheme = Theme.of(context).colorScheme;
        final visuals = Theme.of(context).extension<ThemeVisuals>();
        final todayColor =
            visuals?.color('todayHighlight') ??
            scheme.primary.withValues(alpha: 0.07);
        final todayBackground = visuals?.hasBackground == true
            ? todayColor.withValues(
                alpha: todayColor.a * visuals!.surfaceOpacity,
              )
            : todayColor;
        final dayWidth = (constraints.maxWidth - labelWidth) / 7;

        final content = Column(
          children: [
            // 顶部星期行
            SizedBox(
              height: headerHeight,
              child: Row(
                children: [
                  SizedBox(width: labelWidth),
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Center(
                        child: weekDates.isNotEmpty
                            ? _buildDateHeader(
                                context,
                                weekdays[i],
                                weekDates[i],
                                i == todayIndex,
                              )
                            : Text(
                                weekdays[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                ],
              ),
            ),
            // 网格区域
            SizedBox(
              height: gridHeight,
              child: Stack(
                children: [
                  if (todayIndex >= 0)
                    Positioned(
                      left: labelWidth + todayIndex * dayWidth,
                      width: dayWidth,
                      top: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: ColoredBox(
                          key: const ValueKey('portrait-schedule-today-column'),
                          color: todayBackground,
                        ),
                      ),
                    ),
                  if (currentPeriod >= 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: currentPeriod * cellHeight,
                      height: cellHeight,
                      child: IgnorePointer(
                        child: ColoredBox(
                          key: const ValueKey(
                            'portrait-schedule-current-period-row',
                          ),
                          color: todayBackground,
                        ),
                      ),
                    ),
                  // 左侧节次索引
                  Positioned(
                    left: 0,
                    width: labelWidth,
                    top: 0,
                    bottom: 0,
                    child: Column(
                      children: [
                        for (var p = 0; p < maxCoursePeriod; p++)
                          _buildPeriodLabel(
                            context,
                            p,
                            cellHeight,
                            labelWidth,
                            p == currentPeriod,
                          ),
                      ],
                    ),
                  ),
                  // 课程卡片
                  Positioned(
                    left: labelWidth,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var wd = 1; wd <= 7; wd++)
                          Expanded(
                            child: SizedBox(
                              height: gridHeight,
                              child: Stack(
                                clipBehavior: Clip.hardEdge,
                                children: _buildCards(
                                  context,
                                  courses,
                                  wd,
                                  week,
                                  cellHeight,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        return RefreshIndicator(
          onRefresh: onRefresh,
          child: AppSingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: canFill ? gridHeight + headerHeight : null,
              child: content,
            ),
          ),
        );
      },
    );
  }

  Widget _buildDateHeader(
    BuildContext context,
    String weekday,
    DateTime date,
    bool isToday,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visuals = theme.extension<ThemeVisuals>();
    final todayText =
        visuals?.color('onTodayHighlight') ?? scheme.onPrimaryContainer;
    final isWindows = !kIsWeb && theme.platform == TargetPlatform.windows;
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: isToday
          ? BoxDecoration(
              color:
                  visuals?.color('todayHighlight') ?? scheme.primaryContainer,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            )
          : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            weekday,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isWindows ? 13 : 12,
              height: 1.2,
              fontWeight: isWindows ? FontWeight.w600 : FontWeight.bold,
              color: isToday ? todayText : null,
            ),
          ),
          Text(
            '${date.month}/${date.day}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isWindows ? 11 : 10,
              height: 1.2,
              color: isToday ? todayText : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodLabel(
    BuildContext context,
    int index,
    double cellHeight,
    double labelWidth,
    bool isCurrent,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visuals = theme.extension<ThemeVisuals>();
    final currentText =
        visuals?.color('onTodayHighlight') ?? scheme.onPrimaryContainer;
    final isWindows = !kIsWeb && theme.platform == TargetPlatform.windows;
    final slot = coursePeriodTimes[index];

    return SizedBox(
      width: labelWidth,
      height: cellHeight,
      child: Container(
        decoration: isCurrent
            ? BoxDecoration(
                color:
                    visuals?.color('todayHighlight') ?? scheme.primaryContainer,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(8),
                ),
              )
            : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: isWindows ? 12 : 11,
                fontWeight: FontWeight.w600,
                color: isCurrent ? currentText : null,
              ),
            ),
            Text(
              '${slot.$1}\n${slot.$2}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isWindows ? 10 : 7.5,
                height: 1.2,
                color: isCurrent ? currentText : scheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCards(
    BuildContext context,
    List<Course> courses,
    int wd,
    int week,
    double cellHeight, {
    HorizontalScheduleMetrics? horizontalMetrics,
  }) {
    final entries = <_GridEntry>[];
    final autoAdjust = AppSettingsProvider.of(context).autoAdjustCourse.value;

    final sessions = CourseSessions.forDay(
      courses: courses,
      week: week,
      weekday: wd,
      autoAdjust: autoAdjust,
      account: ApiClient.instance.studentId ?? '',
      term: term,
      hiddenSessions: AppSettingsProvider.of(context)
          .hiddenCourseSessions
          .value,
      showNonCurrentWeekCourses: AppSettingsProvider.of(context)
          .showNonCurrentWeekCourses
          .value,
    );
    final l10n = AppLocalizations.of(context)!;

    for (final session in sessions) {
      final displayName = session.adjusted
          ? '${l10n.adjustedMark}${session.course.name}'
          : session.isCurrentWeek
          ? session.course.name
          : '${l10n.nonCurrentWeekMark}${session.course.name}';

      entries.add((session: session, title: displayName, examTime: null));
    }
    // 渲染考试卡片
    if (firstMonday != null &&
        AppSettingsProvider.of(context).showExamOnSchedule.value) {
      for (final exam in examRooms) {
        final examDate = DateText.parseChineseDate(exam.date);
        if (examDate == null) continue;

        final examWeekday = examDate.weekday;
        if (examWeekday != wd) continue;

        final examWeek = CourseService.getScheduleWeekForDate(
          firstMonday!,
          examDate,
        );
        if (examWeek != week) continue;

        final minutes = exam.minutes;
        if (minutes == null) continue;
        final (startClass, endClass) = _mapExamTimeToPeriods(minutes);
        final examCourse = Course(
          type: '',
          name: '${l10n.scheduleExamMark}${exam.courseName}',
          credits: exam.credit,
          electiveType: '',
          examType: '',
          teacher: exam.teacher,
          scheduleRules: const [],
          adjustRules: const [],
          rawExamTime: '${exam.date} ${exam.time}',
          remark: '',
          syllabus: '',
          lessonplan: '',
        );
        entries.add((
          session: CourseSession(
            course: examCourse,
            startClass: startClass,
            endClass: endClass,
            location: exam.location,
            adjusted: false,
          ),
          title: examCourse.name,
          // 在起止时间之间允许换行，窄卡片内不拆开时分。
          examTime: exam.time.replaceFirst(RegExp(r'\s*[-–]\s*'), ' – '),
        ));
      }
    }

    // 命中范围和布局共用同一坐标，横屏还要计入午休、晚饭的间隔。
    double startOf(CourseSession session) => horizontalMetrics == null
        ? (session.startClass - 1) * cellHeight + 1
        : horizontalMetrics.start(session.startClass - 1) + 4;
    double endOf(CourseSession session) => horizontalMetrics == null
        ? session.endClass * cellHeight - 1
        : horizontalMetrics.end(session.endClass - 1) - 4;

    Widget buildCard(_GridEntry entry) {
      final session = entry.session;
      final start = startOf(session);
      final end = endOf(session);
      final horizontal = horizontalMetrics != null;
      double? tapPosition;
      final card = Opacity(
        opacity: session.isCurrentWeek ? 1 : 0.4,
        child: CourseCard(
          isHorizontal: horizontal,
          course: session.course,
          location: [
            ?entry.examTime,
            if (session.location.isNotEmpty) session.location,
          ].join(horizontal ? ' · ' : '\n'),
          displayName: entry.title,
          onTapUp: (details) {
            final point = details.localPosition;
            tapPosition = start + (horizontal ? point.dx : point.dy);
          },
          onTap: () {
            // 键盘激活没有指针坐标，按卡片中心处理。
            final position = tapPosition ?? (start + end) / 2;
            tapPosition = null;
            final choices = [
              for (final candidate in entries)
                if (candidate == entry ||
                    startOf(candidate.session) <= position &&
                        position < endOf(candidate.session))
                  candidate,
            ];
            _openEntry(context, choices, wd);
          },
        ),
      );
      return horizontal
          ? Positioned(
              left: start,
              width: end - start,
              top: 6,
              bottom: 6,
              child: card,
            )
          : Positioned(
              top: start,
              height: end - start,
              left: 2,
              right: 2,
              child: card,
            );
    }

    return [for (final entry in entries) buildCard(entry)];
  }

  Future<void> _openEntry(
    BuildContext context,
    List<_GridEntry> choices,
    int weekday,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    String description(_GridEntry entry) {
      final session = entry.session;
      return [
        if (entry.examTime case final time?)
          time
        else if (session.startClass == session.endClass)
          l10n.classPeriod(session.startClass)
        else
          l10n.classPeriodRange(session.startClass, session.endClass),
        if (session.course.teacher.isNotEmpty) session.course.teacher,
        if (session.location.isNotEmpty) session.location,
      ].join(' · ');
    }

    final selected = choices.length == 1
        ? choices.single
        : await showAppBottomSheet<_GridEntry>(
            context: context,
            builder: (sheetContext) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in choices)
                  ChevronListTile(
                    title: Text(entry.title),
                    subtitle: Text(description(entry)),
                    onTap: () => Navigator.of(sheetContext).pop(entry),
                  ),
              ],
            ),
          );
    if (selected == null || !context.mounted) return;
    await _showCourseDetail(context, selected, weekday);
  }

  /// 将考试时间（如 "12:30-17:30"）映射到课表节次
  static (int, int) _mapExamTimeToPeriods(({int start, int end}) minutes) {
    int? startPeriod;
    var endPeriod = 0;

    for (final (i, slot) in coursePeriodMinutes.indexed) {
      if (startPeriod == null && minutes.start < slot.end) {
        startPeriod = i + 1;
      }
      if (minutes.end > slot.start) {
        endPeriod = i + 1;
      }
    }

    // 完全落在课间的考试挂在下一节，晚课后挂在末节，卡片显示实际时间。
    final first = startPeriod ?? maxCoursePeriod;
    return (first, math.max(first, endPeriod));
  }

  Future<void> _showCourseDetail(
    BuildContext context,
    _GridEntry entry,
    int weekday,
  ) async {
    final session = entry.session;
    final course = session.course;
    final location = session.location;
    final l10n = AppLocalizations.of(context)!;
    final settings = AppSettingsProvider.of(context);
    final account = ApiClient.instance.studentId;
    final canHide =
        entry.examTime == null &&
        session.isCurrentWeek &&
        term.isNotEmpty &&
        account != null;
    final hide = await showHalfScreenSheet<bool>(
      context,
      builder: (controller) => Builder(
        builder: (sheetContext) => AppListView(
          controller: controller,
          children: [
            ListTile(
              title: Text(
                entry.title,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
            ),
            if (course.teacher.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.person),
                title: Text(l10n.scheduleInstructor),
                subtitle: Text(course.teacher),
              ),
            if (location.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.location_on),
                title: Text(l10n.scheduleLocation),
                subtitle: Text(location),
              ),
            if (course.credits.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.star),
                title: Text(l10n.scheduleCredits),
                subtitle: Text(course.credits),
              ),
            if (course.rawExamTime.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(l10n.scheduleExamTime),
                subtitle: Text(course.rawExamTime),
              ),
            if (course.remark.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.info),
                title: Text(l10n.scheduleNotes),
                subtitle: Text(course.remark),
              ),
            if (course.electiveType.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.category),
                title: Text(l10n.scheduleCourseType),
                subtitle: Text(course.electiveType),
              ),
            if (course.examType.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.quiz),
                title: Text(l10n.scheduleAssessment),
                subtitle: Text(course.examType),
              ),
            if (course.syllabus.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.description),
                title: Text(l10n.scheduleSyllabus),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => sheetContext.pushNamed(
                  AppRoutes.webview,
                  arguments: WebViewArgs(
                    url: course.syllabus,
                    title: l10n.scheduleSyllabus,
                  ),
                ),
              ),
            if (course.lessonplan.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.menu_book),
                title: Text(l10n.scheduleTeachingPlan),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => sheetContext.pushNamed(
                  AppRoutes.webview,
                  arguments: WebViewArgs(
                    url: course.lessonplan,
                    title: l10n.scheduleTeachingPlan,
                  ),
                ),
              ),
            if (canHide) ...[
              ListTile(
                leading: const Icon(Icons.visibility_off_outlined),
                title: Text(l10n.skipCourseSession),
                subtitle: Text(l10n.skipCourseSessionDescription),
                onTap: () => Navigator.of(sheetContext).pop(true),
              ),
            ],
          ],
        ),
      ),
    );
    if (hide != true || !canHide) return;
    settings.hideCourseSession(
      HiddenCourseSession(
        account: account,
        term: term,
        courseKey: HiddenCourseSession.keyForHiding(course),
        name: course.name,
        teacher: course.teacher,
        location: location,
        week: week,
        weekday: weekday,
        startClass: session.startClass,
        endClass: session.endClass,
      ),
    );
  }
}
