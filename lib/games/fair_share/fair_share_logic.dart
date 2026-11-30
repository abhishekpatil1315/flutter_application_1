import 'dart:math';

enum FairShareDifficulty { easy, medium, hard }

enum FairShareAnswerStatus { incomplete, incorrect, correct }

class FairShareCard {
  const FairShareCard({required this.id, required this.value});

  final int id;
  final int value;
}

class FairSharePuzzle {
  FairSharePuzzle({
    required this.difficulty,
    required this.groupCount,
    required this.cardsPerGroup,
    required this.targetPerGroup,
    required List<FairShareCard> cards,
  }) : cards = List.unmodifiable(cards);

  final FairShareDifficulty difficulty;
  final int groupCount;
  final int cardsPerGroup;
  final int targetPerGroup;
  final List<FairShareCard> cards;

  int get total => targetPerGroup * groupCount;
}

FairSharePuzzle createFairSharePuzzle({
  required int seed,
  required FairShareDifficulty difficulty,
}) {
  final random = Random(seed);
  final groupCount = switch (difficulty) {
    FairShareDifficulty.easy => 2,
    FairShareDifficulty.medium => 3,
    FairShareDifficulty.hard => 4,
  };
  final cardsPerGroup = difficulty == FairShareDifficulty.easy ? 2 : 3;
  final minimumTarget = difficulty == FairShareDifficulty.easy ? 7 : 10;
  final maximumTarget = difficulty == FairShareDifficulty.easy ? 16 : 20;
  final targets = List<int>.generate(
    maximumTarget - minimumTarget + 1,
    (index) => minimumTarget + index,
  )..shuffle(random);

  for (final target in targets) {
    final combinations = _combinationsWithSum(cardsPerGroup, target);
    if (combinations.length < groupCount) continue;
    combinations.shuffle(random);
    final chosen = combinations.take(groupCount);
    final values = chosen.expand((combination) => combination).toList()
      ..shuffle(random);
    return FairSharePuzzle(
      difficulty: difficulty,
      groupCount: groupCount,
      cardsPerGroup: cardsPerGroup,
      targetPerGroup: target,
      cards: [
        for (var index = 0; index < values.length; index++)
          FairShareCard(id: index, value: values[index]),
      ],
    );
  }

  throw StateError('Unable to generate a solvable Fair Share puzzle.');
}

FairShareAnswerStatus validateFairShareArrangement({
  required FairSharePuzzle puzzle,
  required Map<int, int> cardGroups,
}) {
  final cardIds = puzzle.cards.map((card) => card.id).toSet();
  if (cardGroups.keys.any((id) => !cardIds.contains(id)) ||
      cardGroups.values.any(
        (group) => group < 0 || group >= puzzle.groupCount,
      )) {
    return FairShareAnswerStatus.incorrect;
  }
  if (cardGroups.length != puzzle.cards.length ||
      List<bool>.generate(puzzle.groupCount, (group) {
        return cardGroups.values.contains(group);
      }).contains(false)) {
    return FairShareAnswerStatus.incomplete;
  }

  final totals = List<int>.filled(puzzle.groupCount, 0);
  for (final card in puzzle.cards) {
    final group = cardGroups[card.id];
    if (group == null) return FairShareAnswerStatus.incomplete;
    totals[group] += card.value;
  }
  return totals.every((total) => total == totals.first)
      ? FairShareAnswerStatus.correct
      : FairShareAnswerStatus.incorrect;
}

List<List<int>> _combinationsWithSum(int size, int target) {
  final combinations = <List<int>>[];
  void build(List<int> values, int start, int remaining) {
    if (values.length == size) {
      if (remaining == 0) combinations.add(List.of(values));
      return;
    }
    final slotsLeft = size - values.length;
    for (var digit = start; digit <= 9; digit++) {
      final nextRemaining = remaining - digit;
      if (nextRemaining < 0) break;
      if (nextRemaining > (slotsLeft - 1) * 9) continue;
      values.add(digit);
      build(values, digit, nextRemaining);
      values.removeLast();
    }
  }

  build([], 0, target);
  return combinations;
}
