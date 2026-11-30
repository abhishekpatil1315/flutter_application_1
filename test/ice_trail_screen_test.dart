import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/games/ice_trail/ice_trail_screen.dart';
import 'package:flutter_application_1/models/game.dart';
import 'package:flutter_application_1/models/recommendation_engine.dart';
import 'package:flutter_application_1/providers/progress_provider.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tutorial.ice-trail': true});
    await ProgressController.initialize();
  });

  test('Ice Trail is registered as an available Course 3 game', () {
    final game = allGames.singleWhere((entry) => entry.id == 'ice-trail');
    expect(game.course, 3);
    expect(game.available, isTrue);
    expect(game.builder, isNotNull);
  });

  testWidgets('wrong choice keeps the round; correct choice awards rewards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: IceTrailScreen(initialDifficulty: GameDifficulty.hard),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initialCoins = container.read(progressProvider).coins;
    final initialXp = container.read(progressProvider).xp;

    int readStone(int index) => tester
        .widget<NumberCard>(
          find.descendant(
            of: find.byKey(ValueKey('ice-trail-stone-$index')),
            matching: find.byType(NumberCard),
          ),
        )
        .value;
    final previous = readStone(1);
    final current = readStone(2);
    final multiplier = current ~/ previous;
    final answer = current * multiplier;
    final wrongAnswer = tester
        .widgetList<NumberCard>(find.byType(NumberCard))
        .map((card) => card.value)
        .firstWhere(
          (value) =>
              value != answer &&
              find
                  .byKey(ValueKey('ice-trail-option-$value'))
                  .evaluate()
                  .isNotEmpty,
        );

    final wrongOption = find.byKey(ValueKey('ice-trail-option-$wrongAnswer'));
    await tester.ensureVisible(wrongOption);
    await tester.tap(wrongOption);
    await tester.pump();
    await tester.ensureVisible(find.text('CHECK ANSWER'));
    await tester.tap(find.text('CHECK ANSWER'));
    await tester.pumpAndSettle();
    expect(find.text('1/5'), findsOneWidget);
    expect(container.read(progressProvider).coins, initialCoins);
    expect(
      find.text('Not quite—follow the number pattern again.'),
      findsOneWidget,
    );

    final correctOption = find.byKey(ValueKey('ice-trail-option-$answer'));
    await tester.ensureVisible(correctOption);
    await tester.tap(correctOption);
    await tester.ensureVisible(find.text('CHECK ANSWER'));
    await tester.tap(find.text('CHECK ANSWER'));
    await tester.pumpAndSettle();

    expect(find.text('Great trail! +8 XP and +12 coins.'), findsOneWidget);
    expect(container.read(progressProvider).coins, initialCoins + 12);
    expect(container.read(progressProvider).xp, initialXp + 8);
    expect(tester.takeException(), isNull);
  });
}
