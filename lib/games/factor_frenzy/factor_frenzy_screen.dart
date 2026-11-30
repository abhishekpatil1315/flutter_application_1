import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/recommendation_engine.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/number_card.dart';
import 'factor_frenzy_logic.dart';

class FactorFrenzyScreen extends ConsumerStatefulWidget {
  const FactorFrenzyScreen({
    this.initialDifficulty = GameDifficulty.medium,
    super.key,
  });

  final GameDifficulty initialDifficulty;

  @override
  ConsumerState<FactorFrenzyScreen> createState() => _FactorFrenzyScreenState();
}

class _FactorFrenzyScreenState extends ConsumerState<FactorFrenzyScreen> {
  final _random = Random();
  final _collectedCardIds = <int>{};
  late FactorFrenzyDifficulty _difficulty;
  late FactorFrenzyPuzzle _puzzle;
  Timer? _roundTimer;
  Timer? _feedbackTimer;
  Timer? _incorrectTimer;
  int _secondsRemaining = 0;
  int _elapsedSeconds = 0;
  int _collectedCount = 0;
  int _coinsEarned = 0;
  int _gridRevision = 0;
  int _incorrectRevision = 0;
  int? _incorrectCardId;
  bool _tutorialVisible = false;
  bool _gameFinished = false;
  String? _feedback;

  String get _difficultyKey {
    final profile = ref.read(progressProvider).currentProfile;
    return 'factor-frenzy.difficulty.profile.${profile ?? 'guest'}';
  }

