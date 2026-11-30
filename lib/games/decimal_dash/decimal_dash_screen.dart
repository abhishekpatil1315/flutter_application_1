import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/recommendation_engine.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/number_card.dart';
import 'decimal_dash_logic.dart';

class DecimalDashScreen extends ConsumerStatefulWidget {
  const DecimalDashScreen({
    this.initialDifficulty = GameDifficulty.medium,
    super.key,
  });

  final GameDifficulty initialDifficulty;

  @override
  ConsumerState<DecimalDashScreen> createState() => _DecimalDashScreenState();
}

class _DecimalDashScreenState extends ConsumerState<DecimalDashScreen> {
  static const _roundsPerGame = 5;

  final _random = Random();
  late DecimalDashDifficulty _difficulty;
  late DecimalDashPuzzle _puzzle;
  late List<int?> _slots;
  int? _selectedCardId;
  int _activeSlot = 0;
  int _round = 1;
  int _correctRounds = 0;
  int _coinsEarned = 0;
  String? _feedback;
  bool _resolved = false;
  bool _gameFinished = false;
  bool _tutorialVisible = false;

  String get _difficultyKey {
    final profile = ref.read(progressProvider).currentProfile;
    return 'decimal-dash.difficulty.profile.${profile ?? 'guest'}';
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

  DecimalDashDifficulty _loadDifficulty() {
    final saved = ProgressController.preferences.getString(_difficultyKey);
    for (final difficulty in DecimalDashDifficulty.values) {
      if (difficulty.name == saved) return difficulty;
    }
    return DecimalDashDifficulty.values[widget.initialDifficulty.index];
  }

  void _dealPuzzle() {
    _puzzle = createDecimalDashPuzzle(
      seed: _random.nextInt(0x7fffffff),
      difficulty: _difficulty,
    );
    _slots = List<int?>.filled(_puzzle.slotCount, null);
    _selectedCardId = null;
    _activeSlot = 0;
    _feedback = null;
    _resolved = false;
  }

  Future<void> _showTutorialIfNeeded() async {
    if (ProgressController.preferences.getBool('tutorial.decimal-dash') ==
        true) {
      return;
    }
    await ProgressController.preferences.setBool('tutorial.decimal-dash', true);
    if (mounted) await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (!mounted || _tutorialVisible) return;
    _tutorialVisible = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to play Decimal Dash'),
        content: const Text(
          'Use the digit cards to build a decimal in the answer slots. Easy '
          'builds the largest, smallest, or closest decimal; Medium rounds a '
          'number to a whole or tenth; Hard converts a simple fraction. Use '
          'each selected card once. There is no timer.',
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

  Future<void> _changeDifficulty(DecimalDashDifficulty difficulty) async {
    if (_difficulty == difficulty || _gameFinished) return;
    setState(() {
      _difficulty = difficulty;
      _round = 1;
      _correctRounds = 0;
      _coinsEarned = 0;
      _dealPuzzle();
    });
    await ProgressController.preferences.setString(
      _difficultyKey,
      difficulty.name,
    );
  }

  void _selectCard(DecimalDashCard card) {
    if (_resolved || _slots.contains(card.id)) return;
    setState(() {
      _selectedCardId = _selectedCardId == card.id ? null : card.id;
      _feedback = null;
    });
  }

  void _selectSlot(int index) {
    if (_resolved) return;
    setState(() {
      if (_slots[index] != null) {
        _slots[index] = null;
        _selectedCardId = null;
      }
      _activeSlot = index;
      _feedback = null;
    });
  }

  void _placeSelectedCard() {
    final cardId = _selectedCardId;
    if (_resolved || cardId == null) return;
    var slot = _activeSlot;
    if (_slots[slot] != null) {
      slot = _slots.indexWhere((value) => value == null);
    }
    if (slot < 0) return;
    setState(() {
      _slots[slot] = cardId;
      _selectedCardId = null;
      final nextEmpty = _slots.indexWhere((value) => value == null);
      _activeSlot = nextEmpty < 0 ? slot : nextEmpty;
      _feedback = null;
    });
  }

  void _clearAnswer() {
    if (_resolved) return;
    setState(() {
      _slots.fillRange(0, _slots.length, null);
      _selectedCardId = null;
      _activeSlot = 0;
      _feedback = null;
    });
  }

  List<int> get _selectedCardIds => _slots.whereType<int>().toList();

  List<int> _digitsFromSlots() {
    final cardsById = {for (final card in _puzzle.cards) card.id: card};
    return _slots
        .whereType<int>()
        .map((id) => cardsById[id]!.value)
        .toList();
  }

  String get _builtDecimal {
    final digits = _digitsFromSlots();
    if (digits.isEmpty) return '—';
    final visible = _slots.map((id) {
      if (id == null) return '?';
      return _puzzle.cards.firstWhere((card) => card.id == id).value.toString();
    }).toList();
    return _puzzle.decimalPlaces == 0
        ? visible.join()
        : '${visible.first}.${visible.skip(1).join()}';
  }

  String get _prompt => switch (_puzzle.objective) {
    DecimalDashObjective.largest => 'Build the LARGEST decimal',
    DecimalDashObjective.smallest => 'Build the SMALLEST decimal',
    DecimalDashObjective.closest =>
      'Build the decimal CLOSEST to '
          '${formatDecimalMilli(_puzzle.targetMilli!, minimumPlaces: 3)}',
    DecimalDashObjective.rounding =>
      'Round ${formatDecimalMilli(_puzzle.questionMilli!)} to the nearest '
          '${_puzzle.roundingPlace == DecimalRoundingPlace.whole ? 'whole number' : 'tenth'}',
    DecimalDashObjective.fractionToDecimal =>
      'Convert ${_puzzle.fractionNumerator}/${_puzzle.fractionDenominator} to a decimal',
  };

  Future<void> _submit() async {
    if (_resolved) return;
    if (_slots.any((value) => value == null)) {
      setState(() => _feedback = 'Fill every decimal place before submitting.');
      return;
    }
    if (!isValidDecimalDashAnswer(
      puzzle: _puzzle,
      selectedCardIds: _selectedCardIds,
    )) {
      setState(() => _feedback = 'Not quite. Check the place values and try again.');
      return;
    }
    setState(() {
      _resolved = true;
      _correctRounds++;
      _coinsEarned += 12;
      _feedback = 'Correct! +8 XP and +12 coins.';
    });
    await ref.read(progressProvider.notifier).awardRoundReward(
      xp: 8,
      coins: 12,
    );
  }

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
    final stars = _correctRounds == _roundsPerGame
        ? 3
        : _correctRounds >= 3
        ? 2
        : _correctRounds > 0
        ? 1
        : 0;
    await ref.read(progressProvider.notifier).recordGameReward(
      gameId: 'decimal-dash',
      xp: 0,
      coins: 0,
      stars: stars,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Decimal Dash complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${'★' * stars}${'☆' * (3 - stars)}',
              style: const TextStyle(fontSize: 32, color: AppColors.gold),
            ),
            Text('Correct decimals: $_correctRounds of $_roundsPerGame'),
            Text('Rewards: +${_correctRounds * 8} XP · +$_coinsEarned coins'),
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
      _correctRounds = 0;
      _coinsEarned = 0;
      _gameFinished = false;
      _dealPuzzle();
    });
  }

