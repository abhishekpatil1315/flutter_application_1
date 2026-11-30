import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/games/decimal_dash/decimal_dash_screen.dart';
import 'package:flutter_application_1/models/child_profile.dart';
import 'package:flutter_application_1/models/game.dart';
import 'package:flutter_application_1/models/recommendation_engine.dart';
import 'package:flutter_application_1/providers/progress_provider.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tutorial.decimal-dash': true});
    await ProgressController.initialize();
  });

  test('Decimal Dash is an available Course 2 game', () {
    final game = allGames.singleWhere((entry) => entry.id == 'decimal-dash');
    expect(game.course, 2);
    expect(game.available, isTrue);
    expect(game.builder, isNotNull);
  });

  testWidgets('Hard fraction conversion can be built from individual cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(progressProvider.notifier).addProfile(
      const ChildProfile(name: 'Ari', grade: 4, avatar: 'Fox'),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: DecimalDashScreen(initialDifficulty: GameDifficulty.hard),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final prompt = tester.widget<Text>(find.textContaining('Convert ')).data!;
    final fraction = RegExp(r'Convert (\d+)/(\d+)').firstMatch(prompt)!;
    final milli =
        int.parse(fraction.group(1)!) * 1000 ~/ int.parse(fraction.group(2)!);
    final digits = [0, (milli ~/ 100) % 10, (milli ~/ 10) % 10];
    final available = <int, int>{
      for (var id = 0; id < 5; id++)
        id: tester
            .widget<NumberCard>(
              find.descendant(
                of: find.byKey(ValueKey('decimal-dash-card-$id')),
                matching: find.byType(NumberCard),
              ),
            )
            .value,
    };
    final unused = available.keys.toList();
    final selectedIds = <int>[];
    for (final digit in digits) {
      final id = unused.firstWhere((id) => available[id] == digit);
      selectedIds.add(id);
      unused.remove(id);
    }

    for (final id in selectedIds) {
      final card = find.byKey(ValueKey('decimal-dash-card-$id'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      await tester.tap(find.textContaining('Place card in slot'));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Correct! +8 XP and +12 coins.'), findsOneWidget);
    expect(find.text('SOLO · NO TIMER'), findsOneWidget);
    expect(container.read(progressProvider).coins, 32);
    expect(container.read(progressProvider).xp, 8);
    expect(tester.takeException(), isNull);
  });
}
