import 'package:fzu_assistant/constants/course_periods.dart';

bool _validSlot(int week, int weekday, int first, int last) =>
    week > 0 &&
    weekday >= 1 &&
    weekday <= 7 &&
    first >= 1 &&
    first <= last &&
    last <= maxCoursePeriod;

class TermInfo {
  final List<String> terms;
  final String viewState;
  final String eventValidation;

  const TermInfo({
    required this.terms,
    required this.viewState,
    required this.eventValidation,
  });
}

class CourseScheduleRule {
  final String location;
  final int startClass;
  final int endClass;
  final int startWeek;
  final int endWeek;
  final int weekday;
  final bool single;
  final bool double;

  const CourseScheduleRule({
    required this.location,
    required this.startClass,
    required this.endClass,
    required this.startWeek,
    required this.endWeek,
    required this.weekday,
    required this.single,
    required this.double,
  });

  bool get isValid =>
      endWeek >= startWeek &&
      _validSlot(startWeek, weekday, startClass, endClass);

  Map<String, dynamic> toJson() => {
    'location': location,
    'startClass': startClass,
    'endClass': endClass,
    'startWeek': startWeek,
    'endWeek': endWeek,
    'weekday': weekday,
    'single': single,
    'double': double,
  };

  factory CourseScheduleRule.fromJson(Map<String, dynamic> json) =>
      CourseScheduleRule(
        location: json['location'] ?? '',
        startClass: json['startClass'] ?? 0,
        endClass: json['endClass'] ?? 0,
        startWeek: json['startWeek'] ?? 0,
        endWeek: json['endWeek'] ?? 0,
        weekday: json['weekday'] ?? 0,
        single: json['single'] ?? true,
        double: json['double'] ?? true,
      );
}

class CourseAdjustRule {
  final int oldWeek;
  final int oldWeekday;
  final int oldStartClass;
  final int oldEndClass;
  final bool canceled;
  final int newWeek;
  final int newWeekday;
  final int newStartClass;
  final int newEndClass;
  final String newLocation;

  const CourseAdjustRule({
    required this.oldWeek,
    required this.oldWeekday,
    required this.oldStartClass,
    required this.oldEndClass,
    this.canceled = false,
    required this.newWeek,
    required this.newWeekday,
    required this.newStartClass,
    required this.newEndClass,
    required this.newLocation,
  });

  bool get isValid =>
      _validSlot(oldWeek, oldWeekday, oldStartClass, oldEndClass) &&
      (canceled || _validSlot(newWeek, newWeekday, newStartClass, newEndClass));

  Map<String, dynamic> toJson() => {
    'oldWeek': oldWeek,
    'oldWeekday': oldWeekday,
    'oldStartClass': oldStartClass,
    'oldEndClass': oldEndClass,
    'canceled': canceled,
    'newWeek': newWeek,
    'newWeekday': newWeekday,
    'newStartClass': newStartClass,
    'newEndClass': newEndClass,
    'newLocation': newLocation,
  };

  factory CourseAdjustRule.fromJson(Map<String, dynamic> json) =>
      CourseAdjustRule(
        oldWeek: json['oldWeek'] ?? 0,
        oldWeekday: json['oldWeekday'] ?? 0,
        oldStartClass: json['oldStartClass'] ?? 0,
        oldEndClass: json['oldEndClass'] ?? 0,
        canceled: json['canceled'] ?? false,
        newWeek: json['newWeek'] ?? 0,
        newWeekday: json['newWeekday'] ?? 0,
        newStartClass: json['newStartClass'] ?? 0,
        newEndClass: json['newEndClass'] ?? 0,
        newLocation: json['newLocation'] ?? '',
      );
}

class Course {
  final String type;
  final String name;
  final String credits;
  final String electiveType;
  final String examType;
  final String teacher;
  final List<CourseScheduleRule> scheduleRules;
  final List<CourseAdjustRule> adjustRules;
  final String rawExamTime;
  final String remark;
  final String syllabus;
  final String lessonplan;

  const Course({
    required this.type,
    required this.name,
    required this.credits,
    required this.electiveType,
    required this.examType,
    required this.teacher,
    required this.scheduleRules,
    required this.adjustRules,
    required this.rawExamTime,
    required this.remark,
    this.syllabus = '',
    this.lessonplan = '',
  });

  static ({List<Course> courses, int? updatedAt})? cachedTerm(Object? entry) {
    if (entry is! Map || entry['courses'] is! List) return null;
    final timestamp = entry['updatedAt'];
    final rows = entry['courses'] as List;
    try {
      final courses = <Course>[];
      for (final row in rows) {
        final course = Course.fromJson(Map<String, dynamic>.from(row as Map));
        // 旧数据缺字段时 fromJson 可能将节次补为 0。损坏的学期不能替换日历。
        if (course.name.trim().isEmpty ||
            course.scheduleRules.any((rule) => !rule.isValid) ||
            course.adjustRules.any((rule) => !rule.isValid)) {
          return null;
        }
        courses.add(course);
      }
      return (
        courses: courses,
        updatedAt: switch (timestamp) {
          int milliseconds => milliseconds,
          String text when RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(text) =>
            DateTime.tryParse(text)?.millisecondsSinceEpoch,
          _ => null,
        },
      );
    } on TypeError {
      // 无法还原的旧课表不应阻止读取独立考场缓存或重新联网。
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'name': name,
    'credits': credits,
    'electiveType': electiveType,
    'examType': examType,
    'teacher': teacher,
    'scheduleRules': scheduleRules.map((r) => r.toJson()).toList(),
    'adjustRules': adjustRules.map((r) => r.toJson()).toList(),
    'rawExamTime': rawExamTime,
    'remark': remark,
    'syllabus': syllabus,
    'lessonplan': lessonplan,
  };

  factory Course.fromJson(Map<String, dynamic> json) => Course(
    type: json['type'] ?? '',
    name: json['name'] ?? '',
    credits: json['credits'] ?? '',
    electiveType: json['electiveType'] ?? '',
    examType: json['examType'] ?? '',
    teacher: json['teacher'] ?? '',
    scheduleRules:
        (json['scheduleRules'] as List?)
            ?.map((r) => CourseScheduleRule.fromJson(r))
            .toList() ??
        [],
    adjustRules:
        (json['adjustRules'] as List?)
            ?.map((r) => CourseAdjustRule.fromJson(r))
            .toList() ??
        [],
    rawExamTime: json['rawExamTime'] ?? '',
    remark: json['remark'] ?? '',
    syllabus: json['syllabus'] ?? '',
    lessonplan: json['lessonplan'] ?? '',
  );
}
