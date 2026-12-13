import 'package:fzu_assistant/constants/course_periods.dart';
import 'package:fzu_assistant/model/course.dart';
import 'package:fzu_assistant/model/hidden_course_session.dart';

export 'package:fzu_assistant/constants/course_periods.dart';

class CourseSession {
  final Course course;
  final int startClass;
  final int endClass;
  final String location;
  final bool adjusted;
  final bool isCurrentWeek;

  const CourseSession({
    required this.course,
    required this.startClass,
    required this.endClass,
    required this.location,
    required this.adjusted,
    this.isCurrentWeek = true,
  });
}

abstract final class CourseSessions {
  static List<CourseSession> forDay({
    required List<Course> courses,
    required int week,
    required int weekday,
    required bool autoAdjust,
    bool showNonCurrentWeekCourses = false,
    String account = '',
    String term = '',
    List<HiddenCourseSession> hiddenSessions = const [],
  }) {
    final sessions = <CourseSession>[];
    final otherWeekSessions = <CourseSession>[];
    final hiddenSlots = {
      for (final hidden in hiddenSessions)
        if (hidden.account == account &&
            hidden.term == term &&
            hidden.week == week &&
            hidden.weekday == weekday)
          (hidden.matchingCourseKey, hidden.startClass, hidden.endClass),
    };

    for (final course in courses) {
      final canceledSlots = <(int, int)>[];
      final adjustedSlots = <CourseAdjustRule>[];

      if (autoAdjust) {
        for (final adjustment in course.adjustRules) {
          if (adjustment.oldWeek == week && adjustment.oldWeekday == weekday) {
            canceledSlots.add((
              adjustment.oldStartClass,
              adjustment.oldEndClass,
            ));
          }
          if (adjustment.newWeek == week &&
              adjustment.newWeekday == weekday &&
              !adjustment.canceled) {
            adjustedSlots.add(adjustment);
          }
        }
      }

      for (final rule in course.scheduleRules) {
        if (rule.weekday != weekday) continue;
        final isCurrentWeek =
            rule.startWeek <= week &&
            rule.endWeek >= week &&
            !(rule.single && !rule.double && week.isEven) &&
            !(rule.double && !rule.single && week.isOdd);
        if (!isCurrentWeek && !showNonCurrentWeekCourses) continue;
        if (rule.startClass < 1 ||
            rule.startClass > maxCoursePeriod ||
            rule.endClass < rule.startClass) {
          continue;
        }

        final isCanceled = canceledSlots.any(
          (slot) => rule.startClass == slot.$1 && rule.endClass == slot.$2,
        );
        if (isCanceled) continue;

        (isCurrentWeek ? sessions : otherWeekSessions).add(
          CourseSession(
            course: course,
            startClass: rule.startClass,
            endClass: rule.endClass.clamp(1, maxCoursePeriod),
            location: rule.location,
            adjusted: false,
            isCurrentWeek: isCurrentWeek,
          ),
        );
      }

      for (final adjustment in adjustedSlots) {
        if (adjustment.newStartClass < 1 ||
            adjustment.newStartClass > maxCoursePeriod ||
            adjustment.newEndClass < adjustment.newStartClass) {
          continue;
        }
        sessions.add(
          CourseSession(
            course: course,
            startClass: adjustment.newStartClass,
            endClass: adjustment.newEndClass.clamp(1, maxCoursePeriod),
            location: adjustment.newLocation,
            adjusted: true,
          ),
        );
      }
    }

    if (hiddenSlots.isNotEmpty) {
      bool isHidden(CourseSession session) => hiddenSlots.contains((
        HiddenCourseSession.keyForHiding(session.course),
        session.startClass,
        session.endClass,
      ));
      sessions.removeWhere(isHidden);
      otherWeekSessions.removeWhere(isHidden);
    }

    // 本周课程和调入课程优先；非本周课程仅填充空闲时段。
    for (final session in otherWeekSessions) {
      if (sessions.any(
        (existing) =>
            existing.startClass <= session.endClass &&
            existing.endClass >= session.startClass,
      )) {
        continue;
      }
      sessions.add(session);
    }

    sessions.sort((a, b) {
      final byStart = a.startClass.compareTo(b.startClass);
      if (byStart != 0) return byStart;
      return a.endClass.compareTo(b.endClass);
    });
    return sessions;
  }
}
