enum QuestionType { multipleChoice, trueFalse, fillInTheBlank }

class Question {
  final String id;
  final QuestionType type;
  final String questionText;
  final List<String> options; // Empty for fillInTheBlank
  final String correctAnswer; // Option string or exact text match
  final String explanation;
  final String? codeSnippet; // Optional code snippet to display

  const Question({
    required this.id,
    required this.type,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    this.codeSnippet,
  });
}

class Quiz {
  final String chapterId;
  final List<Question> questions;

  const Quiz({
    required this.chapterId,
    required this.questions,
  });
}
