import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/widgets/number_card.dart';

void main() {
  testWidgets('selecting a number card gently scales it up', (tester) async {
    var selected = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Center(
              child: SizedBox(
                width: 90,
                height: 110,
                child: NumberCard(
                  value: 3,
                  selected: selected,
                  onTap: () => setState(() => selected = !selected),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(NumberCard));
    await tester.pump();

    final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, 1.045);
    expect(scale.duration, const Duration(milliseconds: 170));

    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('selected cards respect the reduced-motion setting', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(
            body: SizedBox(
              width: 90,
              height: 110,
              child: NumberCard(value: 3, selected: true),
            ),
          ),
        ),
      ),
    );

    final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, 1);
    expect(scale.duration, Duration.zero);
  });
}
