import 'dart:math';

enum SlotWarsDifficulty { easy, medium, hard }

enum SlotWarsObjective { maximize, minimize, target }

class SlotWarsPuzzle {
  const SlotWarsPuzzle({
    required this.expression,
    required this.cards,
    required this.objective,
    required this.optimalValue,
    this.target,
  });

  final String expression;
  final List<int> cards;
  final SlotWarsObjective objective;
  final double optimalValue;
  final double? target;

  int get slotCount => '_'.allMatches(expression).length;
}

SlotWarsPuzzle createSlotWarsPuzzle({
  required int seed,
  required SlotWarsDifficulty difficulty,
}) {
  final random = Random(seed);
  final templates = switch (difficulty) {
    SlotWarsDifficulty.easy => const ['_ + _ - _', '_ - _ + _'],
    SlotWarsDifficulty.medium => const [
      '_ + _ * _',
      '_ * _ + _',
      '_ * _ / _',
    ],
    SlotWarsDifficulty.hard => const [
      '- _ + ( _ * _ ) - _',
      '( _ - _ ) * _ + _',
      '- ( _ + _ ) * _ + _',
    ],
  };
  final expression = templates[random.nextInt(templates.length)];
  final slotCount = '_'.allMatches(expression).length;
  for (var attempt = 0; attempt < 500; attempt++) {
    final cards = List<int>.generate(10, (digit) => digit)..shuffle(random);
    final selectedCards = cards.take(slotCount).toList(growable: false);
    final values = <double>[];
    for (final arrangement in slotWarsPermutations(selectedCards)) {
      final result = evaluateSlotWarsExpression(expression, arrangement);
      if (result != null) values.add(result);
    }
    if (values.isEmpty) continue;

    final objective = difficulty == SlotWarsDifficulty.hard &&
            random.nextInt(3) == 0
        ? SlotWarsObjective.target
        : random.nextBool()
        ? SlotWarsObjective.maximize
        : SlotWarsObjective.minimize;
    final target = objective == SlotWarsObjective.target
        ? values[random.nextInt(values.length)]
        : null;
    final optimum = objective == SlotWarsObjective.maximize
        ? values.reduce(max)
        : objective == SlotWarsObjective.minimize
        ? values.reduce(min)
        : target!;
    return SlotWarsPuzzle(
      expression: expression,
      cards: List.unmodifiable(selectedCards),
      objective: objective,
      optimalValue: optimum,
      target: target,
    );
  }
  throw StateError('Unable to generate a valid Slot Wars puzzle.');
}

List<List<int>> slotWarsPermutations(List<int> values) {
  final result = <List<int>>[];
  final used = List<bool>.filled(values.length, false);
  final current = <int>[];

  void visit() {
    if (current.length == values.length) {
      result.add(List.unmodifiable(current));
      return;
    }
    for (var index = 0; index < values.length; index++) {
      if (used[index]) continue;
      used[index] = true;
      current.add(values[index]);
      visit();
      current.removeLast();
      used[index] = false;
    }
  }

  visit();
  return result;
}

double? evaluateSlotWarsExpression(String expression, List<int> values) {
  if (values.any((value) => value < 0 || value > 9) ||
      '_'.allMatches(expression).length != values.length) {
    return null;
  }
  var slot = 0;
  final substituted = expression.replaceAllMapped(
    RegExp(r'_'),
    (_) => '${values[slot++]}',
  );
  final tokens = RegExp(r'\d+|[()+\-*/]').allMatches(substituted)
      .map((match) => match.group(0)!)
      .toList();
  final output = <String>[];
  final operators = <String>[];
  var expectingOperand = true;

  int precedence(String operator) => switch (operator) {
    'u-' => 3,
    '*' || '/' => 2,
    '+' || '-' => 1,
    _ => 0,
  };

  for (final token in tokens) {
    if (RegExp(r'^\d+$').hasMatch(token)) {
      if (!expectingOperand) return null;
      output.add(token);
      expectingOperand = false;
    } else if (token == '(') {
      if (!expectingOperand) return null;
      operators.add(token);
      expectingOperand = true;
    } else if (token == ')') {
      if (expectingOperand) return null;
      while (operators.isNotEmpty && operators.last != '(') {
        output.add(operators.removeLast());
      }
      if (operators.isEmpty) return null;
      operators.removeLast();
      expectingOperand = false;
    } else {
      final operator = token == '-' && expectingOperand ? 'u-' : token;
      if (operator != 'u-' && expectingOperand) return null;
      while (operators.isNotEmpty &&
          operators.last != '(' &&
          (precedence(operators.last) > precedence(operator) ||
              (precedence(operators.last) == precedence(operator) &&
                  operator != 'u-'))) {
        output.add(operators.removeLast());
      }
      operators.add(operator);
      expectingOperand = true;
    }
  }
  if (expectingOperand) return null;
  while (operators.isNotEmpty) {
    final operator = operators.removeLast();
    if (operator == '(') return null;
    output.add(operator);
  }

  final stack = <double>[];
  for (final token in output) {
    if (RegExp(r'^\d+$').hasMatch(token)) {
      stack.add(double.parse(token));
      continue;
    }
    if (token == 'u-') {
      if (stack.isEmpty) return null;
      stack.add(-stack.removeLast());
      continue;
    }
    if (stack.length < 2) return null;
    final right = stack.removeLast();
    final left = stack.removeLast();
    final value = switch (token) {
      '+' => left + right,
      '-' => left - right,
      '*' => left * right,
      '/' => right == 0 ? double.nan : left / right,
      _ => double.nan,
    };
    if (!value.isFinite) return null;
    stack.add(value);
  }
  return stack.length == 1 ? stack.single : null;
}

bool isSlotWarsAnswerCorrect({
  required SlotWarsPuzzle puzzle,
  required List<int> arrangement,
}) {
  if (arrangement.length != puzzle.slotCount ||
      arrangement.toSet().length != arrangement.length ||
      arrangement.any((digit) => !puzzle.cards.contains(digit))) {
    return false;
  }
  final result = evaluateSlotWarsExpression(puzzle.expression, arrangement);
  if (result == null) return false;
  final expected = puzzle.target ?? puzzle.optimalValue;
  return (result - expected).abs() < 1e-9;
}
