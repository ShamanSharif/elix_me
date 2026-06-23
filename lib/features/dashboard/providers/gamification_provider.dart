import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_progress.dart';

final gamificationProvider = NotifierProvider<GamificationNotifier, UserProgress>(() {
  return GamificationNotifier();
});

class GamificationNotifier extends Notifier<UserProgress> {
  @override
  UserProgress build() {
    _loadProgress();
    return UserProgress.initial();
  }

  static const String _storageKey = 'user_progress';

  // Calculate XP required for the current level to reach the next
  int xpNeededForNextLevel(int currentLevel) {
    return currentLevel * 150;
  }

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dataStr = prefs.getString(_storageKey);
      if (dataStr != null) {
        final Map<String, dynamic> json = jsonDecode(dataStr);
        state = UserProgress.fromJson(json);
      }
      _checkAndUpdateStreak();
    } catch (_) {
      // Fallback if preferences fail
    }
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dataStr = jsonEncode(state.toJson());
      await prefs.setString(_storageKey, dataStr);
    } catch (_) {}
  }

  // Add XP and handle potential multiple level-ups
  bool addXp(int amount) {
    int currentXp = state.xp + amount;
    int currentLevel = state.level;
    bool leveledUp = false;

    while (currentXp >= xpNeededForNextLevel(currentLevel)) {
      currentXp -= xpNeededForNextLevel(currentLevel);
      currentLevel++;
      leveledUp = true;
    }

    state = state.copyWith(xp: currentXp, level: currentLevel);
    _saveProgress();
    return leveledUp;
  }

  // Complete a chapter, award XP
  bool completeChapter(String chapterId) {
    if (state.completedChapterIds.contains(chapterId)) {
      return false; // Already completed, no double rewards
    }

    final updatedChapters = List<String>.from(state.completedChapterIds)..add(chapterId);
    state = state.copyWith(completedChapterIds: updatedChapters);
    
    // Reward 100 XP for completing a chapter
    final leveledUp = addXp(100);
    _saveProgress();
    return leveledUp;
  }

  // Handle streak updates based on active dates
  void _checkAndUpdateStreak() {
    final today = DateTime.now();
    final todayStr = _formatDate(today);

    if (state.lastActiveDate == todayStr) {
      return; // Already active today, streak is safe
    }

    if (state.lastActiveDate.isEmpty) {
      // First time using the app
      state = state.copyWith(streak: 1, lastActiveDate: todayStr);
    } else {
      final lastActive = DateTime.tryParse(state.lastActiveDate);
      if (lastActive != null) {
        final difference = today.difference(DateTime(lastActive.year, lastActive.month, lastActive.day)).inDays;
        
        if (difference == 1) {
          // Active on consecutive day
          state = state.copyWith(streak: state.streak + 1, lastActiveDate: todayStr);
        } else if (difference > 1) {
          // Streak broken
          state = state.copyWith(streak: 1, lastActiveDate: todayStr);
        } else {
          // Date is in the past (e.g. system clock change), just keep the active date
          state = state.copyWith(lastActiveDate: todayStr);
        }
      } else {
        state = state.copyWith(streak: 1, lastActiveDate: todayStr);
      }
    }
    _saveProgress();
  }

  // Format date helper
  String _formatDate(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  // Reset progress for debugging/testing
  Future<void> resetProgress() async {
    state = UserProgress.initial();
    await _saveProgress();
    _checkAndUpdateStreak();
  }
}
