class Chapter {
  final String id;
  final String title;
  final String description;
  final String content; // Markdown text
  final String quizId;
  final int levelRequired;

  const Chapter({
    required this.id,
    required this.title,
    required this.description,
    required this.content,
    required this.quizId,
    required this.levelRequired,
  });
}
