import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../dashboard/providers/gamification_provider.dart';
import '../providers/chapters_repository.dart';
import '../models/chapter.dart';

class ChaptersListView extends ConsumerWidget {
  const ChaptersListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProgress = ref.watch(gamificationProvider);
    final chapters = ref.watch(chaptersListProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Curriculum',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Unlock chapters as you level up. Level ${userProgress.level}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),

              // Chapter Nodes List
              Expanded(
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  itemCount: chapters.length,
                  itemBuilder: (context, index) {
                    final chapter = chapters[index];
                    final isLocked = userProgress.level < chapter.levelRequired;
                    final isCompleted = userProgress.completedChapterIds.contains(chapter.id);
                    
                    return _buildChapterTimelineNode(
                      context,
                      chapter: chapter,
                      isLocked: isLocked,
                      isCompleted: isCompleted,
                      isLast: index == chapters.length - 1,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChapterTimelineNode(
    BuildContext context, {
    required Chapter chapter,
    required bool isLocked,
    required bool isCompleted,
    required bool isLast,
  }) {
    Color indicatorColor = AppTheme.deepPurple;
    IconData nodeIcon = Icons.lock_open;

    if (isLocked) {
      indicatorColor = const Color(0xFF2C2454);
      nodeIcon = Icons.lock_outline;
    } else if (isCompleted) {
      indicatorColor = AppTheme.neonGreen;
      nodeIcon = Icons.check;
    } else {
      indicatorColor = AppTheme.accentPurple;
      nodeIcon = Icons.play_arrow_rounded;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left Timeline Graphics
          Column(
            children: [
              // Circle Node
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isLocked ? AppTheme.darkCard : indicatorColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: indicatorColor,
                    width: 2,
                  ),
                  boxShadow: isLocked
                      ? []
                      : [
                          BoxShadow(
                            color: indicatorColor.withOpacity(0.4),
                            blurRadius: 10,
                          )
                        ],
                ),
                child: Icon(
                  nodeIcon,
                  color: isLocked ? AppTheme.textSecondary : (isCompleted ? AppTheme.neonGreen : Colors.white),
                  size: 20,
                ),
              ),
              // Line
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLocked ? const Color(0xFF2C2454) : AppTheme.deepPurple,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          // Content Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: GestureDetector(
                onTap: () {
                  if (isLocked) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Unlock this chapter by reaching Level ${chapter.levelRequired}!',
                        ),
                        backgroundColor: AppTheme.obsidianBlack,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  } else {
                    context.push('/chapters/${chapter.id}');
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isLocked ? AppTheme.darkCard.withOpacity(0.5) : AppTheme.darkCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isCompleted
                          ? AppTheme.neonGreen.withOpacity(0.3)
                          : (isLocked ? const Color(0xFF20174D) : const Color(0xFF2C2454)),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              chapter.title,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: isLocked ? AppTheme.textSecondary : Colors.white,
                                  ),
                            ),
                          ),
                          if (isCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.neonGreen.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'COMPLETED',
                                style: TextStyle(
                                  color: AppTheme.neonGreen,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )
                          else if (isLocked)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'REQ Lvl ${chapter.levelRequired}',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        chapter.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: isLocked ? AppTheme.textSecondary.withOpacity(0.5) : AppTheme.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
