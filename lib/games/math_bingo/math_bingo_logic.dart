import 'dart:math';

enum MathBingoDifficulty { easy, medium, hard }

enum MathBingoMode { solo, versusAI }

enum MathBingoOperation { addition, multiplication }

class MathBingoCard {
  const MathBingoCard({required this.id, required this.value});

  final int id;
  final int value;
}

class MathBingoBoard {
  MathBingoBoard({required List<int> values})
    : values = List.unmodifiable(values);

  final List<int> values;
}

class MathBingoPuzzle {
  MathBingoPuzzle({
    required this.difficulty,
    required this.mode,
    required List<MathBingoCard> cards,
    required this.playerBoard,
    this.aiBoard,
  }) : cards = List.unmodifiable(cards);

  final MathBingoDifficulty difficulty;
  final MathBingoMode mode;
  final List<MathBingoCard> cards;
  final MathBingoBoard playerBoard;
  final MathBingoBoard? aiBoard;

  Set<MathBingoOperation> get operations => switch (difficulty) {
    MathBingoDifficulty.easy => {MathBingoOperation.addition},
    MathBingoDifficulty.medium => {MathBingoOperation.multiplication},
    MathBingoDifficulty.hard => {
      MathBingoOperation.addition,
      MathBingoOperation.multiplication,
    },
  };
}

class MathBingoMove {
  const MathBingoMove({required this.cardIds, required this.operation});

  final List<int> cardIds;
  final MathBingoOperation operation;
}

MathBingoPuzzle createMathBingoPuzzle({
  required int seed,
  required MathBingoDifficulty difficulty,
  required MathBingoMode mode,
}) {
  final random = Random(seed);
  final deckValues = List<int>.generate(9, (index) => index + 1)
    ..shuffle(random);
  final cards = [
    for (var index = 0; index < 6; index++)
      MathBingoCard(id: index, value: deckValues[index]),
  ];
  final results = reachableMathBingoNumbers(
    cards: cards,
    difficulty: difficulty,
  ).toList()..shuffle(random);
  if (results.length < 9) {
    throw StateError('Unable to generate a solvable Math Bingo board.');
  }
  final playerBoard = MathBingoBoard(values: results.take(9).toList());
  final aiValues = results.toList()..shuffle(random);
  final aiBoard = mode == MathBingoMode.versusAI
      ? MathBingoBoard(values: aiValues.take(9).toList())
      : null;
  return MathBingoPuzzle(
    difficulty: difficulty,
    mode: mode,
    cards: cards,
    playerBoard: playerBoard,
    aiBoard: aiBoard,
  );
}

Set<int> reachableMathBingoNumbers({
  required List<MathBingoCard> cards,
  required MathBingoDifficulty difficulty,
}) {
  final results = <int>{};
  for (var first = 0; first < cards.length; first++) {
    for (var second = first + 1; second < cards.length; second++) {
      _addResults(
        results,
        [cards[first].value, cards[second].value],
        difficulty,
      );
      for (var third = second + 1; third < cards.length; third++) {
        _addResults(
          results,
          [cards[first].value, cards[second].value, cards[third].value],
          difficulty,
        );
      }
    }
  }
  return results;
}

int? calculateMathBingoExpression({
  required List<int> cardValues,
  required MathBingoOperation operation,
}) {
  if (cardValues.length < 2 ||
      cardValues.length > 3 ||
      cardValues.any((value) => value < 0 || value > 9)) {
    return null;
  }
  return operation == MathBingoOperation.addition
      ? cardValues.fold<int>(0, (total, value) => total + value)
      : cardValues.fold<int>(1, (product, value) => product * value);
}

int? evaluateMathBingoClaim({
  required MathBingoPuzzle puzzle,
  required List<int> selectedCardIds,
  required MathBingoOperation operation,
  required MathBingoBoard board,
  required Set<int> claimedSquareIds,
}) {
  if (selectedCardIds.length < 2 ||
      selectedCardIds.length > 3 ||
      selectedCardIds.toSet().length != selectedCardIds.length ||
      !puzzle.operations.contains(operation)) {
    return null;
  }
  final cards = {for (final card in puzzle.cards) card.id: card};
  if (selectedCardIds.any((id) => !cards.containsKey(id))) return null;
  final result = calculateMathBingoExpression(
    cardValues: selectedCardIds.map((id) => cards[id]!.value).toList(),
    operation: operation,
  );
  if (result == null ||
      !board.values.asMap().entries.any(
        (entry) =>
            entry.value == result && !claimedSquareIds.contains(entry.key),
      )) {
    return null;
  }
  return result;
}

bool hasMathBingo(List<int> claimedSquareIds) {
  const lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];
  final claimed = claimedSquareIds.toSet();
  return lines.any((line) => line.every(claimed.contains));
}

MathBingoMove? findMathBingoAiMove({
  required MathBingoPuzzle puzzle,
  required MathBingoBoard board,
  required Set<int> claimedSquareIds,
}) {
  final candidateSquares = [
    for (var index = 0; index < board.values.length; index++)
      if (!claimedSquareIds.contains(index)) index,
  ];
  for (final squareId in candidateSquares) {
    for (final operation in puzzle.operations) {
      for (var first = 0; first < puzzle.cards.length; first++) {
        for (var second = first + 1; second < puzzle.cards.length; second++) {
          final pairs = [
            [first, second],
            for (var third = second + 1; third < puzzle.cards.length; third++)
              [first, second, third],
          ];
          for (final indices in pairs) {
            final ids = indices.map((index) => puzzle.cards[index].id).toList();
            final result = calculateMathBingoExpression(
              cardValues: indices
                  .map((index) => puzzle.cards[index].value)
                  .toList(),
              operation: operation,
            );
            if (result == board.values[squareId]) {
              return MathBingoMove(cardIds: ids, operation: operation);
            }
          }
        }
      }
    }
  }
  return null;
}

void _addResults(
  Set<int> results,
  List<int> values,
  MathBingoDifficulty difficulty,
) {
  if (difficulty != MathBingoDifficulty.medium) {
    results.add(
      calculateMathBingoExpression(
        cardValues: values,
        operation: MathBingoOperation.addition,
      )!,
    );
  }
  if (difficulty != MathBingoDifficulty.easy) {
    results.add(
      calculateMathBingoExpression(
        cardValues: values,
        operation: MathBingoOperation.multiplication,
      )!,
    );
  }
}
