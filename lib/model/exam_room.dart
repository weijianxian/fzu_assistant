import 'package:fzu_assistant/model/course.dart';

class ExamRoomInfo {
  final String courseName;
  final String credit;
  final String teacher;
  final String date; // 2024年11月17日
  final String time; // 12:30-17:30
  final String location; // 旗山数计3-404
  final String rawExamTime;

  const ExamRoomInfo({
    required this.courseName,
    required this.credit,
    required this.teacher,
    required this.date,
    required this.time,
    required this.location,
    this.rawExamTime = '',
  });

  /// 夜间同步只更新课表。独立考场缓存可能是旧版列表，也可能包含更新时间。
  static List<ExamRoomInfo>? cachedTerm(
    Object? entry, {
    required List<Course>? courses,
    required int? coursesUpdatedAt,
  }) => cachedTermData(
    entry,
    courses: courses,
    coursesUpdatedAt: coursesUpdatedAt,
  )?.rooms;

  static ({List<ExamRoomInfo> rooms, int? updatedAt})? cachedTermData(
    Object? entry, {
    required List<Course>? courses,
    required int? coursesUpdatedAt,
  }) {
    final rows = entry is Map ? entry['rooms'] : entry;
    final updatedAt = entry is Map ? entry['updatedAt'] : null;
    final newerCourses =
        coursesUpdatedAt != null &&
        (updatedAt is! int || coursesUpdatedAt > updatedAt);
    if (rows is List && (courses == null || !newerCourses)) {
      try {
        final rooms = [
          for (final row in rows)
            ExamRoomInfo.fromJson(Map<String, dynamic>.from(row as Map)),
        ];
        if (rooms.every((room) => room.courseName.trim().isNotEmpty)) {
          return (rooms: rooms, updatedAt: updatedAt is int ? updatedAt : null);
        }
      } on TypeError {
        // 考场行损坏时改用课表，时间也必须取同一份缓存。
      }
    }
    if (courses == null) return null;
    return (
      rooms: courses.map(ExamRoomInfo.fromCourse).toList(),
      updatedAt: coursesUpdatedAt,
    );
  }

  factory ExamRoomInfo.fromCourse(Course course) {
    final raw = course.rawExamTime.trim();
    final match = RegExp(
      r'^(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})日?\s*'
      r'(\d{1,2})[:：](\d{2})\s*[-–—~至]\s*'
      r'(\d{1,2})[:：](\d{2})\s*(.*)$',
    ).firstMatch(raw.replaceAll(RegExp(r'\s+'), ' '));
    String date = '', time = '', location = '';
    if (match != null) {
      final values = [for (var i = 1; i <= 7; i++) int.parse(match[i]!)];
      final [year, month, day, startHour, startMinute, endHour, endMinute] =
          values;
      final parsedDate = DateTime.utc(year, month, day);
      if (parsedDate.year == year &&
          parsedDate.month == month &&
          parsedDate.day == day &&
          startHour < 24 &&
          endHour < 24 &&
          startMinute < 60 &&
          endMinute < 60 &&
          endHour * 60 + endMinute > startHour * 60 + startMinute) {
        date = '$year年$month月$day日';
        String pad(int value) => value.toString().padLeft(2, '0');
        time =
            '${pad(startHour)}:${pad(startMinute)}-'
            '${pad(endHour)}:${pad(endMinute)}';
        location = match[8]!.trim();
      }
    }
    return ExamRoomInfo(
      courseName: course.name,
      credit: course.credits,
      teacher: course.teacher,
      date: date,
      time: time,
      location: location,
      rawExamTime: raw,
    );
  }

  /// 旧版考场缓存的时间可能未经校验，网格和考试状态使用同一判断。
  ({int start, int end})? get minutes {
    final match = RegExp(
      r'^([01]?\d|2[0-3]):([0-5]\d)\s*[-–]\s*([01]?\d|2[0-3]):([0-5]\d)$',
    ).firstMatch(time);
    if (match == null) return null;
    final start = int.parse(match[1]!) * 60 + int.parse(match[2]!);
    final end = int.parse(match[3]!) * 60 + int.parse(match[4]!);
    return start < end ? (start: start, end: end) : null;
  }

  /// Official dates and times are Beijing wall time, independent of device zone.
  DateTime? _instant({required bool end}) {
    final dateMatch = RegExp(r'^(\d{4})年(\d{1,2})月(\d{1,2})日$')
        .firstMatch(date);
    final range = minutes;
    if (dateMatch == null || range == null) return null;
    final year = int.parse(dateMatch[1]!);
    final month = int.parse(dateMatch[2]!);
    final day = int.parse(dateMatch[3]!);
    final value = DateTime.utc(
      year,
      month,
      day,
      0,
      end ? range.end : range.start,
    );
    if (value.year != year || value.month != month || value.day != day) {
      return null;
    }
    return value.subtract(const Duration(hours: 8));
  }

  DateTime? get startTime => _instant(end: false);
  DateTime? get endTime => _instant(end: true);

  bool hasFinished(DateTime now) => endTime?.isAfter(now.toUtc()) == false;

  static List<ExamRoomInfo> sorted(
    Iterable<ExamRoomInfo> rooms,
    DateTime now,
  ) => rooms.toList()
    ..sort((a, b) {
      final aStart = a.startTime, bStart = b.startTime;
      if (aStart == null || bStart == null) {
        if (aStart != null) return -1;
        if (bStart != null) return 1;
      } else {
        final aPast = a.hasFinished(now), bPast = b.hasFinished(now);
        if (aPast != bPast) return aPast ? 1 : -1;
        final order = aPast
            ? bStart.compareTo(aStart)
            : aStart.compareTo(bStart);
        if (order != 0) return order;
      }
      return a.courseName.compareTo(b.courseName);
    });

  Map<String, dynamic> toJson() => {
    'courseName': courseName,
    'credit': credit,
    'teacher': teacher,
    'date': date,
    'time': time,
    'location': location,
    'rawExamTime': rawExamTime,
  };

  factory ExamRoomInfo.fromJson(Map<String, dynamic> json) => ExamRoomInfo(
    courseName: json['courseName'] ?? '',
    credit: json['credit'] ?? '',
    teacher: json['teacher'] ?? '',
    date: json['date'] ?? '',
    time: json['time'] ?? '',
    location: json['location'] ?? '',
    rawExamTime: json['rawExamTime'] ?? '',
  );
}
