typedef LectureSchedule = ({
  List<LectureRegistration> available,
  List<Lecture> registered,
  Set<Lecture> cancellable,
  LectureCredits? credits,
});

typedef LectureCreditRow = ({String category, List<(String, String)> fields});

class LectureCredits {
  const LectureCredits({this.earned, this.rules, this.note = ''});
  final List<LectureCreditRow>? earned, rules;
  final String note;
}

class LectureRegistration {
  const LectureRegistration({
    required this.lecture,
    required this.registrationTime,
    required this.remainingSeats,
    required this.canRegister,
  });

  final Lecture lecture;
  final String registrationTime;
  final int? remainingSeats;
  final bool canRegister;
}

class Lecture {
  const Lecture({
    required this.category,
    required this.issueNumber,
    required this.title,
    required this.speaker,
    required this.startTime,
    required this.rawDateTime,
    required this.location,
    required this.attendanceStatus,
  });

  final String category;
  final int? issueNumber;
  final String title;
  final String speaker;

  /// UTC instant parsed from the official page's Beijing wall clock.
  /// Null means the page did not supply a valid date; retain [rawDateTime].
  final DateTime? startTime;
  final String rawDateTime;
  final String location;
  final String attendanceStatus;

  /// Beijing wall-clock components, independent of the device's time zone.
  DateTime? get beijingStartTime =>
      startTime?.toUtc().add(const Duration(hours: 8));

  bool matches(Lecture other) =>
      category == other.category &&
      issueNumber == other.issueNumber &&
      title == other.title;
}
