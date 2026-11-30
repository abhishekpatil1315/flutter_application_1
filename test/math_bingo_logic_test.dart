import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/games/math_bingo/math_bingo_logic.dart';

void main() {
  test('boards contain only numbers achievable with the shared cards', () {
    for (final difficulty in MathBingoDifficulty.values) {
      for (final mode in MathBingoMode.values) {
        for (var seed = 0; seed < 100; seed++) {
          final puzzle = createMathBingoPuzzle(
            seed: seed,
            difficulty: difficulty,
            mode: mode,
          );
          expect(puzzle.cards, hasLength(6));
          expect(
            puzzle.cards.every((card) => card.value >= 0 && card.value <= 9),
            isTrue,
          );
          expect(puzzle.playerBoard.values, hasLength(9));
          expect(puzzle.playerBoard.values.toSet(), hasLength(9));
          if (mode == MathBingoMode.versusAI) {
            expect(puzzle.aiBoard, isNotNull);
            expect(puzzle.aiBoard!.values, hasLength(9));
            expect(puzzle.aiBoard!.values.toSet(), hasLength(9));
          } else {
            expect(puzzle.aiBoard, isNull);
          }
          final reachable = reachableMathBingoNumbers(
            cards: puzzle.cards,
            difficulty: difficulty,
          );
          expect(puzzle.playerBoard.values.every(reachable.contains), isTrue);
          expect(
            puzzle.aiBoard?.values.every(reachable.contains) ?? true,
            isTrue,
          );
        }
      }
    }
  });

  test('difficulty operation rules and selected-card counts are enforced', () {
    final cards = [
      for (var index = 0; index < 6; index++)
        MathBingoCard(id: index, value: index + 2),
    ];
    expect(
      reachableMathBingoNumbers(
        cards: cards,
        difficulty: MathBingoDifficulty.easy,
      ).contains(6),
      isTrue,
    );
    expect(
      reachableMathBingoNumbers(
        cards: cards,
        difficulty: MathBingoDifficulty.easy,
      ).contains(35),
      isFalse,
    );
    expect(
      reachableMathBingoNumbers(
        cards: cards,
        difficulty: MathBingoDifficulty.medium,
      ).contains(35),
      isTrue,
    );

    final puzzle = createMathBingoPuzzle(
      seed: 5,
      difficulty: MathBingoDifficulty.hard,
      mode: MathBingoMode.solo,
    );
    final addition = puzzle.operations.contains(MathBingoOperation.addition);
    final multiplication = puzzle.operations.contains(
      MathBingoOperation.multiplication,
    );
    expect(addition && multiplication, isTrue);
    expect(
      calculateMathBingoExpression(
        cardValues: [2],
        operation: MathBingoOperation.addition,
      ),
      isNull,
    );
    expect(
      calculateMathBingoExpression(
        cardValues: [2, 3, 4, 5],
        operation: MathBingoOperation.multiplication,
      ),
      isNull,
    );
  });

  test('claims require an available board result and unique card selections', () {
    final puzzle = createMathBingoPuzzle(
      seed: 12,
      difficulty: MathBingoDifficulty.easy,
      mode: MathBingoMode.solo,
    );
    final target = puzzle.playerBoard.values.first;
    final move = _findMove(puzzle, target);
    expect(move, isNotNull);
    expect(
      evaluateMathBingoClaim(
        puzzle: puzzle,
        selectedCardIds: move!.cardIds,
        operation: move.operation,
        board: puzzle.playerBoard,
        claimedSquareIds: {},
      ),
      target,
    );
    expect(
      evaluateMathBingoClaim(
        puzzle: puzzle,
        selectedCardIds: [move.cardIds.first, move.cardIds.first],
        operation: move.operation,
        board: puzzle.playerBoard,
        claimedSquareIds: {},
      ),
      isNull,
    );
    final square = puzzle.playerBoard.values.indexOf(target);
    expect(
      evaluateMathBingoClaim(
        puzzle: puzzle,
        selectedCardIds: move.cardIds,
        operation: move.operation,
        board: puzzle.playerBoard,
        claimedSquareIds: {square},
      ),
      isNull,
    );
  });

  test('AI can find valid moves and Bingo detection checks rows, columns, diagonals', () {
    final puzzle = createMathBingoPuzzle(
      seed: 23,
      difficulty: MathBingoDifficulty.hard,
      mode: MathBingoMode.versusAI,
    );
    final move = findMathBingoAiMove(
      puzzle: puzzle,
      board: puzzle.aiBoard!,
      claimedSquareIds: {},
    );
    expect(move, isNotNull);
    expect(
      evaluateMathBingoClaim(
        puzzle: puzzle,
        selectedCardIds: move!.cardIds,
        operation: move.operation,
        board: puzzle.aiBoard!,
        claimedSquareIds: {},
      ),
      isNotNull,
    );
    expect(hasMathBingo([0, 1, 2]), isTrue);
    expect(hasMathBingo([0, 4, 8]), isTrue);
    expect(hasMathBingo([2, 4, 6]), isTrue);
    expect(hasMathBingo([0, 1, 4]), isFalse);
  });
}

MathBingoMove? _findMove(MathBingoPuzzle puzzle, int target) {
  for (final operation in puzzle.operations) {
    for (var first = 0; first < puzzle.cards.length; first++) {
      for (var second = first + 1; second < puzzle.cards.length; second++) {
        final twoCardResult = calculateMathBingoExpression(
          cardValues: [
            puzzle.cards[first].value,
            puzzle.cards[second].value,
          ],
          operation: operation,
        );
        if (twoCardResult == target) {
          return MathBingoMove(
            cardIds: [puzzle.cards[first].id, puzzle.cards[second].id],
            operation: operation,
          );
        }
        for (var third = second + 1; third < puzzle.cards.length; third++) {
          final threeCardResult = calculateMathBingoExpression(
            cardValues: [
              puzzle.cards[first].value,
              puzzle.cards[second].value,
              puzzle.cards[third].value,
            ],
            operation: operation,
          );
          if (threeCardResult == target) {
            return MathBingoMove(
              cardIds: [
                puzzle.cards[first].id,
                puzzle.cards[second].id,
                puzzle.cards[third].id,
              ],
              operation: operation,
            );
          }
        }
      }
    }
  }
  return null;
}