  @override
  void initState() {
    super.initState();
    _difficulty = _loadDifficulty();
    _dealGrid();
    _secondsRemaining = _puzzle.durationSeconds;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _showTutorialIfNeeded();
      if (mounted) _startRoundTimer();
    });
  }

  FactorFrenzyDifficulty _loadDifficulty() {
    final saved = ProgressController.preferences.getString(_difficultyKey);
    for (final difficulty in FactorFrenzyDifficulty.values) {
      if (difficulty.name == saved) return difficulty;
    }
    return FactorFrenzyDifficulty.values[widget.initialDifficulty.index];
  }

  void _dealGrid({int? fixedTarget, int? excludedTarget}) {
    _puzzle = createFactorFrenzyPuzzle(
      seed: _random.nextInt(0x7fffffff),
      difficulty: _difficulty,
      fixedTarget: fixedTarget,
      excludedTarget: excludedTarget,
    );
    _collectedCardIds.clear();
    _incorrectCardId = null;
    _feedback = null;
    _gridRevision++;
  }

  Future<void> _showTutorialIfNeeded() async {
    if (ProgressController.preferences.getBool('tutorial.factor-frenzy') ==
        true) {
      return;
    }
    await ProgressController.preferences.setBool('tutorial.factor-frenzy', true);
    if (mounted) await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (!mounted || _tutorialVisible) return;
    _tutorialVisible = true;
    _roundTimer?.cancel();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to play Factor Frenzy'),
        content: const Text(
          'Find every card that divides the target evenly. Correct factors '
          'are collected for +1 coin; an incorrect card stays on the board. '
          'The grid refreshes every 10 seconds. Easy and Medium keep the same '
          'target; Hard changes it on every refresh. Only the round timer is '
          'shown. Zero and multi-digit cards are never dealt.',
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
    if (mounted && !_gameFinished) _startRoundTimer();
  }

  void _startRoundTimer() {
    _roundTimer?.cancel();
    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _gameFinished) {
        timer.cancel();
        return;
      }

      var refreshGrid = false;
      var finishRound = false;
      setState(() {
        _secondsRemaining--;
        _elapsedSeconds++;
        finishRound = _secondsRemaining <= 0;
        if (finishRound) {
          _secondsRemaining = 0;
        } else {
          refreshGrid =
              _elapsedSeconds % _puzzle.refreshIntervalSeconds == 0;
        }
      });

      if (finishRound) {
        timer.cancel();
        _roundTimer = null;
        _finishGame();
      } else if (refreshGrid) {
        _refreshGrid();
      }
    });
  }

  void _refreshGrid() {
    if (_gameFinished) return;
    final previousTarget = _puzzle.target;
    setState(() {
      _dealGrid(
        fixedTarget: _difficulty == FactorFrenzyDifficulty.hard
            ? null
            : previousTarget,
        excludedTarget: _difficulty == FactorFrenzyDifficulty.hard
            ? previousTarget
            : null,
      );
    });
  }

  Future<void> _changeDifficulty(FactorFrenzyDifficulty difficulty) async {
    if (_difficulty == difficulty || _gameFinished) return;
    _roundTimer?.cancel();
    _feedbackTimer?.cancel();
    _incorrectTimer?.cancel();
    setState(() {
      _difficulty = difficulty;
      _elapsedSeconds = 0;
      _collectedCount = 0;
      _coinsEarned = 0;
      _secondsRemaining = 0;
      _dealGrid();
      _secondsRemaining = _puzzle.durationSeconds;
    });
    await ProgressController.preferences.setString(
      _difficultyKey,
      difficulty.name,
    );
    if (mounted) _startRoundTimer();
  }

  Future<void> _tapCard(FactorFrenzyCard card) async {
    if (_gameFinished || _collectedCardIds.contains(card.id)) return;
    if (isFactorCard(target: _puzzle.target, value: card.value)) {
      _incorrectTimer?.cancel();
      setState(() {
        _collectedCardIds.add(card.id);
        _collectedCount++;
        _coinsEarned++;
        _incorrectCardId = null;
        _feedback = '${card.value} is a factor of ${_puzzle.target}. +1 coin!';
      });
      _clearFeedbackAfterDelay();
      await ref.read(progressProvider.notifier).awardCoins(1);
      return;
    }

    _incorrectTimer?.cancel();
    setState(() {
      _incorrectCardId = card.id;
      _incorrectRevision++;
      _feedback = '${card.value} is not a factor of ${_puzzle.target}.';
    });
    _clearFeedbackAfterDelay();
    _incorrectTimer = Timer(const Duration(milliseconds: 520), () {
      if (!mounted) return;
      setState(() => _incorrectCardId = null);
    });
  }

  void _clearFeedbackAfterDelay() {
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted || _gameFinished) return;
      setState(() => _feedback = null);
    });
  }

  String get _timeLabel {
    final minutes = _secondsRemaining ~/ 60;
    final seconds = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  int get _stars => _collectedCount >= 15
      ? 3
      : _collectedCount >= 8
      ? 2
      : _collectedCount > 0
      ? 1
      : 0;

  Future<void> _finishGame() async {
    if (_gameFinished) return;
    _gameFinished = true;
    _roundTimer?.cancel();
    _feedbackTimer?.cancel();
    _incorrectTimer?.cancel();
    await ref.read(progressProvider.notifier).recordGameReward(
      gameId: 'factor-frenzy',
      xp: 0,
      coins: 0,
      stars: _stars,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Factor Frenzy complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${'★' * _stars}${'☆' * (3 - _stars)}',
              style: const TextStyle(fontSize: 32, color: AppColors.gold),
            ),
            Text('Factors collected: $_collectedCount'),
            Text('Coins earned: +$_coinsEarned'),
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
    _gameFinished = false;
    setState(() {
      _elapsedSeconds = 0;
      _collectedCount = 0;
      _coinsEarned = 0;
      _secondsRemaining = 0;
      _dealGrid();
      _secondsRemaining = _puzzle.durationSeconds;
    });
    _startRoundTimer();
  }

  Widget _buildCard(FactorFrenzyCard card) {
    final isIncorrect = _incorrectCardId == card.id;
    final cardWidget = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: isIncorrect ? const Color(0xFFFFE7E5) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: isIncorrect
            ? Border.all(color: AppColors.error, width: 3)
            : null,
      ),
      padding: const EdgeInsets.all(2),
      child: NumberCard(
        value: card.value,
        onTap: _gameFinished ? null : () => _tapCard(card),
      ),
    );
    return TweenAnimationBuilder<double>(
      key: ValueKey('factor-frenzy-$_incorrectRevision-${card.id}'),
      tween: Tween<double>(begin: 0, end: isIncorrect ? 1 : 0),
      duration: const Duration(milliseconds: 360),
      builder: (context, value, child) => Transform.translate(
        offset: Offset(sin(value * 6 * pi) * 5 * (1 - value), 0),
        child: child,
      ),
      child: cardWidget,
    );
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    _feedbackTimer?.cancel();
    _incorrectTimer?.cancel();
    super.dispose();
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
        'Factor Frenzy',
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
          child: SegmentedButton<FactorFrenzyDifficulty>(
            segments: const [
              ButtonSegment(
                value: FactorFrenzyDifficulty.easy,
                label: Text('Easy'),
              ),
              ButtonSegment(
                value: FactorFrenzyDifficulty.medium,
                label: Text('Medium'),
              ),
              ButtonSegment(
                value: FactorFrenzyDifficulty.hard,
                label: Text('Hard'),
              ),
            ],
            selected: {_difficulty},
            onSelectionChanged: (selection) =>
                _changeDifficulty(selection.first),
            showSelectedIcon: false,
          ),
        ),
      ),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Semantics(
                    label: 'Time remaining $_timeLabel',
                    liveRegion: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _timeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Card(
              color: const Color(0xFFF2F7FF),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TARGET',
                            style: TextStyle(
                              color: AppColors.darkGrey,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '${_puzzle.target}',
                            key: const ValueKey('factor-frenzy-target'),
                            style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 32,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Collected  $_collectedCount',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '+$_coinsEarned coins',
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: GridView.builder(
                key: ValueKey('factor-frenzy-grid-$_gridRevision'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _puzzle.cards.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _puzzle.columns,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.82,
                ),
                itemBuilder: (context, index) {
                  final card = _puzzle.cards[index];
                  if (_collectedCardIds.contains(card.id)) {
                    return const SizedBox.shrink();
                  }
                  return KeyedSubtree(
                    key: ValueKey('factor-frenzy-cell-${card.id}'),
                    child: _buildCard(card),
                  );
                },
              ),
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
                    color: _feedback!.contains('not a factor')
                        ? AppColors.error
                        : AppColors.primaryDark,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'SOLO · FACTORS OF THE TARGET',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
