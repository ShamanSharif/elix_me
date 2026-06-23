import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/providers/gamification_provider.dart';
import '../models/quiz.dart';

class QuizState {
  final List<Question> questions;
  final int currentQuestionIndex;
  final String? selectedAnswer;
  final bool isAnswerChecked;
  final bool isCorrect;
  final int score;
  final bool isQuizCompleted;

  QuizState({
    required this.questions,
    this.currentQuestionIndex = 0,
    this.selectedAnswer,
    this.isAnswerChecked = false,
    this.isCorrect = false,
    this.score = 0,
    this.isQuizCompleted = false,
  });

  Question get currentQuestion => questions[currentQuestionIndex];

  QuizState copyWith({
    List<Question>? questions,
    int? currentQuestionIndex,
    String? selectedAnswer,
    bool? isAnswerChecked,
    bool? isCorrect,
    int? score,
    bool? isQuizCompleted,
  }) {
    return QuizState(
      questions: questions ?? this.questions,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      selectedAnswer: selectedAnswer,
      isAnswerChecked: isAnswerChecked ?? this.isAnswerChecked,
      isCorrect: isCorrect ?? this.isCorrect,
      score: score ?? this.score,
      isQuizCompleted: isQuizCompleted ?? this.isQuizCompleted,
    );
  }
}

// family provider parameter: chapterId
final quizStateProvider = NotifierProvider.family<QuizNotifier, QuizState, String>(
  QuizNotifier.new,
);

class QuizNotifier extends Notifier<QuizState> {
  final String chapterId;

  QuizNotifier(this.chapterId);

  @override
  QuizState build() {
    final questions = _mockQuizzes[chapterId]?.questions ?? [];
    return QuizState(questions: questions);
  }

  void selectAnswer(String answer) {
    if (state.isAnswerChecked) return;
    state = state.copyWith(selectedAnswer: answer);
  }

  void checkAnswer() {
    if (state.selectedAnswer == null || state.isAnswerChecked) return;
    final currentQ = state.currentQuestion;
    final isCorrect = state.selectedAnswer!.trim().toLowerCase() == currentQ.correctAnswer.trim().toLowerCase();

    state = state.copyWith(
      isAnswerChecked: true,
      isCorrect: isCorrect,
      score: isCorrect ? state.score + 1 : state.score,
    );
  }

  // Returns true if chapter completed and awarded XP, false otherwise
  bool nextQuestion() {
    if (state.currentQuestionIndex < state.questions.length - 1) {
      state = state.copyWith(
        currentQuestionIndex: state.currentQuestionIndex + 1,
        selectedAnswer: null,
        isAnswerChecked: false,
        isCorrect: false,
      );
      return false;
    } else {
      state = state.copyWith(isQuizCompleted: true);
      
      // Award XP for quiz completion if score is high (e.g., > 50%)
      final total = state.questions.length;
      final passPercentage = (state.score / total);
      
      if (passPercentage >= 0.5) {
        // Complete chapter & award XP in the dashboard provider
        final leveledUp = ref.read(gamificationProvider.notifier).completeChapter(chapterId);
        return leveledUp;
      }
      return false;
    }
  }

  void resetQuiz() {
    state = QuizState(questions: state.questions);
  }
}

