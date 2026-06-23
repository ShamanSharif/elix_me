import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/quiz_provider.dart';
import '../models/quiz.dart';

class QuizView extends ConsumerStatefulWidget {
  final String chapterId;

  const QuizView({
    super.key,
    required this.chapterId,
  });

  @override
  ConsumerState<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends ConsumerState<QuizView> {
  final TextEditingController _fillController = TextEditingController();

  @override
  void dispose() {
    _fillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quizState = ref.watch(quizStateProvider(widget.chapterId));
    final notifier = ref.read(quizStateProvider(widget.chapterId).notifier);

    if (quizState.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz Error')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No quiz questions configured for this chapter.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    if (quizState.isQuizCompleted) {
      return _buildResultsScreen(context, quizState, notifier);
    }

    final question = quizState.currentQuestion;
    final totalQuestions = quizState.questions.length;
    final progressVal = (quizState.currentQuestionIndex) / totalQuestions;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Custom Header / Progress Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        _showExitWarning(context);
                      },
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progressVal,
                          minHeight: 8,
                          backgroundColor: AppTheme.darkCard,
                          color: AppTheme.neonGreen,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${quizState.currentQuestionIndex + 1}/$totalQuestions',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ),

              // Question body
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card containing the question
                      Card(
                        color: AppTheme.darkCard,
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.deepPurple.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppTheme.accentPurple, width: 1),
                                ),
                                child: Text(
                                  question.type == QuestionType.multipleChoice
                                      ? 'Multiple Choice'
                                      : (question.type == QuestionType.trueFalse ? 'True / False' : 'Code Fill-In'),
                                  style: const TextStyle(
                                    color: AppTheme.accentPurple,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                question.questionText,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      height: 1.4,
                                    ),
                              ),
                              if (question.codeSnippet != null) ...[
                                const SizedBox(height: 16),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFF2C2454)),
                                  ),
                                  child: Text(
                                    question.codeSnippet!,
                                    style: const TextStyle(
                                      fontFamily: 'Courier New',
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Input elements depending on type
                      if (question.type == QuestionType.fillInTheBlank)
                        _buildFillInTheBlankInput(context, quizState, notifier)
                      else
                        _buildChoiceSelectorList(context, question, quizState, notifier),

                      // Feedback Card (Correct / Incorrect)
                      if (quizState.isAnswerChecked) ...[
                        const SizedBox(height: 24),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: quizState.isCorrect
                                ? AppTheme.mintGreen.withOpacity(0.08)
                                : AppTheme.errorRed.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: quizState.isCorrect ? AppTheme.mintGreen : AppTheme.errorRed,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    quizState.isCorrect ? Icons.check_circle : Icons.cancel,
                                    color: quizState.isCorrect ? AppTheme.mintGreen : AppTheme.errorRed,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    quizState.isCorrect ? 'Correct Answer!' : 'Incorrect Answer',
                                    style: TextStyle(
                                      color: quizState.isCorrect ? AppTheme.mintGreen : AppTheme.errorRed,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Correct: ${question.correctAnswer}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                question.explanation,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Sticky footer Actions button
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  color: AppTheme.darkCard,
                  border: Border(
                    top: BorderSide(color: Color(0xFF2C2454), width: 1),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _canProceed(quizState) ? AppTheme.deepPurple : Colors.grey[800],
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _canProceed(quizState)
                        ? () {
                            if (!quizState.isAnswerChecked) {
                              if (question.type == QuestionType.fillInTheBlank) {
                                notifier.selectAnswer(_fillController.text);
                              }
                              notifier.checkAnswer();
                            } else {
                              _fillController.clear();
                              final leveledUp = notifier.nextQuestion();
                              if (leveledUp) {
                                _showLevelUpDialog(context);
                              }
                            }
                          }
                        : null,
                    child: Text(
                      !quizState.isAnswerChecked ? 'Verify Answer' : 'Continue',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _canProceed(QuizState state) {
    if (state.isAnswerChecked) return true;
    if (state.currentQuestion.type == QuestionType.fillInTheBlank) {
      return true; // We fetch text from controller on submit
    }
    return state.selectedAnswer != null;
  }

  Widget _buildChoiceSelectorList(
    BuildContext context,
    Question question,
    QuizState state,
    QuizNotifier notifier,
  ) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: question.options.length,
      itemBuilder: (context, index) {
        final option = question.options[index];
        final isSelected = state.selectedAnswer == option;
        
        Color cardColor = AppTheme.darkCard;
        Color borderColor = const Color(0xFF2C2454);

        if (state.isAnswerChecked) {
          if (option == question.correctAnswer) {
            borderColor = AppTheme.mintGreen;
            cardColor = AppTheme.mintGreen.withOpacity(0.05);
          } else if (isSelected) {
            borderColor = AppTheme.errorRed;
            cardColor = AppTheme.errorRed.withOpacity(0.05);
          }
        } else if (isSelected) {
          borderColor = AppTheme.accentPurple;
          cardColor = AppTheme.deepPurple.withOpacity(0.15);
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: InkWell(
            onTap: state.isAnswerChecked ? null : () => notifier.selectAnswer(option),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor, width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppTheme.accentPurple : AppTheme.textSecondary,
                        width: 2,
                      ),
                      color: isSelected ? AppTheme.accentPurple : Colors.transparent,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 14)
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      option,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFillInTheBlankInput(
    BuildContext context,
    QuizState state,
    QuizNotifier notifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Type the correct symbol/word below:',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _fillController,
          enabled: !state.isAnswerChecked,
          style: const TextStyle(
            fontFamily: 'Courier New',
            fontSize: 16,
            color: Colors.white,
          ),
          decoration: InputDecoration(
            hintText: 'e.g. | or reason',
            hintStyle: const TextStyle(color: Colors.white24),
            fillColor: AppTheme.darkCard,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF2C2454)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.accentPurple, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsScreen(BuildContext context, QuizState state, QuizNotifier notifier) {
    final double passPercent = state.score / state.questions.length;
    final bool passed = passPercent >= 0.5;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: passed ? AppTheme.mintGreen.withOpacity(0.1) : AppTheme.errorRed.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                passed ? Icons.emoji_events : Icons.sentiment_dissatisfied,
                color: passed ? AppTheme.neonGreen : AppTheme.errorRed,
                size: 80,
              ),
            ),
            const SizedBox(height: 32),

            // Heading
            Text(
              passed ? 'Quiz Completed!' : 'Try Again!',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              passed
                  ? 'Great job! You\'ve mastered this topic.'
                  : 'You need at least 50% score to pass this chapter.',
              style: const TextStyle(color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Score card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF2C2454)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      const Text(
                        'SCORE',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.score} / ${state.questions.length}',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Container(width: 1, height: 40, color: const Color(0xFF2C2454)),
                  Column(
                    children: [
                      const Text(
                        'XP REWARD',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        passed ? '+100 XP' : '0 XP',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: passed ? AppTheme.neonGreen : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),

            // Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40.0),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF2C2454)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        notifier.resetQuiz();
                      },
                      child: const Text('Retry', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.deepPurple,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        context.pop();
                      },
                      child: const Text('Back to Chapter', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showExitWarning(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit Quiz?'),
        content: const Text('Are you sure you want to exit? Your current progress in this quiz will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.pop();
            },
            child: const Text('Exit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showLevelUpDialog(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Level Up',
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (ctx, anim1, anim2) => Container(),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curveValue = Curves.elasticOut.transform(anim1.value);
        return Transform.scale(
          scale: curveValue,
          child: Opacity(
            opacity: anim1.value,
            child: AlertDialog(
              backgroundColor: AppTheme.darkCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: AppTheme.neonGreen, width: 2),
              ),
              title: const Center(
                child: Text(
                  '🎉 LEVEL UP! 🎉',
                  style: TextStyle(
                    color: AppTheme.neonGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 26,
                  ),
                ),
              ),
              content: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.star,
                    color: AppTheme.neonGreen,
                    size: 80,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Congratulations!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'You have advanced to a new level and unlocked new chapters in the curriculum!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
              actions: [
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonGreen,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Awesome!', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