  Widget _buildAnswerSlots() {
    final slots = <Widget>[];
    for (var index = 0; index < _puzzle.slotCount; index++) {
      if (index == 1 && _puzzle.decimalPlaces > 0) {
        slots.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '.',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
            ),
          ),
        );
      }
      slots.add(
        Semantics(
          button: !_resolved,
          label: 'Decimal place ${index + 1}, ${_slots[index] == null ? 'empty' : 'filled'}',
          child: InkWell(
            key: ValueKey('decimal-dash-slot-$index'),
            onTap: _resolved ? null : () => _selectSlot(index),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 58,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _slots[index] == null
                    ? Colors.white
                    : const Color(0xFFDDF7E6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: index == _activeSlot
                      ? AppColors.info
                      : const Color(0xFF9AA7A0),
                  width: index == _activeSlot ? 3 : 1.5,
                ),
              ),
              child: Text(
                _slots[index] == null
                    ? '?'
                    : _puzzle.cards
                          .firstWhere((card) => card.id == _slots[index])
                          .value
                          .toString(),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: slots,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back to journey',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text(
        'Decimal Dash',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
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
                child: SegmentedButton<DecimalDashDifficulty>(
                  segments: const [
                    ButtonSegment(
                      value: DecimalDashDifficulty.easy,
                      label: Text('Easy'),
                    ),
                    ButtonSegment(
                      value: DecimalDashDifficulty.medium,
                      label: Text('Medium'),
                    ),
                    ButtonSegment(
                      value: DecimalDashDifficulty.hard,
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
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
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
                      '$_correctRounds solved',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  color: const Color(0xFFF2F7FF),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      _prompt,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'BUILD YOUR DECIMAL',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 6),
                _buildAnswerSlots(),
                const SizedBox(height: 8),
                Text(
                  'Current answer: $_builtDecimal',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.darkGrey,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'DIGIT CARDS · Use each selected card once',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 7,
                  runSpacing: 8,
                  children: [
                    for (final card in _puzzle.cards)
                      SizedBox(
                        key: ValueKey('decimal-dash-card-${card.id}'),
                        width: 58,
                        height: 72,
                        child: NumberCard(
                          value: card.value,
                          selected: _selectedCardId == card.id,
                          dimmed: _slots.contains(card.id),
                          onTap: !_resolved && !_slots.contains(card.id)
                              ? () => _selectCard(card)
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton.tonal(
                  onPressed: _resolved || _selectedCardId == null
                      ? null
                      : _placeSelectedCard,
                  child: Text(
                    _selectedCardId == null
                        ? 'Select a digit card'
                        : 'Place card in slot ${_activeSlot + 1}',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resolved ? null : _clearAnswer,
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _resolved ? _nextRound : _submit,
                        child: Text(_resolved ? 'Next Challenge' : 'Submit'),
                      ),
                    ),
                  ],
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 8),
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
                const SizedBox(height: 8),
                const Text(
                  'SOLO · NO TIMER',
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
