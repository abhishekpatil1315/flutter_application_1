import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/games/ice_trail/ice_trail_logic.dart';

void main() {
  test('generates unique, solvable five-number trails at every difficulty', () {
    for (final difficulty in IceTrailDifficulty.values) {
      final used = <String>{};
      for (var index = 0; index < difficulty.rounds; index++) {
        final puzzle = createIceTrailPuzzle(
          seed: index,
          difficulty: difficulty,
          excludedPuzzles: used,
        );
        used.add(puzzle.signature);

        expect(puzzle.terms, hasLength(5));
        expect(puzzle.options, hasLength(4));
        expect(puzzle.options.toSet(), hasLength(4));
        expect(puzzle.options, contains(puzzle.answer));
        expect(
          isCorrectIceTrailAnswer(puzzle: puzzle, answer: puzzle.answer),
          isTrue,
        );
        expect(
          isCorrectIceTrailAnswer(
            puzzle: puzzle,
            answer: puzzle.options.firstWhere((option) => option != puzzle.answer),
          ),
          isFalse,
        );
      }
      expect(used, hasLength(difficulty.rounds));
    }
  });

  test('Easy and Medium use signed addition; Hard uses multiplication', () {
    for (final difficulty in [
      IceTrailDifficulty.easy,
      IceTrailDifficulty.medium,
    ]) {
      final puzzle = createIceTrailPuzzle(seed: 41, difficulty: difficulty);
      expect(puzzle.operation, IceTrailOperation.add);
      expect(
        puzzle.terms[1] - puzzle.terms[0],
        puzzle.terms[2] - puzzle.terms[1],
      );
      if (difficulty == IceTrailDifficulty.easy) {
        expect(puzzle.terms.every((term) => term > 0), isTrue);
      }
    }

    final hard = createIceTrailPuzzle(
      seed: 41,
      difficulty: IceTrailDifficulty.hard,
    );
    expect(hard.operation, IceTrailOperation.multiply);
    expect(hard.terms[1] * hard.step, hard.terms[2]);
    expect(hard.terms[2] * hard.step, hard.terms[3]);
  });
}
