import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/games/fair_share/fair_share_logic.dart';

void main() {
  test(
    'every difficulty generates digit-only puzzles with a valid solution',
    () {
      for (final difficulty in FairShareDifficulty.values) {
        for (var seed = 0; seed < 100; seed++) {
          final puzzle = createFairSharePuzzle(
            seed: seed,
            difficulty: difficulty,
          );
          expect(puzzle.groupCount, switch (difficulty) {
            FairShareDifficulty.easy => 2,
            FairShareDifficulty.medium => 3,
            FairShareDifficulty.hard => 4,
          });
          expect(puzzle.cards.length, puzzle.groupCount * puzzle.cardsPerGroup);
          expect(
            puzzle.cards.every((card) => card.value >= 0 && card.value <= 9),
            isTrue,
          );
          expect(
            puzzle.cards.map((card) => card.id).toSet(),
            hasLength(puzzle.cards.length),
          );
          expect(puzzle.total % puzzle.groupCount, 0);

          final solution = _findSolution(puzzle);
          expect(solution, isNotNull);
          expect(
            validateFairShareArrangement(puzzle: puzzle, cardGroups: solution!),
            FairShareAnswerStatus.correct,
          );
        }
      }
    },
  );

  test(
    'accepts distinct valid partitions and rejects incomplete or unequal ones',
    () {
      final puzzle = FairSharePuzzle(
        difficulty: FairShareDifficulty.easy,
        groupCount: 2,
        cardsPerGroup: 4,
        targetPerGroup: 18,
        cards: [
          for (var value = 1; value <= 8; value++)
            FairShareCard(id: value - 1, value: value),
        ],
      );

      final firstPartition = {0: 0, 1: 0, 6: 0, 7: 0, 2: 1, 3: 1, 4: 1, 5: 1};
      final secondPartition = {0: 0, 2: 0, 5: 0, 7: 0, 1: 1, 3: 1, 4: 1, 6: 1};
      expect(
        validateFairShareArrangement(
          puzzle: puzzle,
          cardGroups: firstPartition,
        ),
        FairShareAnswerStatus.correct,
      );
      expect(
        validateFairShareArrangement(
          puzzle: puzzle,
          cardGroups: secondPartition,
        ),
        FairShareAnswerStatus.correct,
      );
      expect(
        validateFairShareArrangement(
          puzzle: puzzle,
          cardGroups: {...firstPartition}..remove(0),
        ),
        FairShareAnswerStatus.incomplete,
      );
      expect(
        validateFairShareArrangement(
          puzzle: puzzle,
          cardGroups: {
            for (final card in puzzle.cards) card.id: card.id < 4 ? 0 : 1,
          },
        ),
        FairShareAnswerStatus.incorrect,
      );
    },
  );

  test('rejects assignments to non-existent groups', () {
    final puzzle = createFairSharePuzzle(
      seed: 7,
      difficulty: FairShareDifficulty.easy,
    );
    expect(
      validateFairShareArrangement(
        puzzle: puzzle,
        cardGroups: {for (final card in puzzle.cards) card.id: 2},
      ),
      FairShareAnswerStatus.incorrect,
    );
  });
}

Map<int, int>? _findSolution(FairSharePuzzle puzzle) {
  final cards = [...puzzle.cards]
    ..sort((left, right) => right.value.compareTo(left.value));
  final totals = List<int>.filled(puzzle.groupCount, 0);
  final counts = List<int>.filled(puzzle.groupCount, 0);
  final assignments = <int, int>{};

  bool place(int index) {
    if (index == cards.length) {
      return totals.every((total) => total == puzzle.targetPerGroup) &&
          counts.every((count) => count == puzzle.cardsPerGroup);
    }
    final card = cards[index];
    final visitedStates = <String>{};
    for (var group = 0; group < puzzle.groupCount; group++) {
      final state = '${totals[group]}:${counts[group]}';
      if (!visitedStates.add(state) ||
          counts[group] >= puzzle.cardsPerGroup ||
          totals[group] + card.value > puzzle.targetPerGroup) {
        continue;
      }
      totals[group] += card.value;
      counts[group]++;
      assignments[card.id] = group;
      if (place(index + 1)) return true;
      assignments.remove(card.id);
      totals[group] -= card.value;
      counts[group]--;
    }
    return false;
  }

  return place(0) ? Map.of(assignments) : null;
}
