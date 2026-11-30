import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/recommendation_engine.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/number_card.dart';
import 'fair_share_logic.dart';

class FairShareScreen extends ConsumerStatefulWidget {
  const FairShareScreen({
    this.initialDifficulty = GameDifficulty.medium,
    super.key,
  });

  final GameDifficulty initialDifficulty;

  @override
  ConsumerState<FairShareScreen> createState() => _FairShareScreenState();
}

class _FairShareScreenState extends ConsumerState<FairShareScreen> {
  static const _roundsPerGame = 5;

  final _random = Random();
  final _cardGroups = <int, int>{};
  late FairShareDifficulty _difficulty;
  late FairSharePuzzle _puzzle;
  int? _selectedCardId;
  int _round = 1;
  int _correctRounds = 0;
  int _coinsEarned = 0;
  bool _resolved = false;
  bool _gameFinished = false;
  bool _tutorialVisible = false;
  String? _feedback;

  String get _difficultyKey {
    final profile = ref.read(progressProvider).currentProfile;
    return 'fair-share.difficulty.profile.${profile ?? 'guest'}';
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

  FairShareDifficulty _loadDifficulty() {
    final saved = ProgressController.preferences.getString(_difficultyKey);
    for (final difficulty in FairShareDifficulty.values) {
      if (difficulty.name == saved) return difficulty;
    }
    return FairShareDifficulty.values[widget.initialDifficulty.index];
  }

  void _dealPuzzle() {
    _puzzle = createFairSharePuzzle(
      seed: _random.nextInt(0x7fffffff),
      difficulty: _difficulty,
    );
    _cardGroups.clear();
    _selectedCardId = null;
    _resolved = false;
    _feedback = null;
  }

  Future<void> _showTutorialIfNeeded() async {
    if (ProgressController.preferences.getBool('tutorial.fair-share') == true) {
      return;
    }
    await ProgressController.preferences.setBool('tutorial.fair-share', true);
    if (mounted) await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (!mounted || _tutorialVisible) return;
    _tutorialVisible = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to play Fair Share'),
        content: const Text(
          'Share every digit card into the shown number of groups. Use each '
          'card exactly once and make every group total equal. Drag a card to '
          'a group, or tap a card and use that group’s button. Tap a placed '
          'card to return it to the tray. There is no timer.',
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

  Future<void> _changeDifficulty(FairShareDifficulty difficulty) async {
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

  void _selectCard(FairShareCard card) {
    if (_resolved || _cardGroups.containsKey(card.id)) return;
    setState(() {
      _selectedCardId = _selectedCardId == card.id ? null : card.id;
      _feedback = null;
    });
  }

  void _assignCard(FairShareCard card, int group) {
    if (_resolved) return;
    setState(() {
      _cardGroups[card.id] = group;
      _selectedCardId = null;
      _feedback = null;
    });
  }

  void _assignSelectedCard(int group) {
    final id = _selectedCardId;
    if (id == null) return;
    final card = _puzzle.cards.firstWhere((card) => card.id == id);
    _assignCard(card, group);
  }

  void _removeCard(FairShareCard card) {
    if (_resolved) return;
    setState(() {
      _cardGroups.remove(card.id);
      _selectedCardId = null;
      _feedback = null;
    });
  }

  void _clearArrangement() {
    if (_resolved) return;
    setState(() {
      _cardGroups.clear();
      _selectedCardId = null;
      _feedback = null;
    });
  }

  Future<void> _submit() async {
    if (_resolved) return;
    final status = validateFairShareArrangement(
      puzzle: _puzzle,
      cardGroups: _cardGroups,
    );
    if (status != FairShareAnswerStatus.correct) {
      setState(() {
        _feedback = status == FairShareAnswerStatus.incomplete
            ? 'Use every card and fill each group before submitting.'
            : 'Not quite fair yet. Compare the group totals and try again.';
      });
      return;
    }

    setState(() {
      _resolved = true;
      _correctRounds++;
      _coinsEarned += 12;
      _feedback =
          'Fair Share! Every group has ${_puzzle.targetPerGroup}. '
          '+8 XP and +12 coins.';
    });
    await ref
        .read(progressProvider.notifier)
        .awardRoundReward(xp: 8, coins: 12);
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
    await ref
        .read(progressProvider.notifier)
        .recordGameReward(gameId: 'fair-share', xp: 0, coins: 0, stars: stars);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Fair Share complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${'★' * stars}${'☆' * (3 - stars)}',
              style: const TextStyle(fontSize: 32, color: AppColors.gold),
            ),
            Text('Fair challenges: $_correctRounds of $_roundsPerGame'),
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

  int _groupTotal(int group) => _puzzle.cards
      .where((card) => _cardGroups[card.id] == group)
      .fold(0, (total, card) => total + card.value);

  Widget _cardWidget(
    FairShareCard card, {
    required bool selected,
    required bool placed,
  }) {
    const width = 52.0;
    const height = 68.0;
    return Draggable<FairShareCard>(
      data: card,
      maxSimultaneousDrags: _resolved ? 0 : 1,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: width,
          height: height,
          child: NumberCard(value: card.value, selected: true),
        ),
      ),
      childWhenDragging: SizedBox(
        width: width,
        height: height,
        child: NumberCard(value: card.value, dimmed: true),
      ),
      child: SizedBox(
        key: ValueKey('fair-share-card-${card.id}'),
        width: width,
        height: height,
        child: NumberCard(
          value: card.value,
          selected: selected,
          dimmed: _resolved,
          onTap: _resolved
              ? null
              : placed
              ? () => _removeCard(card)
              : () => _selectCard(card),
        ),
      ),
    );
  }

  Widget _buildGroup(int group) {
    final cards = _puzzle.cards
        .where((card) => _cardGroups[card.id] == group)
        .toList();
    return DragTarget<FairShareCard>(
      onWillAcceptWithDetails: (_) => !_resolved,
      onAcceptWithDetails: (details) => _assignCard(details.data, group),
      builder: (context, candidates, rejected) => Card(
        color: candidates.isNotEmpty
            ? const Color(0xFFDDF7E6)
            : const Color(0xFFF4FBF6),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Group ${group + 1} · Total ${_groupTotal(group)}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  if (_selectedCardId != null)
                    TextButton(
                      key: ValueKey('fair-share-place-group-$group'),
                      onPressed: _resolved
                          ? null
                          : () => _assignSelectedCard(group),
                      child: const Text('Place here'),
                    ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final card in cards)
                    _cardWidget(card, selected: false, placed: true),
                  if (cards.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Drop cards here'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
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
        'Fair Share',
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
                child: SegmentedButton<FairShareDifficulty>(
                  segments: const [
                    ButtonSegment(
                      value: FairShareDifficulty.easy,
                      label: Text('Easy'),
                    ),
                    ButtonSegment(
                      value: FairShareDifficulty.medium,
                      label: Text('Medium'),
                    ),
                    ButtonSegment(
                      value: FairShareDifficulty.hard,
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
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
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
                    child: Column(
                      children: [
                        Text(
                          'Share ${_puzzle.total} total fairly into '
                          '${_puzzle.groupCount} groups',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_puzzle.cards.length} cards · Use every card once',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                for (var group = 0; group < _puzzle.groupCount; group++)
                  _buildGroup(group),
                const SizedBox(height: 8),
                const Text(
                  'CARD TRAY · Tap a card, then choose a group, or drag it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 6),
                DragTarget<FairShareCard>(
                  onWillAcceptWithDetails: (details) =>
                      !_resolved && _cardGroups.containsKey(details.data.id),
                  onAcceptWithDetails: (details) => _removeCard(details.data),
                  builder: (context, candidates, rejected) => Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: candidates.isNotEmpty
                          ? const Color(0xFFFFF3D0)
                          : const Color(0xFFF4FBF6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 7,
                      children: [
                        for (final card in _puzzle.cards)
                          if (!_cardGroups.containsKey(card.id))
                            _cardWidget(
                              card,
                              selected: _selectedCardId == card.id,
                              placed: false,
                            ),
                        if (_cardGroups.length == _puzzle.cards.length)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('All cards are placed'),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resolved ? null : _clearArrangement,
                        child: const Text('Clear all'),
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
