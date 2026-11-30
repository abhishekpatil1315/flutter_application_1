import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/games/fair_share/fair_share_screen.dart';
import 'package:flutter_application_1/models/child_profile.dart';
import 'package:flutter_application_1/models/game.dart';
import 'package:flutter_application_1/models/recommendation_engine.dart';
import 'package:flutter_application_1/providers/progress_provider.dart';
import 'package:flutter_application_1/screens/home_screen.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tutorial.fair-share': true});
    await ProgressController.initialize();
  });

  test('Fair Share is registered as an available Course 2 game', () {
    final game = allGames.singleWhere((entry) => entry.id == 'fair-share');
    expect(game.course, 2);
    expect(game.available, isTrue);
    expect(game.builder, isNotNull);
  });

  testWidgets('Easy challenge accepts a valid card grouping', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FairShareScreen(initialDifficulty: GameDifficulty.easy),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1/5'), findsOneWidget);
    expect(find.textContaining('into 2 groups'), findsOneWidget);
    expect(find.byType(NumberCard), findsNWidgets(4));
    expect(find.text('SOLO · NO TIMER'), findsOneWidget);

    final values = <int, int>{
      for (var id = 0; id < 4; id++)
        id: tester
            .widget<NumberCard>(
              find.descendant(
                of: find.byKey(ValueKey('fair-share-card-$id')),
                matching: find.byType(NumberCard),
              ),
            )
            .value,
    };
    final target = values.values.fold<int>(0, (sum, value) => sum + value) ~/ 2;
    final groupZero = values.keys.take(2).toList();
    for (final firstId in values.keys) {
      final secondId = values.keys.firstWhere(
        (id) => id != firstId && values[firstId]! + values[id]! == target,
        orElse: () => -1,
      );
      if (secondId >= 0) {
        groupZero
          ..clear()
          ..addAll([firstId, secondId]);
        break;
      }
    }
    expect(groupZero.length, 2);
    final groupOne = values.keys.where((id) => !groupZero.contains(id));

    for (var group = 0; group < 2; group++) {
      final ids = group == 0 ? groupZero : groupOne;
      for (final id in ids) {
        final card = find.byKey(ValueKey('fair-share-card-$id'));
        await tester.ensureVisible(card);
        await tester.tap(card);
        await tester.pump();
        final placeButton = find.byKey(
          ValueKey('fair-share-place-group-$group'),
        );
        await tester.ensureVisible(placeButton);
        await tester.tap(placeButton);
        await tester.pump();
      }
    }

    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Fair Share! Every group has'), findsOneWidget);
    expect(find.text('Next Challenge'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Course 2 journey node launches Fair Share', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container
        .read(progressProvider.notifier)
        .addProfile(const ChildProfile(name: 'Ari', grade: 3, avatar: 'Fox'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Fair Share'));
    await tester.tap(find.text('Fair Share'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Sample: Share 20 across 2 equal groups'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Play').last);
    await tester.pumpAndSettle();
    expect(find.text('Set up Fair Share'), findsOneWidget);
    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    expect(find.text('Fair Share'), findsOneWidget);
    expect(find.text('SOLO · NO TIMER'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
