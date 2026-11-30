import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/games/factor_frenzy/factor_frenzy_screen.dart';
import 'package:flutter_application_1/models/child_profile.dart';
import 'package:flutter_application_1/models/game.dart';
import 'package:flutter_application_1/models/recommendation_engine.dart';
import 'package:flutter_application_1/providers/progress_provider.dart';
import 'package:flutter_application_1/screens/home_screen.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tutorial.factor-frenzy': true});
    await ProgressController.initialize();
  });

  test('Factor Frenzy is a separate available Course 2 game', () {
    final game = allGames.singleWhere((entry) => entry.id == 'factor-frenzy');
    expect(game.course, 2);
    expect(game.available, isTrue);
    expect(game.builder, isNotNull);
  });

  testWidgets('correct factors are collected and wrong cards remain', (
    tester,
  ) async {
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
        child: const MaterialApp(
          home: FactorFrenzyScreen(initialDifficulty: GameDifficulty.easy),
        ),
      ),
    );
    await tester.pump();

    final target = int.parse(
      tester
          .widget<Text>(find.byKey(const ValueKey('factor-frenzy-target')))
          .data!,
    );
    final cards = tester
        .widgetList<NumberCard>(find.byType(NumberCard))
        .toList();
    expect(cards, hasLength(16));
    expect(cards.every((card) => card.value >= 1 && card.value <= 9), isTrue);
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);

    final wrongIndex = cards.indexWhere(
      (card) => !isFactorValue(target, card.value),
    );
    expect(wrongIndex, greaterThanOrEqualTo(0));
    await tester.tap(find.byType(NumberCard).at(wrongIndex));
    await tester.pump();
    expect(find.byType(NumberCard), findsNWidgets(16));
    expect(find.textContaining('is not a factor'), findsOneWidget);
    expect(container.read(progressProvider).coins, 20);

    final correctIndex = tester
        .widgetList<NumberCard>(find.byType(NumberCard))
        .toList()
        .indexWhere((card) => isFactorValue(target, card.value));
    expect(correctIndex, greaterThanOrEqualTo(0));
    await tester.tap(find.byType(NumberCard).at(correctIndex));
    await tester.pumpAndSettle();
    expect(find.byType(NumberCard), findsNWidgets(15));
    expect(container.read(progressProvider).coins, 21);
    expect(find.textContaining('+1 coin!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hard refresh changes the target every ten seconds', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FactorFrenzyScreen(initialDifficulty: GameDifficulty.hard),
        ),
      ),
    );
    await tester.pump();
    final initialTarget = tester
        .widget<Text>(find.byKey(const ValueKey('factor-frenzy-target')))
        .data;
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 300));

    final refreshedTarget = tester
        .widget<Text>(find.byKey(const ValueKey('factor-frenzy-target')))
        .data;
    expect(refreshedTarget, isNot(initialTarget));
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Medium refresh keeps its target and only shows the round timer',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: FactorFrenzyScreen(initialDifficulty: GameDifficulty.medium),
          ),
        ),
      );
      await tester.pump();
      final initialTarget = tester
          .widget<Text>(find.byKey(const ValueKey('factor-frenzy-target')))
          .data;
      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 300));

      final refreshedTarget = tester
          .widget<Text>(find.byKey(const ValueKey('factor-frenzy-target')))
          .data;
      expect(refreshedTarget, initialTarget);
      expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('round expiry presents results and stops the timer', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tutorial.factor-frenzy': true});
    await ProgressController.initialize();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FactorFrenzyScreen(initialDifficulty: GameDifficulty.easy),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();

    expect(find.text('Factor Frenzy complete!'), findsOneWidget);
    expect(find.text('Play Again'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Course 2 journey node launches Factor Frenzy', (tester) async {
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

    await tester.ensureVisible(find.text('Factor Frenzy'));
    await tester.tap(find.text('Factor Frenzy'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('TARGET 12 · Find every factor card'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Play').last);
    await tester.pumpAndSettle();
    expect(find.text('Set up Factor Frenzy'), findsOneWidget);
    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('factor-frenzy-target')), findsOneWidget);
    expect(find.byType(NumberCard), findsNWidgets(20));
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

bool isFactorValue(int target, int value) =>
    target > 0 && value > 0 && target % value == 0;
