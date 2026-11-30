import 'dart:math';

enum IceTrailDifficulty { easy, medium, hard }

enum IceTrailOperation { add, multiply }

extension IceTrailDifficultyRules on IceTrailDifficulty {
  int get rounds => 5;

  List<IceTrailOperation> get operations => switch (this) {
    IceTrailDifficulty.easy || IceTrailDifficulty.medium => const [
      IceTrailOperation.add,
    ],
    IceTrailDifficulty.hard => const [IceTrailOperation.multiply],
  };
}

class IceTrailPuzzle {
  const IceTrailPuzzle({
    required this.operation,
    required this.step,
    required this.terms,
    required this.missingIndex,
    required this.options,
  });

  final IceTrailOperation operation;
  final int step;
  final List<int> terms;
  final int missingIndex;
  final List<int> options;

  int get answer => terms[missingIndex];

  String get signature =>
      '${operation.name}:$step:${terms.join(",")}:$missingIndex';

  String get ruleLabel => switch (operation) {
    IceTrailOperation.add => step < 0 ? 'subtract ${step.abs()}' : 'add $step',
    IceTrailOperation.multiply => 'multiply by $step',
  };
}

IceTrailPuzzle createIceTrailPuzzle({
  required int seed,
  required IceTrailDifficulty difficulty,
  Set<String> excludedPuzzles = const {},
}) {
  final random = Random(seed);
  final candidates = <IceTrailPuzzle>[];

  if (difficulty == IceTrailDifficulty.easy) {
    for (var start = 1; start <= 20; start++) {
      for (var step = 2; step <= 9; step++) {
        final terms = [for (var index = 0; index < 5; index++) start + step * index];
        candidates.add(
          _withOptions(
            operation: IceTrailOperation.add,
            step: step,
            terms: terms,
            missingIndex: 2,
          ),
        );
      }
    }
  } else if (difficulty == IceTrailDifficulty.medium) {
    for (var start = -12; start <= 12; start++) {
      for (final step in const [-8, -6, -4, -3, 3, 4, 6, 8]) {
        final terms = [for (var index = 0; index < 5; index++) start + step * index];
        if (terms.any((term) => term < -30 || term > 30)) continue;
        candidates.add(
          _withOptions(
            operation: IceTrailOperation.add,
            step: step,
            terms: terms,
            missingIndex: 2,
          ),
        );
      }
    }
  } else {
    for (final start in const [-2, -1, 1, 2]) {
      for (final multiplier in const [2, 3]) {
        final terms = [start];
        while (terms.length < 5) {
          terms.add(terms.last * multiplier);
        }
        candidates.add(
          _withOptions(
            operation: IceTrailOperation.multiply,
            step: multiplier,
            terms: terms,
            missingIndex: 3,
          ),
        );
      }
    }
  }

  final unused = candidates
      .where((puzzle) => !excludedPuzzles.contains(puzzle.signature))
      .toList();
  if (unused.isEmpty) {
    throw StateError('No unused Ice Trail puzzles remain for this level.');
  }
  unused.shuffle(random);
  return unused.first;
}

bool isCorrectIceTrailAnswer({
  required IceTrailPuzzle puzzle,
  required int answer,
}) => answer == puzzle.answer;

IceTrailPuzzle _withOptions({
  required IceTrailOperation operation,
  required int step,
  required List<int> terms,
  required int missingIndex,
}) {
  final answer = terms[missingIndex];
  final distractors = <int>{};
  for (var offset = 1; distractors.length < 3; offset++) {
    for (final candidate in [answer + offset, answer - offset]) {
      if (!terms.contains(candidate)) distractors.add(candidate);
      if (distractors.length == 3) break;
    }
  }
  final options = [answer, ...distractors]..sort();
  return IceTrailPuzzle(
    operation: operation,
    step: step,
    terms: List.unmodifiable(terms),
    missingIndex: missingIndex,
    options: List.unmodifiable(options),
  );
}