// Mock database of quizzes
final Map<String, Quiz> _mockQuizzes = {
  'basic-types': const Quiz(
    chapterId: 'basic-types',
    questions: [
      Question(
        id: 'bt-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which of the following is a valid Atom in Elixir?',
        options: ['ok', ':ok', 'ok:', '@ok'],
        correctAnswer: ':ok',
        explanation: 'Atoms are constants whose name is their value, prefixed by a colon `:`.',
      ),
      Question(
        id: 'bt-q2',
        type: QuestionType.trueFalse,
        questionText: 'In Elixir, the booleans true and false are actually Atoms under the hood.',
        options: ['True', 'False'],
        correctAnswer: 'True',
        explanation: 'Yes! `true` is syntactic sugar for `:true` and `false` is syntactic sugar for `:false`.',
      ),
      Question(
        id: 'bt-q3',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the cons operator to prepend 0 to the list.',
        options: [],
        correctAnswer: '|',
        codeSnippet: 'list = [1, 2]\nnew_list = [0 ___ list]',
        explanation: 'The vertical bar `|` represents the cons operator used to separate the head and the tail in lists, e.g. `[head | tail]`.',
      ),
    ],
  ),
  'pattern-matching': const Quiz(
    chapterId: 'pattern-matching',
    questions: [
      Question(
        id: 'pm-q1',
        type: QuestionType.multipleChoice,
        questionText: 'What is the purpose of the `=` operator in Elixir?',
        options: ['Variable Assignment only', 'Pattern Matching', 'Pointer Allocation', 'Arithmetic evaluation'],
        correctAnswer: 'Pattern Matching',
        explanation: 'The `=` operator in Elixir is the match operator, which matches structures and binds variables.',
      ),
      Question(
        id: 'pm-q2',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the pattern match expression to bind the variable "reason".',
        options: [],
        correctAnswer: 'reason',
        codeSnippet: '{:error, ___} = {:error, "Connection closed"}',
        explanation: 'By writing `reason` in the second element slot, Elixir matches the tuple structure and binds the value "Connection closed" to `reason`.',
      ),
      Question(
        id: 'pm-q3',
        type: QuestionType.multipleChoice,
        questionText: 'Which operator is used to match against an existing variable\'s value without re-binding it?',
        options: ['^ (Pin)', '~ (Tilde)', '= (Match)', '& (Capture)'],
        correctAnswer: '^ (Pin)',
        explanation: 'The pin operator `^` prevents re-binding. It asserts that the matched value matches the current value of that variable.',
      ),
    ],
  ),
  'recursion': const Quiz(
    chapterId: 'recursion',
    questions: [
      Question(
        id: 'rec-q1',
        type: QuestionType.trueFalse,
        questionText: 'Because variables are immutable, Elixir lacks traditional loops like for/while and relies on recursion.',
        options: ['True', 'False'],
        correctAnswer: 'True',
        explanation: 'Without mutable variables, standard loops cannot counter index state, so recursion is the standard way to loop.',
      ),
      Question(
        id: 'rec-q2',
        type: QuestionType.multipleChoice,
        questionText: 'What optimization allows recursive calls to reuse the stack frame and avoid StackOverflow errors?',
        options: ['Lazy Evaluation', 'Tail Call Optimization', 'Concurrent Spawning', 'Stack Inlining'],
        correctAnswer: 'Tail Call Optimization',
        explanation: 'Tail Call Optimization (TCO) optimizes the call stack when the recursive call is the final operation of the function.',
      ),
    ],
  ),
  'otp': const Quiz(
    chapterId: 'otp',
    questions: [
      Question(
        id: 'otp-q1',
        type: QuestionType.multipleChoice,
        questionText: 'What function is used to spawn a concurrent process?',
        options: ['spawn/1', 'process/1', 'fork/1', 'thread/1'],
        correctAnswer: 'spawn/1',
        explanation: '`spawn/1` starts a lightweight process executing the provided function and returns its Process Identifier (PID).',
      ),
      Question(
        id: 'otp-q2',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the syntax to send a message to the current process.',
        options: [],
        correctAnswer: 'send',
        codeSnippet: '___(self(), {:ok, "data"})',
        explanation: '`send/2` sends messages asynchronously to a process PID.',
      ),
    ],
  ),
  'modules-functions': const Quiz(
    chapterId: 'modules-functions',
    questions: [
      Question(
        id: 'mf-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which keyword is used to define a private function inside a module?',
        options: ['defp', 'defprivate', 'private def', 'def -p'],
        correctAnswer: 'defp',
        explanation: '`defp` defines a private function which is only accessible within the module it is declared in.',
      ),
      Question(
        id: 'mf-q2',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the capture operator syntax to capture the standard function is_atom/1.',
        options: [],
        correctAnswer: '/1',
        codeSnippet: 'fun = &is_atom___',
        explanation: 'The capture operator `&` followed by the function name and arity `/1` captures a reference to the function.',
      ),
      Question(
        id: 'mf-q3',
        type: QuestionType.trueFalse,
        questionText: 'In Elixir, function default arguments are defined using the double backslash operator (\\\\).',
        options: ['True', 'False'],
        correctAnswer: 'True',
        explanation: 'Yes, default values are declared with `\\\\`, e.g. `def greet(name \\\\ "World")`.',
      ),
    ],
  ),
  'control-flow': const Quiz(
    chapterId: 'control-flow',
    questions: [
      Question(
        id: 'cf-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which control flow structure matches a value against a series of patterns?',
        options: ['case', 'cond', 'if', 'unless'],
        correctAnswer: 'case',
        explanation: '`case` compares the output of an expression against multiple patterns sequentially.',
      ),
      Question(
        id: 'cf-q2',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the fallback condition in the cond block.',
        options: [],
        correctAnswer: 'true',
        codeSnippet: 'cond do\n  2 + 2 == 5 -> "No"\n  ___ -> "Fallback default"\nend',
        explanation: 'In a `cond` block, conditions are evaluated. Since `true` always evaluates to true, it is used as the fallback case.',
      ),
      Question(
        id: 'cf-q3',
        type: QuestionType.multipleChoice,
        questionText: 'Which macro allows chaining matches and returning the first non-matching term inside an else block?',
        options: ['with', 'case', 'cond', 'try'],
        correctAnswer: 'with',
        explanation: 'The `with` macro evaluates clauses and halts at the first mismatch, returning it or routing it to the `else` block.',
      ),
    ],
  ),
  'structs-maps': const Quiz(
    chapterId: 'structs-maps',
    questions: [
      Question(
        id: 'sm-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which keyword defines default fields for custom structures inside a module?',
        options: ['defstruct', 'struct', 'defschema', 'defmap'],
        correctAnswer: 'defstruct',
        explanation: '`defstruct` defines fields and default values for a struct.',
      ),
      Question(
        id: 'sm-q2',
        type: QuestionType.trueFalse,
        questionText: 'Unlike maps, a struct guarantees compile-time keys, meaning you cannot add arbitrary new keys to a struct instance.',
        options: ['True', 'False'],
        correctAnswer: 'True',
        explanation: 'Struct keys are static and defined inside the module. Any attempt to add a non-existing key triggers a compilation error.',
      ),
      Question(
        id: 'sm-q3',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the syntax to update the key "age" in a map or struct.',
        options: [],
        correctAnswer: '|',
        codeSnippet: 'user = %{name: "Alice", age: 30}\nupdated_user = %{user ___ age: 31}',
        explanation: 'The vertical pipe `|` operator is used to modify existing keys in maps and structs.',
      ),
    ],
  ),
  'enums-keywords': const Quiz(
    chapterId: 'enums-keywords',
    questions: [
      Question(
        id: 'ek-q1',
        type: QuestionType.multipleChoice,
        questionText: 'What is a Keyword List in Elixir?',
        options: [
          'A list of 2-item tuples where the first item is an atom',
          'A map that holds only strings',
          'A list of keywords parsed from file',
          'A hash map with order constraints'
        ],
        correctAnswer: 'A list of 2-item tuples where the first item is an atom',
        explanation: 'Keyword lists are lists of key-value tuples, commonly written as `[key: value, key2: value2]`.',
      ),
      Question(
        id: 'ek-q2',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the anonymous function inside Enum.map to double each list item.',
        options: [],
        correctAnswer: 'x * 2',
        codeSnippet: 'Enum.map([1, 2, 3], fn x -> ___ end)',
        explanation: 'The anonymous function takes a list element `x` and returns `x * 2`.',
      ),
      Question(
        id: 'ek-q3',
        type: QuestionType.trueFalse,
        questionText: 'The Stream module is lazy (prepares but delays execution), whereas the Enum module is eager.',
        options: ['True', 'False'],
        correctAnswer: 'True',
        explanation: 'Correct. Stream prepares calculations which are only fully evaluated when piped into an Enum collector.',
      ),
    ],
  ),
  'agent-genserver': const Quiz(
    chapterId: 'agent-genserver',
    questions: [
      Question(
        id: 'ag-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which callback handles synchronous messages in a GenServer process?',
        options: ['handle_call/3', 'handle_cast/2', 'handle_info/2', 'init/1'],
        correctAnswer: 'handle_call/3',
        explanation: '`handle_call/3` is invoked on synchronous requests where a reply is expected by the caller.',
      ),
      Question(
        id: 'ag-q2',
        type: QuestionType.multipleChoice,
        questionText: 'Which process abstraction is best suited for simple background state wrappers?',
        options: ['Agent', 'Task', 'GenServer', 'Supervisor'],
        correctAnswer: 'Agent',
        explanation: 'Agents are simple, lightweight wrappers around state, useful when you only need standard get/update access.',
      ),
    ],
  ),
  'errors-supervisors': const Quiz(
    chapterId: 'errors-supervisors',
    questions: [
      Question(
        id: 'es-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which supervision restart strategy restarts only the child process that crashed?',
        options: ['one_for_one', 'one_for_all', 'rest_for_one', 'simple_one_for_one'],
        correctAnswer: 'one_for_one',
        explanation: '`:one_for_one` states that if a child process crashes, only that child is restarted.',
      ),
      Question(
        id: 'es-q2',
        type: QuestionType.trueFalse,
        questionText: 'In Elixir, it is preferred to "let it crash" and let supervisors restart processes, rather than trapping all errors defensively.',
        options: ['True', 'False'],
        correctAnswer: 'True',
        explanation: 'Yes. Elixir uses process isolation and supervision trees to recover from failures automatically.',
      ),
    ],
  ),
  'protocols': const Quiz(
    chapterId: 'protocols',
    questions: [
      Question(
        id: 'pr-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which keyword is used to define a protocol signature in Elixir?',
        options: ['defprotocol', 'defimpl', 'defbehavior', 'definterface'],
        correctAnswer: 'defprotocol',
        explanation: '`defprotocol` defines the signatures of functions that make up a protocol.',
      ),
      Question(
        id: 'pr-q2',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the implementation keyword for extending String.Chars to a User struct.',
        options: [],
        correctAnswer: 'defimpl',
        codeSnippet: '___ String.Chars, for: User do\n  def to_string(u), do: u.name\nend',
        explanation: '`defimpl` is used to implement a specific protocol for a specific type or struct.',
      ),
    ],
  ),
  'standard-modules-1': const Quiz(
    chapterId: 'standard-modules-1',
    questions: [
      Question(
        id: 'sm1-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which of the following creates a Range with a step of 2 in Elixir?',
        options: ['1..10//2', '1..10 step 2', 'Range.new(1, 10, 2)', '1..10:2'],
        correctAnswer: '1..10//2',
        explanation: 'Elixir ranges can have a custom step specified using the `//` operator (e.g. `1..10//2`).',
      ),
      Question(
        id: 'sm1-q2',
        type: QuestionType.trueFalse,
        questionText: 'A MapSet is a collection of unique elements where duplicate values are ignored.',
        options: ['True', 'False'],
        correctAnswer: 'True',
        explanation: 'Yes, MapSet enforces uniqueness, so duplicate elements are automatically filtered out.',
      ),
      Question(
        id: 'sm1-q3',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the sigil to define a Date literal for 2026-06-24.',
        options: [],
        correctAnswer: 'D',
        codeSnippet: 'date = ~___[2026-06-24]',
        explanation: 'The `~D` sigil is used to create a Date struct literal in Elixir.',
      ),
    ],
  ),
  'standard-modules-2': const Quiz(
    chapterId: 'standard-modules-2',
    questions: [
      Question(
        id: 'sm2-q1',
        type: QuestionType.multipleChoice,
        questionText: 'Which function is used to check if a regular expression matches a string?',
        options: ['Regex.match?/2', 'Regex.test/2', 'Regex.check/2', 'Regex.run/2'],
        correctAnswer: 'Regex.match?/2',
        explanation: 'Regex.match?/2 returns a boolean indicating whether the pattern matches the target string.',
      ),
      Question(
        id: 'sm2-q2',
        type: QuestionType.fillInTheBlank,
        questionText: 'Complete the function call to wait for the result of an asynchronous task.',
        options: [],
        correctAnswer: 'await',
        codeSnippet: 'task = Task.async(fn -> 42 end)\nresult = Task.___(task)',
        explanation: 'Task.await/2 blocks the current process until the task result is computed and returned.',
      ),
      Question(
        id: 'sm2-q3',
        type: QuestionType.trueFalse,
        questionText: 'The File.read/1 function raises an exception immediately if the file does not exist.',
        options: ['True', 'False'],
        correctAnswer: 'False',
        explanation: 'No. File.read/1 returns a status tuple like `{:error, :enoent}` instead of throwing an exception, supporting Elixir\'s non-defensive style.',
      ),
    ],
  ),
};
