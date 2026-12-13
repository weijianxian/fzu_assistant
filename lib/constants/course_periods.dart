const coursePeriodTimes = [
  ('8:20', '9:05'),
  ('9:15', '10:00'),
  ('10:20', '11:05'),
  ('11:15', '12:00'),
  ('14:00', '14:45'),
  ('14:55', '15:40'),
  ('15:50', '16:35'),
  ('16:45', '17:30'),
  ('19:00', '19:45'),
  ('19:55', '20:40'),
  ('20:50', '21:35'),
];

final maxCoursePeriod = coursePeriodTimes.length;

int _minutes(String time) {
  final parts = time.split(':');
  return int.parse(parts.first) * 60 + int.parse(parts.last);
}

final coursePeriodMinutes = List<({int start, int end})>.unmodifiable([
  for (final (start, end) in coursePeriodTimes)
    (start: _minutes(start), end: _minutes(end)),
]);

/// 按校历中的北京时间日期和节次，返回对应的 UTC 时刻。
DateTime coursePeriodInstant(DateTime day, int period, {required bool end}) {
  final times = coursePeriodMinutes[period - 1];
  return DateTime.utc(day.year, day.month, day.day)
      .add(Duration(minutes: end ? times.end : times.start))
      .subtract(const Duration(hours: 8));
}
