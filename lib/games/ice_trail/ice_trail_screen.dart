import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/recommendation_engine.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/number_card.dart';
import 'ice_trail_logic.dart';

class IceTrailScreen extends ConsumerStatefulWidget {
  const IceTrailScreen({
    this.initialDifficulty = GameDifficulty.medium,
    super.key,
  });

  final GameDifficulty initialDifficulty;

  @override
  ConsumerState<IceTrailScreen> createState() => _IceTrailScreenState();
}

class _IceTrailScreenState extends ConsumerState<IceTrailScreen> {
  final _random = Random();
  final _usedPuzzles = <String>{};
  late IceTrailDifficulty _difficulty;
  late IceTrailPuzzle _puzzle;
  int? _selectedAnswer;
  int _round = 1;
  int _solved = 0;
  int _coinsEarned = 0;
  bool _resolved = false;
  bool _finished = false;
  bool _tutorialVisible = false;
  String? _feedback;

  String get _difficultyKey {
    final profile = ref.read(progressProvider).currentProfile;
    return 'ice-trail.difficulty.profile.${profile ?? 'guest'}';
  }

  @override
  void initState() {
    super.initState();
    _difficulty = _loadDifficulty();
    _dealPuzzle();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showTutorialIfNeeded();
    });
  }

  IceTrailDifficulty _loadDifficulty() {
    final saved = ProgressController.preferences.getString(_difficultyKey);
    for (final difficulty in IceTrailDifficulty.values) {
      if (difficulty.name == saved) return difficulty;
    }
    return IceTrailDifficulty.values[widget.initialDifficulty.index];
  }

  void _dealPuzzle() {
    _puzzle = createIceTrailPuzzle(
      seed: _random.nextInt(0x7fffffff),
      difficulty: _difficulty,
      excludedPuzzles: _usedPuzzles,
    );
    _usedPuzzles.add(_puzzle.signature);
    _selectedAnswer = null;
    _resolved = false;
    _feedback = null;
  }

  Future<void> _showTutorialIfNeeded() async {
    if (ProgressController.preferences.getBool('tutorial.ice-trail') == true) {
      return;
    }
    await ProgressController.preferences.setBool('tutorial.ice-trail', true);
    if (mounted) await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (!mounted || _tutorialVisible) return;
    _tutorialVisible = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to play Ice Trail'),
        content: const Text(
          'Follow the number trail and choose the missing stepping stone. '
          'Easy counts forward; Medium crosses zero with positive or negative '
          'jumps; Hard multiplies each number. Solve five trails to finish. '
          'There is no timer.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Let’s go'),
          ),
        ],
      ),
    );
    _tutorialVisible = false;
  }

  Future<void> _changeDifficulty(IceTrailDifficulty difficulty) async {
    if (_difficulty == difficulty || _finished) return;
    setState(() {
      _difficulty = difficulty;
      _round = 1;
      _solved = 0;
      _coinsEarned = 0;
      _usedPuzzles.clear();
      _dealPuzzle();
    });
    await ProgressController.preferences.setString(
      _difficultyKey,
      difficulty.name,
    );
  }

  Future<void> _checkAnswer() async {
    final answer = _selectedAnswer;
    if (_resolved || answer == null) return;
    if (!isCorrectIceTrailAnswer(puzzle: _puzzle, answer: answer)) {
      setState(() => _feedback = 'Not quite—follow the number pattern again.');
      return;
    }
    setState(() {
      _resolved = true;
      _solved++;
      _coinsEarned += 12;
      _feedback = 'Great trail! +8 XP and +12 coins.';
    });
    await ref
        .read(progressProvider.notifier)
        .awardRoundReward(xp: 8, coins: 12);
  }

  Future<void> _nextRound() async {
    if (_round == _difficulty.rounds) {
      await _finishGame();
      return;
    }
    setState(() {
      _round++;
      _dealPuzzle();
    });
  }

  Future<void> _finishGame() async {
    if (_finished) return;
    _finished = true;
    final stars = _solved == 5
        ? 3
        : _solved >= 3
        ? 2
        : _solved > 0
        ? 1
        : 0;
    await ref
        .read(progressProvider.notifier)
        .recordGameReward(gameId: 'ice-trail', xp: 0, coins: 0, stars: stars);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Trail complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${'★' * stars}${'☆' * (3 - stars)}',
              style: const TextStyle(fontSize: 32, color: AppColors.gold),
            ),
            Text('Correct trails: $_solved of ${_difficulty.rounds}'),
            Text('Rewards: +${_solved * 8} XP · +$_coinsEarned coins'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Back to Journey'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _restartGame();
            },
            child: const Text('Play Again'),
          ),
        ],
      ),
    );
  }

  void _restartGame() {
    setState(() {
      _round = 1;
      _solved = 0;
      _coinsEarned = 0;
      _finished = false;
      _usedPuzzles.clear();
      _dealPuzzle();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back to journey',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('Ice Trail'),
      actions: [
        IconButton(
          tooltip: 'How to play',
          onPressed: _showTutorial,
          icon: const Icon(Icons.info_outline_rounded),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(58),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Row(
            children: [
              _RoundPill(round: _round, total: _difficulty.rounds),
              const SizedBox(width: 10),
              Expanded(
                child: SegmentedButton<IceTrailDifficulty>(
                  segments: const [
                    ButtonSegment(
                      value: IceTrailDifficulty.easy,
                      label: Text('Easy'),
                    ),
                    ButtonSegment(
                      value: IceTrailDifficulty.medium,
                      label: Text('Medium'),
                    ),
                    ButtonSegment(
                      value: IceTrailDifficulty.hard,
                      label: Text('Hard'),
                    ),
                  ],
                  selected: {_difficulty},
                  onSelectionChanged: (selection) =>
                      _changeDifficulty(selection.first),
                  showSelectedIcon: false,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _difficulty.name.toUpperCase(),
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Text(
                      '$_solved solved',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  color: const Color(0xFFEAF7FF),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.ac_unit_rounded,
                          size: 32,
                          color: AppColors.skyBlue,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _difficulty == IceTrailDifficulty.easy
                              ? 'Step forward by the same amount'
                              : _difficulty == IceTrailDifficulty.medium
                              ? 'Follow the same jump—even across zero'
                              : 'Multiply each stepping stone by the same number',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'CHOOSE THE MISSING STEPPING STONE',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (
                        var index = 0;
                        index < _puzzle.terms.length;
                        index++
                      ) ...[
                        if (index > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 17,
                              color: AppColors.skyBlue,
                            ),
                          ),
                        _TrailStone(
                          index: index,
                          value: _puzzle.terms[index],
                          missing: index == _puzzle.missingIndex,
                          selected: _selectedAnswer,
                          answer: _puzzle.answer,
                          resolved: _resolved,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'PICK A NUMBER',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final option in _puzzle.options)
                      SizedBox(
                        key: ValueKey('ice-trail-option-$option'),
                        width: 72,
                        height: 100,
                        child: NumberCard(
                          value: option,
                          selected: _selectedAnswer == option,
                          onTap: _resolved
                              ? null
                              : () => setState(() {
                                  _selectedAnswer = option;
                                  _feedback = null;
                                }),
                        ),
                      ),
                  ],
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _feedback!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _resolved
                            ? AppColors.primaryDark
                            : AppColors.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _resolved
                      ? _nextRound
                      : _selectedAnswer == null
                      ? null
                      : _checkAnswer,
                  child: Text(
                    _resolved
                        ? _round == _difficulty.rounds
                              ? 'Finish Trail'
                              : 'Next Trail'
                        : 'CHECK ANSWER',
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'SOLO · NO TIMER · FIVE TRAILS',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RoundPill extends StatelessWidget {
  const _RoundPill({required this.round, required this.total});

  final int round;
  final int total;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.primaryDark,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(
      '$round/$total',
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
    ),
  );
}

class _TrailStone extends StatelessWidget {
  const _TrailStone({
    required this.index,
    required this.value,
    required this.missing,
    required this.selected,
    required this.answer,
    required this.resolved,
  });

  final int index;
  final int value;
  final bool missing;
  final int? selected;
  final int answer;
  final bool resolved;

  @override
  Widget build(BuildContext context) {
    final shownValue = missing
        ? resolved
              ? answer
              : selected ?? value
        : value;
    if (missing && !resolved && selected == null) {
      return SizedBox(
        key: ValueKey('ice-trail-stone-$index'),
        width: 72,
        height: 100,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4C8),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.gold, width: 2.5),
          ),
          child: const Center(
            child: Text(
              '?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
              ),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      key: ValueKey('ice-trail-stone-$index'),
      width: 72,
      height: 100,
      child: NumberCard(
        value: shownValue,
        selected: missing && selected != null && !resolved,
        dimmed: false,
      ),
    );
  }
}
