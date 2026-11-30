import 'dart:math';

enum DecimalDashDifficulty { easy, medium, hard }

enum DecimalDashObjective {
  largest,
  smallest,
  closest,
  rounding,
  fractionToDecimal,
}

enum DecimalRoundingPlace { whole, tenth }

class DecimalDashCard {
  const DecimalDashCard({required this.id, required this.value});

  final int id;
  final int value;
}

class DecimalDashPuzzle {
  DecimalDashPuzzle({
    required this.difficulty,
    required this.objective,
    required this.decimalPlaces,
    required this.expectedMilli,
    required List<DecimalDashCard> cards,
    this.targetMilli,
    this.questionMilli,
    this.roundingPlace,
    this.fractionNumerator,
    this.fractionDenominator,
  }) : cards = List.unmodifiable(cards);

  final DecimalDashDifficulty difficulty;
  final DecimalDashObjective objective;
  final int decimalPlaces;
  final int expectedMilli;
  final List<DecimalDashCard> cards;
  final int? targetMilli;
  final int? questionMilli;
  final DecimalRoundingPlace? roundingPlace;
  final int? fractionNumerator;
  final int? fractionDenominator;

  int get slotCount => decimalPlaces + 1;
}

DecimalDashPuzzle createDecimalDashPuzzle({
  required int seed,
  required DecimalDashDifficulty difficulty,
}) {
  final random = Random(seed);
  return switch (difficulty) {
    DecimalDashDifficulty.easy => _createEasyPuzzle(random),
    DecimalDashDifficulty.medium => _createRoundingPuzzle(random),
    DecimalDashDifficulty.hard => _createFractionPuzzle(random),
  };
}

bool isValidDecimalDashAnswer({
  required DecimalDashPuzzle puzzle,
  required List<int> selectedCardIds,
}) {
  if (selectedCardIds.length != puzzle.slotCount ||
      selectedCardIds.toSet().length != selectedCardIds.length) {
    return false;
  }
  final cardsById = {for (final card in puzzle.cards) card.id: card};
  if (selectedCardIds.any((id) => !cardsById.containsKey(id))) return false;
  final digits = selectedCardIds
      .map((id) => cardsById[id]!.value)
      .toList(growable: false);
  final milli = decimalDigitsToMilli(
    digits: digits,
    decimalPlaces: puzzle.decimalPlaces,
  );
  return switch (puzzle.objective) {
    DecimalDashObjective.largest =>
      milli == _extremeMilli(puzzle.cards.map((card) => card.value), largest: true),
    DecimalDashObjective.smallest =>
      milli == _extremeMilli(puzzle.cards.map((card) => card.value), largest: false),
    DecimalDashObjective.closest => _isClosestAnswer(puzzle, milli),
    DecimalDashObjective.rounding ||
    DecimalDashObjective.fractionToDecimal => milli == puzzle.expectedMilli,
  };
}

int roundDecimalMilli(int valueMilli, DecimalRoundingPlace place) =>
    switch (place) {
      DecimalRoundingPlace.whole => ((valueMilli + 500) ~/ 1000) * 1000,
      DecimalRoundingPlace.tenth => ((valueMilli + 50) ~/ 100) * 100,
    };

int decimalDigitsToMilli({
  required List<int> digits,
  required int decimalPlaces,
}) {
  if (decimalPlaces < 0 ||
      decimalPlaces > 3 ||
      digits.length != decimalPlaces + 1 ||
      digits.any((digit) => digit < 0 || digit > 9)) {
    throw ArgumentError('Decimal digits must match a 0–3 place value format.');
  }
  var value = digits.first * 1000;
  for (var index = 1; index < digits.length; index++) {
    value += digits[index] * _powerOfTen(3 - index);
  }
  return value;
}

