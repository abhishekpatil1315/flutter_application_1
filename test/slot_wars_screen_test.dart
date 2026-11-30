import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/games/slot_wars/slot_wars_screen.dart';
import 'package:flutter_application_1/models/game.dart';
import 'package:flutter_application_1/models/recommendation_engine.dart';
import 'package:flutter_application_1/providers/progress_provider.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tutorial.slot-wars': true});
    await ProgressController.initialize();
  });

  test('Slot Wars is registered as an available Course 2 solo game', () {
    final game = allGames.singleWhere((entry) => entry.id == 'slot-wars');
    expect(game.course, 2);
    expect(game.available, isTrue);
    expect(game.builder, isNotNull);
  });

  testWidgets(
    'screen renders digit cards, objective and tappable equation slots',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SlotWarsScreen(initialDifficulty: GameDifficulty.easy),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Round 1 of 5'), findsOneWidget);
      expect(
        find.text('MAXIMIZE').evaluate().length +
            find.text('MINIMIZE').evaluate().length,
        1,
      );
      expect(find.byType(NumberCard), findsNWidgets(3));
      expect(find.byKey(const ValueKey('slot-wars-slot-0')), findsOneWidget);

      final firstCard = tester.widget<NumberCard>(
        find.byType(NumberCard).first,
      );
      await tester.ensureVisible(find.byType(NumberCard).first);
      await tester.tap(find.byType(NumberCard).first);
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('slot-wars-slot-0')),
      );
      await tester.tap(find.byKey(const ValueKey('slot-wars-slot-0')));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('slot-wars-slot-0')),
          matching: find.text('${firstCard.value}'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('NO TIMER'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
