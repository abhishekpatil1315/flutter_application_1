import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/games/slot_wars/slot_wars_logic.dart';

void main() {
  test('expression evaluation follows precedence, parentheses, and negatives', () {
    expect(evaluateSlotWarsExpression('_ + _ * _', [2, 3, 4]), 14);
    expect(evaluateSlotWarsExpression('( _ - _ ) * _ + _', [2, 7, 3, 1]), -14);
    expect(evaluateSlotWarsExpression('- _ + ( _ * _ ) - _', [8, 2, 3, 1]), -3);
    expect(evaluateSlotWarsExpression('_ * _ / _', [8, 2, 4]), 4);
    expect(evaluateSlotWarsExpression('_ / _', [3, 0]), isNull);
  });

  test('generated puzzles use digit cards and have a valid target or optimum', () {
    for (final difficulty in SlotWarsDifficulty.values) {
      for (var seed = 0; seed < 80; seed++) {
        final puzzle = createSlotWarsPuzzle(
          seed: seed,
          difficulty: difficulty,
        );
        expect(puzzle.cards, hasLength(puzzle.slotCount));
        expect(puzzle.cards.every((digit) => digit >= 0 && digit <= 9), isTrue);
        expect(puzzle.cards.toSet(), hasLength(puzzle.cards.length));

        final values = [
          for (final arrangement in slotWarsPermutations(puzzle.cards))
            ?evaluateSlotWarsExpression(puzzle.expression, arrangement),
        ];
        expect(values, isNotEmpty);
        final validArrangement = slotWarsPermutations(
          puzzle.cards,
        ).any((arrangement) {
          final result = evaluateSlotWarsExpression(
            puzzle.expression,
            arrangement,
          );
          return result != null &&
              (result - (puzzle.target ?? puzzle.optimalValue)).abs() < 1e-9;
        });
        expect(validArrangement, isTrue);
        if (puzzle.objective == SlotWarsObjective.maximize) {
          expect(puzzle.optimalValue, values.reduce((a, b) => a > b ? a : b));
        } else if (puzzle.objective == SlotWarsObjective.minimize) {
          expect(puzzle.optimalValue, values.reduce((a, b) => a < b ? a : b));
        }
      }
    }
  });

  test('only actual valid digit arrangements can claim the puzzle', () {
    const puzzle = SlotWarsPuzzle(
      expression: '_ + _ - _',
      cards: [8, 5, 4],
      objective: SlotWarsObjective.maximize,
      optimalValue: 9,
    );
    expect(
      isSlotWarsAnswerCorrect(puzzle: puzzle, arrangement: [8, 5, 4]),
      isTrue,
    );
    expect(
      isSlotWarsAnswerCorrect(puzzle: puzzle, arrangement: [8, 4, 5]),
      isFalse,
    );
    expect(
      isSlotWarsAnswerCorrect(puzzle: puzzle, arrangement: [8, 8, 4]),
      isFalse,
    );
  });
}