String formatDecimalMilli(int valueMilli, {int minimumPlaces = 0}) {
  if (valueMilli < 0 || minimumPlaces < 0 || minimumPlaces > 3) {
    throw ArgumentError('Decimal values and places must be non-negative.');
  }
  final whole = valueMilli ~/ 1000;
  var fraction = (valueMilli % 1000).toString().padLeft(3, '0');
  while (fraction.length > minimumPlaces && fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  return fraction.isEmpty ? '$whole' : '$whole.$fraction';
}

DecimalDashPuzzle _createEasyPuzzle(Random random) {
  final digits = List<int>.generate(10, (digit) => digit)..shuffle(random);
  final availableDigits = digits.take(4).toList();
  final objectives = [
    DecimalDashObjective.largest,
    DecimalDashObjective.smallest,
    DecimalDashObjective.closest,
  ];
  final objective = objectives[random.nextInt(objectives.length)];
  int? targetMilli;
  late int expectedMilli;

  if (objective == DecimalDashObjective.largest) {
    expectedMilli = _extremeMilli(availableDigits, largest: true);
  } else if (objective == DecimalDashObjective.smallest) {
    expectedMilli = _extremeMilli(availableDigits, largest: false);
  } else {
    final arrangements = _arrangements(availableDigits);
    final uniqueTarget = _findUniqueClosestTarget(arrangements, random);
    targetMilli = uniqueTarget.$1;
    expectedMilli = uniqueTarget.$2;
  }

  availableDigits.shuffle(random);
  return DecimalDashPuzzle(
    difficulty: DecimalDashDifficulty.easy,
    objective: objective,
    decimalPlaces: 3,
    expectedMilli: expectedMilli,
    targetMilli: targetMilli,
    cards: _cardsFromDigits(availableDigits),
  );
}

DecimalDashPuzzle _createRoundingPuzzle(Random random) {
  final questionMilli = 1000 + random.nextInt(8000);
  final place = random.nextBool()
      ? DecimalRoundingPlace.whole
      : DecimalRoundingPlace.tenth;
  final expectedMilli = roundDecimalMilli(questionMilli, place);
  final decimalPlaces = place == DecimalRoundingPlace.whole ? 0 : 1;
  final answerDigits = _digitsForMilli(expectedMilli, decimalPlaces);
  final cardDigits = [...answerDigits];
  while (cardDigits.length < 5) {
    cardDigits.add(random.nextInt(10));
  }
  cardDigits.shuffle(random);
  return DecimalDashPuzzle(
    difficulty: DecimalDashDifficulty.medium,
    objective: DecimalDashObjective.rounding,
    decimalPlaces: decimalPlaces,
    expectedMilli: expectedMilli,
    questionMilli: questionMilli,
    roundingPlace: place,
    cards: _cardsFromDigits(cardDigits),
  );
}

DecimalDashPuzzle _createFractionPuzzle(Random random) {
  const fractions = [
    (1, 2),
    (1, 4),
    (3, 4),
    (2, 5),
    (3, 5),
    (7, 10),
    (3, 20),
    (1, 25),
    (9, 20),
    (3, 50),
  ];
  final (numerator, denominator) = fractions[random.nextInt(fractions.length)];
  final expectedMilli = numerator * 1000 ~/ denominator;
  final answerDigits = _digitsForMilli(expectedMilli, 2);
  final cardDigits = [...answerDigits];
  while (cardDigits.length < 5) {
    cardDigits.add(random.nextInt(10));
  }
  cardDigits.shuffle(random);
  return DecimalDashPuzzle(
    difficulty: DecimalDashDifficulty.hard,
    objective: DecimalDashObjective.fractionToDecimal,
    decimalPlaces: 2,
    expectedMilli: expectedMilli,
    fractionNumerator: numerator,
    fractionDenominator: denominator,
    cards: _cardsFromDigits(cardDigits),
  );
}

List<DecimalDashCard> _cardsFromDigits(List<int> digits) => [
  for (var index = 0; index < digits.length; index++)
    DecimalDashCard(id: index, value: digits[index]),
];

List<int> _digitsForMilli(int milli, int decimalPlaces) {
  final digits = <int>[milli ~/ 1000];
  for (var place = 1; place <= decimalPlaces; place++) {
    digits.add((milli ~/ _powerOfTen(3 - place)) % 10);
  }
  return digits;
}

int _extremeMilli(Iterable<int> source, {required bool largest}) {
  final digits = source.toList()
    ..sort(largest ? (a, b) => b.compareTo(a) : (a, b) => a.compareTo(b));
  return decimalDigitsToMilli(digits: digits, decimalPlaces: 3);
}

List<int> _arrangements(List<int> values) {
  final results = <int>[];
  void generate(List<int> remaining, List<int> current) {
    if (remaining.isEmpty) {
      results.add(decimalDigitsToMilli(digits: current, decimalPlaces: 3));
      return;
    }
    for (var index = 0; index < remaining.length; index++) {
      final next = [...remaining]..removeAt(index);
      current.add(remaining[index]);
      generate(next, current);
      current.removeLast();
    }
  }

  generate(values, []);
  return results;
}

(int, int) _findUniqueClosestTarget(List<int> arrangements, Random random) {
  for (var attempt = 0; attempt < 100; attempt++) {
    final target = random.nextInt(10000);
    final distances = arrangements
        .map((value) => (value - target).abs())
        .toList();
    final minimum = distances.reduce(min);
    if (distances.where((distance) => distance == minimum).length == 1) {
      return (target, arrangements[distances.indexOf(minimum)]);
    }
  }
  final answer = arrangements[random.nextInt(arrangements.length)];
  return (answer, answer);
}

bool _isClosestAnswer(DecimalDashPuzzle puzzle, int answerMilli) {
  final target = puzzle.targetMilli!;
  final minimumDifference = _arrangements(
    puzzle.cards.map((card) => card.value).toList(),
  ).map((value) => (value - target).abs()).reduce(min);
  return (answerMilli - target).abs() == minimumDifference;
}

int _powerOfTen(int exponent) {
  var value = 1;
  for (var index = 0; index < exponent; index++) {
    value *= 10;
  }
  return value;
}
