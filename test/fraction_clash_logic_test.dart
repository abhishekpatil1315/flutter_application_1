import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/games/fraction_clash/fraction_clash_logic.dart';

void main() {
  test('Easy generation finds true largest and smallest proper fractions', () {
    for (var seed = 0; seed < 100; seed++) {
      final puzzle = createFractionClashPuzzle(
        seed: seed,
        difficulty: FractionClashDifficulty.easy,
      );
      expect(puzzle.cards, hasLength(4));
      expect(puzzle.cards.toSet(), hasLength(4));
      expect(puzzle.cards.every((digit) => digit >= 0 && digit <= 9), isTrue);
      expect(puzzle.expected.denominator, greaterThan(0));
      expect(puzzle.expected.numerator, lessThan(puzzle.expected.denominator));

      final valid = <FractionValue>[
        for (final numerator in puzzle.cards)
          for (final denominator in puzzle.cards)
            if (numerator < denominator) FractionValue(numerator, denominator),
      ];
      valid.sort(compareFractions);
      final expected = puzzle.findLargest! ? valid.last : valid.first;
      expect(compareFractions(puzzle.expected, expected), 0);
      expect(
        isValidFractionClashAnswer(
          puzzle: puzzle,
          numerator: expected.numerator,
          denominator: expected.denominator,
        ),
        isTrue,
      );
    }
  });

  test('Medium between accepts any strict solution and rejects boundaries', () {
    for (var seed = 0; seed < 100; seed++) {
      final puzzle = createFractionClashPuzzle(
        seed: seed,
        difficulty: FractionClashDifficulty.medium,
      );
      expect(puzzle.cards, List<int>.generate(10, (digit) => digit));
      expect(puzzle.maximumIncorrectAttempts, 8);
      if (puzzle.challenge != FractionClashChallenge.between) continue;

      final lower = puzzle.lowerBound!;
      final upper = puzzle.upperBound!;
      final answers = [
        for (var numerator = 0; numerator <= 9; numerator++)
          for (var denominator = 1; denominator <= 9; denominator++)
            if (numerator != denominator &&
                compareFractions(FractionValue(numerator, denominator), lower) >
                    0 &&
                compareFractions(FractionValue(numerator, denominator), upper) <
                    0)
              FractionValue(numerator, denominator),
      ];
      expect(answers, isNotEmpty);
      expect(
        isValidFractionClashAnswer(
          puzzle: puzzle,
          numerator: answers.first.numerator,
          denominator: answers.first.denominator,
        ),
        isTrue,
      );
      expect(
        isValidFractionClashAnswer(
          puzzle: puzzle,
          numerator: lower.numerator,
          denominator: lower.denominator,
        ),
        isFalse,
      );
    }
  });

  test(
    'Medium multiplication accepts equivalents but disallows zero denominator',
    () {
      for (var seed = 0; seed < 100; seed++) {
        final puzzle = createFractionClashPuzzle(
          seed: seed,
          difficulty: FractionClashDifficulty.medium,
        );
        if (puzzle.challenge != FractionClashChallenge.multiply) continue;
        expect(
          isValidFractionClashAnswer(
            puzzle: puzzle,
            numerator: puzzle.expected.numerator,
            denominator: puzzle.expected.denominator,
          ),
          isTrue,
        );
        final equivalentNumerator = puzzle.expected.numerator * 2;
        final equivalentDenominator = puzzle.expected.denominator * 2;
        expect(
          isValidFractionClashAnswer(
            puzzle: puzzle,
            numerator: equivalentNumerator,
            denominator: equivalentDenominator,
          ),
          equivalentDenominator <= 9 &&
              equivalentNumerator != equivalentDenominator,
        );
        expect(
          isValidFractionClashAnswer(
            puzzle: puzzle,
            numerator: 1,
            denominator: 0,
          ),
          isFalse,
        );
      }
    },
  );

  test('Hard reduction and multiplication require lowest terms', () {
    for (var seed = 0; seed < 100; seed++) {
      final puzzle = createFractionClashPuzzle(
        seed: seed,
        difficulty: FractionClashDifficulty.hard,
      );
      expect(puzzle.maximumIncorrectAttempts, 6);
      expect(
        greatestCommonDivisor(
          puzzle.expected.numerator,
          puzzle.expected.denominator,
        ),
        1,
      );
      expect(
        isValidFractionClashAnswer(
          puzzle: puzzle,
          numerator: puzzle.expected.numerator,
          denominator: puzzle.expected.denominator,
        ),
        isTrue,
      );
      expect(
        isValidFractionClashAnswer(
          puzzle: puzzle,
          numerator: puzzle.expected.numerator * 2,
          denominator: puzzle.expected.denominator * 2,
        ),
        isFalse,
      );
      if (puzzle.challenge == FractionClashChallenge.simplify) {
        expect(puzzle.original!.label, isNot(puzzle.expected.label));
        expect(compareFractions(puzzle.original!, puzzle.expected), 0);
      }
    }
  });
}
