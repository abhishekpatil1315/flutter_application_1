import 'dart:math';

enum FractionClashDifficulty { easy, medium, hard }

enum FractionClashChallenge {
  optimize,
  between,
  multiply,
  simplify,
  multiplyAndSimplify,
}

class FractionValue {
  const FractionValue(this.numerator, this.denominator);

  final int numerator;
  final int denominator;

  bool get isValid => numerator >= 0 && denominator > 0;
  String get label => '$numerator/$denominator';
}

class FractionClashPuzzle {
  const FractionClashPuzzle({
    required this.difficulty,
    required this.challenge,
    required this.cards,
    required this.expected,
    this.findLargest,
    this.lowerBound,
    this.upperBound,
    this.leftFactor,
    this.rightFactor,
    this.original,
  });

  final FractionClashDifficulty difficulty;
  final FractionClashChallenge challenge;
  final List<int> cards;
  final FractionValue expected;
  final bool? findLargest;
  final FractionValue? lowerBound;
  final FractionValue? upperBound;
  final FractionValue? leftFactor;
  final FractionValue? rightFactor;
  final FractionValue? original;

  int? get maximumIncorrectAttempts => switch (difficulty) {
    FractionClashDifficulty.easy => null,
    FractionClashDifficulty.medium => 8,
    FractionClashDifficulty.hard => 6,
  };
}

FractionClashPuzzle createFractionClashPuzzle({
  required int seed,
  required FractionClashDifficulty difficulty,
}) {
  final random = Random(seed);
  if (difficulty == FractionClashDifficulty.easy) {
    final cards = List<int>.generate(10, (digit) => digit)..shuffle(random);
    final deck = List<int>.unmodifiable(cards.take(4));
    final findLargest = random.nextBool();
    final candidates = <FractionValue>[
      for (final numerator in deck)
        for (final denominator in deck)
          if (numerator < denominator)
            FractionValue(numerator, denominator),
    ];
    if (candidates.isEmpty) {
      throw StateError('Unable to generate a proper Easy fraction.');
    }
    candidates.sort((a, b) => compareFractions(a, b));
    return FractionClashPuzzle(
      difficulty: difficulty,
      challenge: FractionClashChallenge.optimize,
      cards: deck,
      expected: findLargest ? candidates.last : candidates.first,
      findLargest: findLargest,
    );
  }

  final cards = List<int>.unmodifiable(List<int>.generate(10, (digit) => digit));
  if (difficulty == FractionClashDifficulty.medium) {
    if (random.nextBool()) {
      const bounds = [
        (FractionValue(1, 4), FractionValue(3, 4)),
        (FractionValue(1, 5), FractionValue(3, 5)),
        (FractionValue(1, 3), FractionValue(2, 3)),
        (FractionValue(2, 7), FractionValue(5, 7)),
      ];
      final (lower, upper) = bounds[random.nextInt(bounds.length)];
      return FractionClashPuzzle(
        difficulty: difficulty,
        challenge: FractionClashChallenge.between,
        cards: cards,
        expected: FractionValue(1, 2),
        lowerBound: lower,
        upperBound: upper,
      );
    }
    final examples = const [
      (FractionValue(1, 2), FractionValue(3, 4)),
      (FractionValue(2, 3), FractionValue(3, 4)),
      (FractionValue(2, 5), FractionValue(5, 6)),
      (FractionValue(3, 5), FractionValue(5, 6)),
      (FractionValue(2, 7), FractionValue(7, 8)),
    ];
    final (left, right) = examples[random.nextInt(examples.length)];
    final expected = FractionValue(
      left.numerator * right.numerator,
      left.denominator * right.denominator,
    );
    return FractionClashPuzzle(
      difficulty: difficulty,
      challenge: FractionClashChallenge.multiply,
      cards: cards,
      expected: simplifyFraction(expected),
      leftFactor: left,
      rightFactor: right,
    );
  }

  if (random.nextBool()) {
    final examples = const [
      (FractionValue(2, 3), 6),
      (FractionValue(3, 4), 4),
      (FractionValue(1, 2), 8),
      (FractionValue(2, 5), 6),
    ];
    final (base, multiplier) = examples[random.nextInt(examples.length)];
    final original = FractionValue(
      base.numerator * multiplier,
      base.denominator * multiplier,
    );
    return FractionClashPuzzle(
      difficulty: difficulty,
      challenge: FractionClashChallenge.simplify,
      cards: cards,
      expected: base,
      original: original,
    );
  }

  final examples = const [
    (FractionValue(2, 3), FractionValue(3, 5)),
    (FractionValue(3, 4), FractionValue(2, 3)),
    (FractionValue(2, 5), FractionValue(5, 6)),
    (FractionValue(3, 5), FractionValue(5, 6)),
    (FractionValue(2, 3), FractionValue(3, 4)),
  ];
  final (left, right) = examples[random.nextInt(examples.length)];
  final product = FractionValue(
    left.numerator * right.numerator,
    left.denominator * right.denominator,
  );
  return FractionClashPuzzle(
    difficulty: difficulty,
    challenge: FractionClashChallenge.multiplyAndSimplify,
    cards: cards,
    expected: simplifyFraction(product),
    leftFactor: left,
    rightFactor: right,
  );
}

int compareFractions(FractionValue left, FractionValue right) =>
    (left.numerator * right.denominator).compareTo(
      right.numerator * left.denominator,
    );

int greatestCommonDivisor(int left, int right) {
  var a = left.abs();
  var b = right.abs();
  while (b != 0) {
    final remainder = a % b;
    a = b;
    b = remainder;
  }
  return a;
}

FractionValue simplifyFraction(FractionValue fraction) {
  if (!fraction.isValid) {
    throw ArgumentError.value(fraction, 'fraction', 'Must have denominator > 0.');
  }
  final divisor = greatestCommonDivisor(
    fraction.numerator,
    fraction.denominator,
  );
  return FractionValue(
    fraction.numerator ~/ divisor,
    fraction.denominator ~/ divisor,
  );
}

bool isValidFractionClashAnswer({
  required FractionClashPuzzle puzzle,
  required int numerator,
  required int denominator,
}) {
  if (numerator < 0 ||
      numerator > 9 ||
      denominator < 1 ||
      denominator > 9 ||
      !puzzle.cards.contains(numerator) ||
      !puzzle.cards.contains(denominator) ||
      numerator == denominator) {
    return false;
  }
  final answer = FractionValue(numerator, denominator);
  return switch (puzzle.challenge) {
    FractionClashChallenge.optimize =>
      numerator < denominator &&
          compareFractions(answer, puzzle.expected) == 0,
    FractionClashChallenge.between =>
      compareFractions(answer, puzzle.lowerBound!) > 0 &&
          compareFractions(answer, puzzle.upperBound!) < 0,
    FractionClashChallenge.multiply => compareFractions(
      answer,
      puzzle.expected,
    ) == 0,
    FractionClashChallenge.simplify ||
    FractionClashChallenge.multiplyAndSimplify =>
      greatestCommonDivisor(numerator, denominator) == 1 &&
          compareFractions(answer, puzzle.expected) == 0,
  };
}
