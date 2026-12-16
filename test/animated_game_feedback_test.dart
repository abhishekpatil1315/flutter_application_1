import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/widgets/animated_game_feedback.dart';
import 'package:flutter_application_1/widgets/animated_reward_stars.dart';
import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  testWidgets('answer feedback transitions from a retry to a correct answer', (
    tester,
  ) async {
    var isCorrect = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedGameFeedback(
                    message: isCorrect ? 'Correct!' : 'Try again',
                    isPositive: isCorrect,
                  ),
                  ElevatedButton(
                    onPressed: () => setState(() => isCorrect = true),
                    child: const Text('Answer correctly'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);

    await tester.tap(find.text('Answer correctly'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Correct!'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reward stars announce the earned count accessibly', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AnimatedRewardStars(stars: 2))),
    );
    await tester.pumpAndSettle();

    final hasAccessibleStarLabel = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .any((semantics) => semantics.properties.label == '2 out of 3 stars');
    expect(hasAccessibleStarLabel, isTrue);
    expect(find.text('★★☆'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('newly dealt number cards transition from the old value', (
    tester,
  ) async {
    var value = 10;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                SizedBox(
                  width: 90,
                  height: 110,
                  child: NumberCard(value: value),
                ),
                ElevatedButton(
                  onPressed: () => setState(() => value = 11),
                  child: const Text('Deal next card'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Deal next card'));
    await tester.pump();

    expect(find.text('10'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('10'), findsNothing);
    expect(find.text('11'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
