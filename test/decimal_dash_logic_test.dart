import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/games/decimal_dash/decimal_dash_logic.dart';

void main() {
  test('Easy generation supports each objective and a valid optimal answer', () {
    final seen = <DecimalDashObjective>{};
    for (var seed = 0; seed < 100; seed++) {
      final puzzle = createDecimalDashPuzzle(
        seed: seed,
        difficulty: DecimalDashDifficulty.easy,
      );
      seen.add(puzzle.objective);
      expect(puzzle.cards, hasLength(4));
      expect(puzzle.decimalPlaces, 3);
      expect(puzzle.cards.every((card) => card.value >= 0 && card.value <= 9), isTrue);
      expect(puzzle.cards.map((card) => card.value).toSet(), hasLength(4));
      expect(
        isValidDecimalDashAnswer(
          puzzle: puzzle,
          selectedCardIds: _findValidSelection(puzzle)!,
        ),
        isTrue,
      );
    }
    expect(seen, containsAll([
      DecimalDashObjective.largest,
      DecimalDashObjective.smallest,
      DecimalDashObjective.closest,
    ]));
  });

  test('Medium puzzles round to a constructible whole or tenth', () {
    for (var seed = 0; seed < 100; seed++) {
      final puzzle = createDecimalDashPuzzle(
        seed: seed,
        difficulty: DecimalDashDifficulty.medium,
      );
      expect(puzzle.cards, hasLength(5));
      expect(
        puzzle.expectedMilli,
        roundDecimalMilli(puzzle.questionMilli!, puzzle.roundingPlace!),
      );
      expect(
        puzzle.decimalPlaces,
        puzzle.roundingPlace == DecimalRoundingPlace.whole ? 0 : 1,
      );
      final expectedDigits = _digitsFor(puzzle.expectedMilli, puzzle.decimalPlaces);
      final answerIds = _idsForDigits(puzzle, expectedDigits);
      expect(answerIds, isNotNull);
      expect(
        isValidDecimalDashAnswer(puzzle: puzzle, selectedCardIds: answerIds!),
        isTrue,
      );
    }
  });

  test('Hard fractions convert exactly to two decimal places', () {
    for (var seed = 0; seed < 100; seed++) {
      final puzzle = createDecimalDashPuzzle(
        seed: seed,
        difficulty: DecimalDashDifficulty.hard,
      );
      expect(puzzle.decimalPlaces, 2);
      expect(puzzle.cards, hasLength(5));
      expect(
        puzzle.expectedMilli * puzzle.fractionDenominator!,
        puzzle.fractionNumerator! * 1000,
      );
      final expectedDigits = _digitsFor(puzzle.expectedMilli, 2);
      final answerIds = _idsForDigits(puzzle, expectedDigits);
      expect(answerIds, isNotNull);
      expect(
        isValidDecimalDashAnswer(puzzle: puzzle, selectedCardIds: answerIds!),
        isTrue,
      );
    }
  });

  test('rounding is performed with exact integer arithmetic', () {
    expect(
      roundDecimalMilli(4670, DecimalRoundingPlace.tenth),
      4700,
    );
    expect(
      roundDecimalMilli(4640, DecimalRoundingPlace.tenth),
      4600,
    );
    expect(
      roundDecimalMilli(4500, DecimalRoundingPlace.whole),
      5000,
    );
    expect(
      roundDecimalMilli(4499, DecimalRoundingPlace.whole),
      4000,
    );
    expect(formatDecimalMilli(750, minimumPlaces: 2), '0.75');
  });

  test('answer validation rejects reused or unknown card IDs', () {
    final puzzle = createDecimalDashPuzzle(
      seed: 1,
      difficulty: DecimalDashDifficulty.hard,
    );
    final expectedDigits = _digitsFor(puzzle.expectedMilli, 2);
    final answerIds = _idsForDigits(puzzle, expectedDigits)!;
    expect(
      isValidDecimalDashAnswer(
        puzzle: puzzle,
        selectedCardIds: [answerIds.first, answerIds.first, answerIds.last],
      ),
      isFalse,
    );
    expect(
      isValidDecimalDashAnswer(
        puzzle: puzzle,
        selectedCardIds: [...answerIds.take(2), 99],
      ),
      isFalse,
    );
  });
}

List<int> _digitsFor(int milli, int decimalPlaces) {
  final digits = <int>[milli ~/ 1000];
  for (var place = 1; place <= decimalPlaces; place++) {
    final divisor = place == 1 ? 100 : place == 2 ? 10 : 1;
    digits.add((milli ~/ divisor) % 10);
  }
  return digits;
}

List<int>? _idsForDigits(DecimalDashPuzzle puzzle, List<int> digits) {
  final unusedIds = puzzle.cards.map((card) => card.id).toList();
  final selectedIds = <int>[];
  for (final digit in digits) {
    final index = puzzle.cards.indexWhere(
      (card) => card.value == digit && unusedIds.contains(card.id),
    );
    if (index < 0) return null;
    selectedIds.add(puzzle.cards[index].id);
    unusedIds.remove(puzzle.cards[index].id);
  }
  return selectedIds;
}

List<int>? _findValidSelection(DecimalDashPuzzle puzzle) {
  final cardIds = puzzle.cards.map((card) => card.id).toList();
  List<int>? valid;
  void visit(List<int> remaining, List<int> selected) {
    if (valid != null) return;
    if (remaining.isEmpty) {
      if (isValidDecimalDashAnswer(
        puzzle: puzzle,
        selectedCardIds: selected,
      )) {
        valid = List.of(selected);
      }
      return;
    }
    for (var index = 0; index < remaining.length; index++) {
      final next = [...remaining]..removeAt(index);
      selected.add(remaining[index]);
      visit(next, selected);
      selected.removeLast();
    }
  }

  visit(cardIds, []);
  return valid;
}
