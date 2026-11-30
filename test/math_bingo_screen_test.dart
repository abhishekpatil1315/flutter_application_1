import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/games/math_bingo/math_bingo_screen.dart';
import 'package:flutter_application_1/games/math_bingo/math_bingo_logic.dart';
import 'package:flutter_application_1/models/game.dart';
import 'package:flutter_application_1/models/recommendation_engine.dart';
import 'package:flutter_application_1/providers/progress_provider.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tutorial.math-bingo': true});
    await ProgressController.initialize();
  });

  test('Math Bingo is an available Course 2 game', () {
    final game = allGames.singleWhere((entry) => entry.id == 'math-bingo');
    expect(game.course, 2);
    expect(game.available, isTrue);
    expect(game.builder, isNotNull);
  });

  testWidgets('Solo claim validates a real sum and marks its board square', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MathBingoScreen(initialDifficulty: GameDifficulty.easy),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cards = _readCards(tester);
    final board = _readBoard(tester, 'Your Bingo board');
    final move = _findMove(cards, board, MathBingoOperation.addition)!;
    for (final id in move.$1) {
      final card = find.byKey(ValueKey('math-bingo-card-$id'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Claim'));
    await tester.tap(find.text('Claim'));
    await tester.pumpAndSettle();

    expect(find.text('Claimed ${move.$2}! +1 coin.'), findsOneWidget);
    expect(find.text('NO TIMER · THREE IN A ROW TO WIN'), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Player vs AI uses separate boards and lets the AI claim', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MathBingoScreen(
            initialDifficulty: GameDifficulty.hard,
            mode: MathBingoMode.versusAI,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your board'), findsOneWidget);
    expect(find.text('Prof Penguin'), findsOneWidget);
    expect(find.text('NO TIMER · THREE IN A ROW TO WIN'), findsOneWidget);

    final cards = _readCards(tester);
    final board = _readBoard(tester, 'Your board');
    final move = _findMove(cards, board, MathBingoOperation.addition)!;
    for (final id in move.$1) {
      final card = find.byKey(ValueKey('math-bingo-card-$id'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Claim'));
    await tester.tap(find.text('Claim'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.textContaining('Prof Penguin claimed'), findsOneWidget);
    expect(find.textContaining('Your turn!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Map<int, int> _readCards(WidgetTester tester) => {
  for (var id = 0; id < 6; id++)
    id: tester
        .widget<NumberCard>(
          find.descendant(
            of: find.byKey(ValueKey('math-bingo-card-$id')),
            matching: find.byType(NumberCard),
          ),
        )
        .value,
};

List<int> _readBoard(WidgetTester tester, String title) => [
  for (var index = 0; index < 9; index++)
    int.parse(
      tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(ValueKey('$title-square-$index')),
              matching: find.byType(Text),
            ),
          )
          .data!,
    ),
];

(List<int>, int)? _findMove(
  Map<int, int> cards,
  List<int> board,
  MathBingoOperation operation,
) {
  for (var first = 0; first < cards.length; first++) {
    for (var second = first + 1; second < cards.length; second++) {
      final values = [cards[first]!, cards[second]!];
      final result = calculateMathBingoExpression(
        cardValues: values,
        operation: operation,
      )!;
      if (board.contains(result)) return ([first, second], result);
      for (var third = second + 1; third < cards.length; third++) {
        final triple = [...values, cards[third]!];
        final tripleResult = calculateMathBingoExpression(
          cardValues: triple,
          operation: operation,
        )!;
        if (board.contains(tripleResult)) {
          return ([first, second, third], tripleResult);
        }
      }
    }
  }
  return null;
}
