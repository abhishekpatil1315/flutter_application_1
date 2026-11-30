import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/games/fraction_clash/fraction_clash_screen.dart';
import 'package:flutter_application_1/models/game.dart';
import 'package:flutter_application_1/models/recommendation_engine.dart';
import 'package:flutter_application_1/providers/progress_provider.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tutorial.fraction-clash': true});
    await ProgressController.initialize();
  });

  test('Fraction Clash is registered as an available Course 2 game', () {
    final game = allGames.singleWhere((entry) => entry.id == 'fraction-clash');
    expect(game.course, 2);
    expect(game.available, isTrue);
    expect(game.builder, isNotNull);
  });

  testWidgets(
    'Easy screen builds a fraction from digit cards without a timer',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: FractionClashScreen(initialDifficulty: GameDifficulty.easy),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1/5'), findsOneWidget);
      expect(find.textContaining('proper fraction'), findsOneWidget);
      expect(find.byType(NumberCard), findsNWidgets(4));
      expect(find.text('NO TIMER'), findsOneWidget);
      expect(find.text('Submit'), findsOneWidget);

      final cardValues = tester
          .widgetList<NumberCard>(find.byType(NumberCard))
          .map((card) => card.value)
          .toList();
      final answerValues = cardValues.take(2).toList();
      for (final digit in answerValues) {
        await tester.tap(find.byKey(ValueKey('fraction-clash-card-$digit')));
        await tester.pump();
        await tester.tap(find.textContaining('Place $digit in'));
        await tester.pump();
      }

      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Not quite').evaluate().isNotEmpty ||
            find.textContaining('Correct!').evaluate().isNotEmpty,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Local multiplayer passes an incorrect challenge to Player 2', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FractionClashScreen(
            initialDifficulty: GameDifficulty.hard,
            localMultiplayer: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('fraction-clash-card-0')));
    await tester.pump();
    await tester.tap(find.text('Place 0 in the numerator'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('fraction-clash-card-1')));
    await tester.pump();
    await tester.tap(find.text('Place 1 in the denominator'));
    await tester.pump();
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Player 2’s turn'), findsOneWidget);
    expect(find.textContaining('Player 2, your turn.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
