import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/recommendation_engine.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/number_card.dart';
import 'slot_wars_logic.dart';

class SlotWarsScreen extends ConsumerStatefulWidget {
  const SlotWarsScreen({
    this.initialDifficulty = GameDifficulty.medium,
    super.key,
  });

  final GameDifficulty initialDifficulty;

  @override
  ConsumerState<SlotWarsScreen> createState() => _SlotWarsScreenState();
}

class _SlotWarsScreenState extends ConsumerState<SlotWarsScreen> {
  static const _roundsPerGame = 5;
  final _random = Random();
  final _history = <List<int?>>[];
  late SlotWarsDifficulty _difficulty;
  late SlotWarsPuzzle _puzzle;
  late List<int?> _placements;
  int? _selectedCard;
  int _round = 1;
  int _roundsWon = 0;
  String? _feedback;
  bool _resolved = false;
  bool _gameFinished = false;
  bool _tutorialVisible = false;

  @override
  void initState() {
    super.initState();
    _difficulty = _loadDifficulty();
    _dealPuzzle();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showTutorialIfNeeded();
    });
  }

  SlotWarsDifficulty _loadDifficulty() {
    final profile = ref.read(progressProvider).currentProfile;
    final saved = ProgressController.preferences.getString(
      'slot-wars.difficulty.profile.${profile ?? 'guest'}',
    );
    for (final difficulty in SlotWarsDifficulty.values) {
      if (difficulty.name == saved) return difficulty;
    }
    return SlotWarsDifficulty.values[widget.initialDifficulty.index];
  }

  void _dealPuzzle() {
    _puzzle = createSlotWarsPuzzle(
      seed: _random.nextInt(0x7fffffff),
      difficulty: _difficulty,
    );
    _placements = List<int?>.filled(_puzzle.slotCount, null);
    _history.clear();
    _selectedCard = null;
    _feedback = null;
    _resolved = false;
  }

  Future<void> _showTutorialIfNeeded() async {
    if (ProgressController.preferences.getBool('tutorial.slot-wars') == true) {
      return;
    }
    await ProgressController.preferences.setBool('tutorial.slot-wars', true);
    if (mounted) await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (!mounted || _tutorialVisible) return;
    _tutorialVisible = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to play Slot Wars'),
        content: const Text(
          'Place each digit card into an equation slot, then SLAM to submit. '
          'Maximize or minimize the result, or hit the target shown. Use '
          'standard order of operations and brackets. You can rearrange and '
          'try again as often as you need. There is no timer.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
    _tutorialVisible = false;
  }

  Future<void> _changeDifficulty(SlotWarsDifficulty difficulty) async {
    if (difficulty == _difficulty || _gameFinished) return;
    setState(() {
      _difficulty = difficulty;
      _round = 1;
      _roundsWon = 0;
      _dealPuzzle();
    });
    final profile = ref.read(progressProvider).currentProfile;
    await ProgressController.preferences.setString(
      'slot-wars.difficulty.profile.${profile ?? 'guest'}',
      difficulty.name,
    );
  }

  void _selectCard(int index) {
    if (_resolved || _placements.contains(_puzzle.cards[index])) return;
    setState(() => _selectedCard = index);
  }

  void _placeCard(int slot) {
    final cardIndex = _selectedCard;
    if (_resolved || cardIndex == null) return;
    setState(() {
      _history.add(List.unmodifiable(_placements));
      final value = _puzzle.cards[cardIndex];
      _placements = [
        for (var index = 0; index < _placements.length; index++)
          index == slot
              ? value
              : _placements[index] == value
              ? null
              : _placements[index],
      ];
      _selectedCard = null;
      _feedback = null;
    });
  }

  void _undo() {
    if (_resolved || _history.isEmpty) return;
    setState(() {
      _placements = _history.removeLast();
      _selectedCard = null;
      _feedback = null;
    });
  }

  void _clear() {
    if (_resolved || _placements.every((value) => value == null)) return;
    setState(() {
      _history.add(List.unmodifiable(_placements));
      _placements = List<int?>.filled(_puzzle.slotCount, null);
      _selectedCard = null;
      _feedback = null;
    });
  }

  Future<void> _submit() async {
    if (_resolved || _placements.any((value) => value == null)) return;
    final arrangement = _placements.cast<int>();
    final result = evaluateSlotWarsExpression(_puzzle.expression, arrangement);
    if (result == null) {
      setState(() => _feedback = 'That equation is undefined. Rearrange and try again.');
      return;
    }
    if (!isSlotWarsAnswerCorrect(puzzle: _puzzle, arrangement: arrangement)) {
      setState(
        () => _feedback =
            'Your result is ${_formatValue(result)}. Try a different arrangement.',
      );
      return;
    }
    setState(() {
      _resolved = true;
      _roundsWon++;
      _feedback = _puzzle.objective == SlotWarsObjective.target
          ? 'SLAM! You reached the target.'
          : 'SLAM! That is the ${_puzzle.objective.name} result.';
    });
    await ref.read(progressProvider.notifier).awardRoundReward(xp: 8, coins: 12);
  }

  String _formatValue(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  String get _goalLabel => switch (_puzzle.objective) {
    SlotWarsObjective.maximize => 'MAXIMIZE',
    SlotWarsObjective.minimize => 'MINIMIZE',
    SlotWarsObjective.target => 'REACH ${_formatValue(_puzzle.target!)}',
  };

  String get _readableExpression => _puzzle.expression
      .replaceAll('*', '×')
      .replaceAll('/', '÷')
      .replaceAll('-', '−');

  Future<void> _nextRound() async {
    if (_round == _roundsPerGame) {
      await _finishGame();
      return;
    }
    setState(() {
      _round++;
      _dealPuzzle();
    });
  }

  Future<void> _finishGame() async {
    if (_gameFinished) return;
    _gameFinished = true;
    const stars = 3;
    await ref.read(progressProvider.notifier).recordGameReward(
      gameId: 'slot-wars',
      xp: 0,
      coins: 0,
      stars: stars,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Slot Wars complete!'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('★★★', style: TextStyle(fontSize: 32, color: AppColors.gold)),
            Text('All five equations solved!'),
            Text('Rewards: +40 XP · +60 coins'),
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
      _roundsWon = 0;
      _gameFinished = false;
      _dealPuzzle();
    });
  }

  @override
  Widget build(BuildContext context) {
    var slotIndex = 0;
    final expressionParts = <Widget>[];
    for (final token in _readableExpression.split(' ')) {
      if (token == '_') {
        final index = slotIndex++;
        expressionParts.add(
          _EquationSlot(
            key: ValueKey('slot-wars-slot-$index'),
            value: _placements[index],
            selected: _placements[index] == null && _selectedCard != null,
            enabled: !_resolved,
            onTap: () => _placeCard(index),
          ),
        );
      } else {
        expressionParts.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              token,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
              ),
            ),
          ),
        );
      }
    }
    return Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back to journey',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('Slot Wars', style: TextStyle(fontWeight: FontWeight.w900)),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  '$_round/$_roundsPerGame',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SegmentedButton<SlotWarsDifficulty>(
                  segments: const [
                    ButtonSegment(value: SlotWarsDifficulty.easy, label: Text('Easy')),
                    ButtonSegment(value: SlotWarsDifficulty.medium, label: Text('Medium')),
                    ButtonSegment(value: SlotWarsDifficulty.hard, label: Text('Hard')),
                  ],
                  selected: {_difficulty},
                  onSelectionChanged: (value) => _changeDifficulty(value.first),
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Round $_round of $_roundsPerGame',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Text(
                      '$_roundsWon solved',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  color: const Color(0xFFEAF7F0),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Text(
                          _goalLabel,
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 5,
                          runSpacing: 8,
                          children: expressionParts,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tap a digit, then choose its equation slot',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var index = 0; index < _puzzle.cards.length; index++)
                      SizedBox(
                        width: 58,
                        height: 74,
                        child: NumberCard(
                          value: _puzzle.cards[index],
                          selected: _selectedCard == index,
                          dimmed: _placements.contains(_puzzle.cards[index]),
                          onTap: !_resolved &&
                                  !_placements.contains(_puzzle.cards[index])
                              ? () => _selectCard(index)
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _history.isEmpty || _resolved ? null : _undo,
                      icon: const Icon(Icons.undo_rounded),
                      label: const Text('Undo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _resolved ? null : _clear,
                      icon: const Icon(Icons.clear_rounded),
                      label: const Text('Clear'),
                    ),
                  ],
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 10),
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
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _resolved
                      ? _nextRound
                      : _placements.every((value) => value != null)
                      ? _submit
                      : null,
                  child: Text(_resolved ? 'Next Round' : 'SLAM'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'SOLO · NO TIMER · ARRANGE AND TRY AGAIN',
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
}

class _EquationSlot extends StatelessWidget {
  const _EquationSlot({
    required this.value,
    required this.selected,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final int? value;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: enabled,
    label: value == null ? 'Empty digit slot' : 'Digit slot, $value',
    child: InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 48,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: value == null ? Colors.white : const Color(0xFFDDF7E6),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.skyBlue : AppColors.primaryGreen,
            width: selected ? 3 : 2,
          ),
        ),
        child: Text(
          value?.toString() ?? '?',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppColors.navy,
          ),
        ),
      ),
    ),
  );
}
