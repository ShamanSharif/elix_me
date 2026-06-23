class UserProgress {
  final int xp;
  final int level;
  final int streak;
  final List<String> completedChapterIds;
  final String lastActiveDate; // YYYY-MM-DD format

  UserProgress({
    required this.xp,
    required this.level,
    required this.streak,
    required this.completedChapterIds,
    required this.lastActiveDate,
  });

  UserProgress copyWith({
    int? xp,
    int? level,
    int? streak,
    List<String>? completedChapterIds,
    String? lastActiveDate,
  }) {
    return UserProgress(
      xp: xp ?? this.xp,
      level: level ?? this.level,
      streak: streak ?? this.streak,
      completedChapterIds: completedChapterIds ?? this.completedChapterIds,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'xp': xp,
      'level': level,
      'streak': streak,
      'completedChapterIds': completedChapterIds,
      'lastActiveDate': lastActiveDate,
    };
  }

  factory UserProgress.fromJson(Map<String, dynamic> json) {
    return UserProgress(
      xp: json['xp'] as int? ?? 0,
      level: json['level'] as int? ?? 1,
      streak: json['streak'] as int? ?? 0,
      completedChapterIds: List<String>.from(json['completedChapterIds'] ?? []),
      lastActiveDate: json['lastActiveDate'] as String? ?? '',
    );
  }

  factory UserProgress.initial() {
    return UserProgress(
      xp: 0,
      level: 1,
      streak: 0,
      completedChapterIds: [],
      lastActiveDate: '',
    );
  }
}
