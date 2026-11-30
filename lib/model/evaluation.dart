typedef TextbookEvaluation = ({String courseName, Uri form});
typedef PendingEvaluations = ({
  List<EvaluationTeacher> teachers,
  List<TextbookEvaluation> textbooks,
});

class EvaluationTeacher {
  final String courseName;
  final String teacherName;
  final Map<String, String> params;

  const EvaluationTeacher({
    required this.courseName,
    required this.teacherName,
    required this.params,
  });
}
