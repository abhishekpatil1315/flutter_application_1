import 'dart:math';

enum FactorFrenzyDifficulty { easy, medium, hard }

class FactorFrenzyCard {
  const FactorFrenzyCard({required this.id, required this.value});

  final int id;
  final int value;
}

class FactorFrenzyPuzzle {
  FactorFrenzyPuzzle({
    required this.difficulty,
    required this.target,
    required this.rows,
    required this.columns,
    required List<FactorFrenzyCard> cards,
  }) : cards = List.unmodifiable(cards);

  final FactorFrenzyDifficulty difficulty;
  final int target;
  final int rows;
  final int columns;
  final List<FactorFrenzyCard> cards;

  int get durationSeconds => switch (difficulty) {
    FactorFrenzyDifficulty.easy => 60,
    FactorFrenzyDifficulty.medium || FactorFrenzyDifficulty.hard => 45,
  };

  int get refreshIntervalSeconds => 10;

}

FactorFrenzyPuzzle createFactorFrenzyPuzzle({
  required int seed,
  required FactorFrenzyDifficulty difficulty,
  int? fixedTarget,
  int? excludedTarget,
}) {
  final random = Random(seed);
  final target = fixedTarget ??
      _chooseTarget(
        random: random,
        difficulty: difficulty,
        excludedTarget: excludedTarget,
      );
  if (!_isTargetAllowed(difficulty, target) ||
      !hasMeaningfulFactorOpportunities(target)) {
    throw ArgumentError.value(
      target,
      'target',
      'Must be in the difficulty range with at least three digit factors.',
    );
  }

  final rows = 4;
  final columns = difficulty == FactorFrenzyDifficulty.easy ? 4 : 5;
  final factorValues = [
    for (var value = 1; value <= 9; value++)
      if (isFactorCard(target: target, value: value)) value,
  ]..shuffle(random);
  final factorCardCount = min(
    factorValues.length,
    3 + random.nextInt(min(5, factorValues.length) - 2),
  );
  final values = factorValues.take(factorCardCount).toList();
  final nonFactors = [
    for (var value = 1; value <= 9; value++)
      if (!isFactorCard(target: target, value: value)) value,
  ];
  while (values.length < rows * columns) {
    values.add(nonFactors[random.nextInt(nonFactors.length)]);
  }
  final distributed = _distributeWithoutOrthogonalDuplicates(
    values,
    rows: rows,
    columns: columns,
    random: random,
  );

  return FactorFrenzyPuzzle(
    difficulty: difficulty,
    target: target,
    rows: rows,
    columns: columns,
    cards: [
      for (var index = 0; index < distributed.length; index++)
        FactorFrenzyCard(id: index, value: distributed[index]),
    ],
  );
}

bool isFactorCard({required int target, required int value}) =>
    target > 0 && value >= 1 && value <= 9 && target % value == 0;

bool hasMeaningfulFactorOpportunities(int target) =>
    List<int>.generate(9, (index) => index + 1)
        .where((value) => isFactorCard(target: target, value: value))
        .length >=
    3;

List<int> _distributeWithoutOrthogonalDuplicates(
  List<int> values, {
  required int rows,
  required int columns,
  required Random random,
}) {
  final remaining = <int, int>{};
  for (final value in values) {
    remaining.update(value, (count) => count + 1, ifAbsent: () => 1);
  }
  final grid = List<int>.filled(values.length, 0);

  bool place(int index) {
    if (index == grid.length) return true;
    final candidates = remaining.keys.toList()..shuffle(random);
    for (final value in candidates) {
      if (remaining[value] == 0) continue;
      final hasLeftNeighbor =
          index % columns != 0 && grid[index - 1] == value;
      final hasUpperNeighbor = index >= columns && grid[index - columns] == value;
      if (hasLeftNeighbor || hasUpperNeighbor) continue;
      grid[index] = value;
      remaining[value] = remaining[value]! - 1;
      if (place(index + 1)) return true;
      remaining[value] = remaining[value]! + 1;
    }
    return false;
  }

  if (!place(0)) {
    throw StateError('Unable to distribute Factor Frenzy cards.');
  }
  return grid;
}

int _chooseTarget({
  required Random random,
  required FactorFrenzyDifficulty difficulty,
  int? excludedTarget,
}) {
  final candidates = [
    for (var target = 1; target <= 100; target++)
      if (_isTargetAllowed(difficulty, target) &&
          target != excludedTarget &&
          hasMeaningfulFactorOpportunities(target))
        target,
  ];
  if (candidates.isEmpty) {
    throw StateError('No valid Factor Frenzy targets are available.');
  }
  return candidates[random.nextInt(candidates.length)];
}

bool _isTargetAllowed(FactorFrenzyDifficulty difficulty, int target) =>
    switch (difficulty) {
      FactorFrenzyDifficulty.easy => target >= 1 && target <= 25,
      FactorFrenzyDifficulty.medium => target >= 25 && target <= 60,
      FactorFrenzyDifficulty.hard => target >= 1 && target <= 100,
    };
