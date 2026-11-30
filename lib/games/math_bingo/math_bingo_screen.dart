import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/recommendation_engine.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/number_card.dart';
import 'math_bingo_logic.dart';

class MathBingoScreen extends ConsumerStatefulWidget {
  const MathBingoScreen({
    this.initialDifficulty = GameDifficulty.medium,
    this.mode = MathBingoMode.solo,
    super.key,
  });

  final GameDifficulty initialDifficulty;
  final MathBingoMode mode;

  @override
  ConsumerState<MathBingoScreen> createState() => _MathBingoScreenState();
}

class _MathBingoScreenState extends ConsumerState<MathBingoScreen> {
  final _random = Random();
  final _selectedCardIds = <int>[];
  final _playerClaimed = <int>{};
  final _aiClaimed = <int>{};
  late MathBingoDifficulty _difficulty;
  late MathBingoPuzzle _puzzle;
  MathBingoOperation _operation = MathBingoOperation.addition;
  bool _aiTurn = false;
  bool _finished = false;
  bool _tutorialVisible = false;
  String? _feedback;
  int _coinsEarned = 0;

  String get _difficultyKey {
    final profile = ref.read(progressProvider).currentProfile;
    return 'math-bingo.difficulty.profile.${profile ?? 'guest'}';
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

  MathBingoDifficulty _loadDifficulty() {
    final saved = ProgressController.preferences.getString(_difficultyKey);
    for (final difficulty in MathBingoDifficulty.values) {
      if (difficulty.name == saved) return difficulty;
    }
    return MathBingoDifficulty.values[widget.initialDifficulty.index];
  }

  void _dealPuzzle() {
    _puzzle = createMathBingoPuzzle(
      seed: _random.nextInt(0x7fffffff),
      difficulty: _difficulty,
      mode: widget.mode,
    );
    _operation = _puzzle.operations.first;
    _selectedCardIds.clear();
    _playerClaimed.clear();
    _aiClaimed.clear();
    _aiTurn = false;
    _finished = false;
    _feedback = null;
    _coinsEarned = 0;
  }

  Future<void> _showTutorialIfNeeded() async {
    if (ProgressController.preferences.getBool('tutorial.math-bingo') == true) {
      return;
    }
    await ProgressController.preferences.setBool('tutorial.math-bingo', true);
    if (mounted) await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (!mounted || _tutorialVisible) return;
    _tutorialVisible = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to play Math Bingo'),
        content: const Text(
          'Choose 2 or 3 digit cards and make a number on your board. Easy '
          'adds, Medium multiplies, and Hard lets you choose either. Claim '
          'marks that board square; get three in a row to win. In Player vs '
          'AI, Prof Penguin has a separate board and uses the same cards. '
          'There is no timer. Online Player vs Player needs a shared session '
          'server and is not available yet.',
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

  Future<void> _changeDifficulty(MathBingoDifficulty difficulty) async {
    if (_difficulty == difficulty || _finished) return;
    setState(() {
      _difficulty = difficulty;
      _dealPuzzle();
    });
    await ProgressController.preferences.setString(
      _difficultyKey,
      difficulty.name,
    );
  }

  void _selectCard(MathBingoCard card) {
    if (_finished || _aiTurn) return;
    setState(() {
      if (_selectedCardIds.contains(card.id)) {
        _selectedCardIds.remove(card.id);
      } else if (_selectedCardIds.length < 3) {
        _selectedCardIds.add(card.id);
      }
      _feedback = null;
    });
  }

  List<int> get _selectedValues {
    final byId = {for (final card in _puzzle.cards) card.id: card};
    return _selectedCardIds.map((id) => byId[id]!.value).toList();
  }

  int? get _expressionResult => _selectedCardIds.length < 2
      ? null
      : calculateMathBingoExpression(
          cardValues: _selectedValues,
          operation: _operation,
        );

  int? _firstUnclaimedSquare(MathBingoBoard board, int result, Set<int> claimed) {
    for (var index = 0; index < board.values.length; index++) {
      if (board.values[index] == result && !claimed.contains(index)) return index;
    }
    return null;
  }

  Future<void> _claim() async {
    if (_finished || _aiTurn) return;
    if (_selectedCardIds.length < 2 || _selectedCardIds.length > 3) {
      setState(() => _feedback = 'Choose 2 or 3 cards before claiming.');
      return;
    }
    final result = evaluateMathBingoClaim(
      puzzle: _puzzle,
      selectedCardIds: _selectedCardIds,
      operation: _operation,
      board: _puzzle.playerBoard,
      claimedSquareIds: _playerClaimed,
    );
    if (result == null) {
      setState(
        () => _feedback =
            'That expression is not an unclaimed number on your board.',
      );
      return;
    }
    final square = _firstUnclaimedSquare(
      _puzzle.playerBoard,
      result,
      _playerClaimed,
    );
    if (square == null) {
      setState(() => _feedback = 'That board number has already been claimed.');
      return;
    }

    final won = _claimSquare(square, result, ai: false);
    await ref.read(progressProvider.notifier).awardCoins(1);
    if (won) {
      await _finishMatch(widget.mode == MathBingoMode.solo ? 'Bingo!' : 'You win!');
    } else if (widget.mode == MathBingoMode.versusAI) {
      setState(() {
        _aiTurn = true;
        _feedback = 'Prof Penguin is thinking...';
      });
      await Future<void>.delayed(const Duration(milliseconds: 850));
      await _playAiTurn();
    }
  }

  bool _claimSquare(int square, int result, {required bool ai}) {
    setState(() {
      (ai ? _aiClaimed : _playerClaimed).add(square);
      if (!ai) _coinsEarned++;
      _selectedCardIds.clear();
      _feedback = ai
          ? 'Prof Penguin claimed $result.'
          : 'Claimed $result! +1 coin.';
    });
    return hasMathBingo((ai ? _aiClaimed : _playerClaimed).toList());
  }

  Future<void> _playAiTurn() async {
    if (!mounted || _finished) return;
    final board = _puzzle.aiBoard!;
    final move = findMathBingoAiMove(
      puzzle: _puzzle,
      board: board,
      claimedSquareIds: _aiClaimed,
    );
    if (move == null) {
      setState(() {
        _aiTurn = false;
        _feedback = 'Prof Penguin passes. Your turn!';
      });
      return;
    }
    final byId = {for (final card in _puzzle.cards) card.id: card};
    final result = calculateMathBingoExpression(
      cardValues: move.cardIds.map((id) => byId[id]!.value).toList(),
      operation: move.operation,
    );
    final square = _firstUnclaimedSquare(board, result!, _aiClaimed);
    if (square == null) {
      setState(() {
        _aiTurn = false;
        _feedback = 'Prof Penguin passes. Your turn!';
      });
      return;
    }
    setState(() => _operation = move.operation);
    final won = _claimSquare(square, result, ai: true);
    if (won) {
      await _finishMatch('Prof Penguin wins!');
    } else {
      setState(() {
        _aiTurn = false;
        _feedback = 'Prof Penguin claimed $result. Your turn!';
      });
    }
  }

  Future<void> _finishMatch(String winner) async {
    if (_finished) return;
    _finished = true;
    final stars = winner == 'You win!' || winner == 'Bingo!' ? 3 : 0;
    await ref.read(progressProvider.notifier).recordGameReward(
      gameId: 'math-bingo',
      xp: 0,
      coins: 0,
      stars: stars,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(winner),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${'★' * stars}${'☆' * (3 - stars)}',
              style: const TextStyle(fontSize: 32, color: AppColors.gold),
            ),
            Text('Your squares: ${_playerClaimed.length}'),
            if (widget.mode == MathBingoMode.versusAI)
              Text('Prof Penguin: ${_aiClaimed.length}'),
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
    setState(_dealPuzzle);
  }

  Widget _buildBoard({
    required String title,
    required MathBingoBoard board,
    required Set<int> playerClaimed,
    required Set<int> aiClaimed,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: board.values.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, index) {
              final playerHas = playerClaimed.contains(index);
              final aiHas = aiClaimed.contains(index);
              return Container(
                key: ValueKey('$title-square-$index'),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: playerHas
                      ? const Color(0xFFDDF7E6)
                      : aiHas
                      ? const Color(0xFFE0F2FF)
                      : const Color(0xFFF4FBF6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: playerHas
                        ? AppColors.actionGreen
                        : aiHas
                        ? AppColors.skyBlue
                        : const Color(0xFFD9E6DE),
                    width: 2,
                  ),
                ),
                child: Text(
                  '${board.values[index]}',
                  style: TextStyle(
                    fontSize: board.values[index] > 99 ? 16 : 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navy,
                    decoration: playerHas || aiHas
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back to journey',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text(
        'Math Bingo',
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
          child: SegmentedButton<MathBingoDifficulty>(
            segments: const [
              ButtonSegment(
                value: MathBingoDifficulty.easy,
                label: Text('Easy'),
              ),
              ButtonSegment(
                value: MathBingoDifficulty.medium,
                label: Text('Medium'),
              ),
              ButtonSegment(
                value: MathBingoDifficulty.hard,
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
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 22),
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
                if (widget.mode == MathBingoMode.versusAI)
                  Text(
                    'YOU ${_playerClaimed.length} · PROF ${_aiClaimed.length}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (widget.mode == MathBingoMode.versusAI)
              _buildBoard(
                title: 'Your board',
                board: _puzzle.playerBoard,
                playerClaimed: _playerClaimed,
                aiClaimed: const {},
              )
            else
              _buildBoard(
                title: 'Your Bingo board',
                board: _puzzle.playerBoard,
                playerClaimed: _playerClaimed,
                aiClaimed: const {},
              ),
            if (widget.mode == MathBingoMode.versusAI)
              _buildBoard(
                title: 'Prof Penguin',
                board: _puzzle.aiBoard!,
                playerClaimed: const {},
                aiClaimed: _aiClaimed,
              ),
            Card(
              color: const Color(0xFFF2F7FF),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text(
                      widget.mode == MathBingoMode.versusAI && _aiTurn
                          ? 'Prof Penguin is choosing a number...'
                          : 'Select 2 or 3 cards to make an unclaimed board number',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    if (_difficulty == MathBingoDifficulty.hard)
                      SegmentedButton<MathBingoOperation>(
                        segments: const [
                          ButtonSegment(
                            value: MathBingoOperation.addition,
                            label: Text('+'),
                          ),
                          ButtonSegment(
                            value: MathBingoOperation.multiplication,
                            label: Text('×'),
                          ),
                        ],
                        selected: {_operation},
                        onSelectionChanged: _finished || _aiTurn
                            ? null
                            : (selection) => setState(() {
                                _operation = selection.first;
                                _feedback = null;
                              }),
                        showSelectedIcon: false,
                      )
                    else
                      Text(
                        _difficulty == MathBingoDifficulty.easy
                            ? 'Addition only'
                            : 'Multiplication only',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      _expressionResult == null
                          ? 'Choose at least 2 cards'
                          : 'Your result: $_expressionResult',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'NUMBER CARDS · Tap 2 or 3',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
            const SizedBox(height: 7),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 7,
              runSpacing: 8,
              children: [
                for (final card in _puzzle.cards)
                  SizedBox(
                    key: ValueKey('math-bingo-card-${card.id}'),
                    width: 58,
                    height: 72,
                    child: NumberCard(
                      value: card.value,
                      selected: _selectedCardIds.contains(card.id),
                      dimmed: _finished || _aiTurn,
                      onTap: _finished || _aiTurn
                          ? null
                          : () => _selectCard(card),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _finished || _aiTurn ? null : _claim,
              child: const Text('Claim'),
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
                    color: _feedback!.startsWith('Claimed') ||
                            _feedback!.startsWith('Prof Penguin claimed')
                        ? AppColors.primaryDark
                        : AppColors.error,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'NO TIMER · THREE IN A ROW TO WIN',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
