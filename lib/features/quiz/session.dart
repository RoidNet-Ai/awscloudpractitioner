import '../../core/models/question.dart';

enum QuizMode { practice, exam }

/// Everything a quiz run needs, passed as router extra.
class QuizConfig {
  const QuizConfig({
    required this.title,
    required this.questions,
    required this.mode,
    this.categoryId = '',
    this.timeLimitSec,
    this.proOnly = false,
    this.unscored = const <int>{},
  });

  final String title;
  final List<Question> questions;
  final QuizMode mode;
  final String categoryId;

  /// Null for untimed practice.
  final int? timeLimitSec;

  /// Weak-area drills: free users see the paywall instead.
  final bool proOnly;

  /// Indexes that do not count toward the score. On the full mock these are
  /// the unscored padding the real exam carries and never marks.
  final Set<int> unscored;
}

class QuizOutcome {
  const QuizOutcome({
    required this.config,
    required this.answers,
    required this.secondsUsed,
  });

  final QuizConfig config;

  /// question index -> chosen choice index
  final Map<int, int> answers;
  final int secondsUsed;

  /// Correct answers among the questions that count.
  int get correctCount {
    var n = 0;
    answers.forEach((i, choice) {
      if (config.unscored.contains(i)) return;
      if (config.questions[i].answerIndex == choice) n++;
    });
    return n;
  }

  /// How many questions this run is actually scored on.
  int get scoredTotal => config.questions.length - config.unscored.length;

  List<int> get missedIndexes {
    final out = <int>[];
    answers.forEach((i, choice) {
      if (config.questions[i].answerIndex != choice) out.add(i);
    });
    return out;
  }
}
