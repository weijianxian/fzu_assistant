typedef TextbookEvaluation = ({String courseName, Uri form});

enum TextbookDimension {
  alignment(1),
  suitability(2),
  editing(3),
  price(4),
  overall(5);

  const TextbookDimension(this.fieldNumber);
  final int fieldNumber;
}

enum TextbookRating {
  verySatisfied('非常满意'),
  satisfied('满意'),
  mostlySatisfied('基本满意'),
  dissatisfied('不满意');

  const TextbookRating(this.formValue);
  final String formValue;
}

class TextbookFeedback {
  const TextbookFeedback({this.ratings = const {}, this.suggestion = ''});

  final Map<TextbookDimension, TextbookRating> ratings;
  final String suggestion;
  bool get complete => TextbookDimension.values.every(ratings.containsKey);
}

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
