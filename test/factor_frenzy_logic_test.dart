import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/games/factor_frenzy/factor_frenzy_logic.dart';

void main() {
  test('each difficulty generates a meaningful grid within its rules', () {
    for (final difficulty in FactorFrenzyDifficulty.values) {
      for (var seed = 0; seed < 100; seed++) {
        final puzzle = createFactorFrenzyPuzzle(
          seed: seed,
          difficulty: difficulty,
        );
        expect(puzzle.rows, 4);
        expect(puzzle.columns, difficulty == FactorFrenzyDifficulty.easy ? 4 : 5);
        expect(
          puzzle.cards,
          hasLength(puzzle.rows * puzzle.columns),
        );
        expect(
          puzzle.cards.every((card) => card.value >= 1 && card.value <= 9),
          isTrue,
        );
        expect(hasMeaningfulFactorOpportunities(puzzle.target), isTrue);
        expect(
          puzzle.cards.where((card) => isFactorCard(
            target: puzzle.target,
            value: card.value,
          )),
          hasLength(greaterThanOrEqualTo(3)),
        );
        expect(
          puzzle.durationSeconds,
          difficulty == FactorFrenzyDifficulty.easy ? 60 : 45,
        );
        expect(puzzle.refreshIntervalSeconds, 10);

        for (var index = 0; index < puzzle.cards.length; index++) {
          final value = puzzle.cards[index].value;
          if (index % puzzle.columns != 0) {
            expect(puzzle.cards[index - 1].value, isNot(value));
          }
          if (index >= puzzle.columns) {
            expect(puzzle.cards[index - puzzle.columns].value, isNot(value));
          }
        }
        switch (difficulty) {
          case FactorFrenzyDifficulty.easy:
            expect(puzzle.target, inInclusiveRange(1, 25));
          case FactorFrenzyDifficulty.medium:
            expect(puzzle.target, inInclusiveRange(25, 60));
          case FactorFrenzyDifficulty.hard:
            expect(puzzle.target, inInclusiveRange(1, 100));
        }
      }
    }
  });

  test('refresh preserves Easy and Medium targets but changes Hard targets', () {
    for (var seed = 0; seed < 100; seed++) {
      final easy = createFactorFrenzyPuzzle(
        seed: seed,
        difficulty: FactorFrenzyDifficulty.easy,
      );
      final easyRefresh = createFactorFrenzyPuzzle(
        seed: seed + 1,
        difficulty: FactorFrenzyDifficulty.easy,
        fixedTarget: easy.target,
      );
      expect(easyRefresh.target, easy.target);

      final medium = createFactorFrenzyPuzzle(
        seed: seed,
        difficulty: FactorFrenzyDifficulty.medium,
      );
      final mediumRefresh = createFactorFrenzyPuzzle(
        seed: seed + 1,
        difficulty: FactorFrenzyDifficulty.medium,
        fixedTarget: medium.target,
      );
      expect(mediumRefresh.target, medium.target);

      final hard = createFactorFrenzyPuzzle(
        seed: seed,
        difficulty: FactorFrenzyDifficulty.hard,
      );
      final hardRefresh = createFactorFrenzyPuzzle(
        seed: seed + 1,
        difficulty: FactorFrenzyDifficulty.hard,
        excludedTarget: hard.target,
      );
      expect(hardRefresh.target, isNot(hard.target));
    }
  });

  test('factor checks use divisibility and reject invalid cards', () {
    expect(isFactorCard(target: 24, value: 3), isTrue);
    expect(isFactorCard(target: 24, value: 5), isFalse);
    expect(isFactorCard(target: 24, value: 0), isFalse);
    expect(isFactorCard(target: 24, value: 10), isFalse);
    expect(isFactorCard(target: 0, value: 2), isFalse);
    expect(hasMeaningfulFactorOpportunities(37), isFalse);
  });
}
