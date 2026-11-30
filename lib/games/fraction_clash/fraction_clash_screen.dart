import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/recommendation_engine.dart';
import '../../providers/progress_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/number_card.dart';
import 'fraction_clash_logic.dart';

enum _FractionField { numerator, denominator }

class FractionClashScreen extends ConsumerStatefulWidget {
  const FractionClashScreen({
    this.initialDifficulty = GameDifficulty.medium,
    this.localMultiplayer = false,
    super.key,
  });

  final GameDifficulty initialDifficulty;
  final bool localMultiplayer;

  @override
  ConsumerState<FractionClashScreen> createState() =>
      _FractionClashScreenState();
}

class _FractionClashScreenState extends ConsumerState<FractionClashScreen> {
  static const _roundsPerGame = 5;
  final _random = Random();
  late FractionClashDifficulty _difficulty;
  late FractionClashPuzzle _puzzle;
  int? _numerator;
  int? _denominator;
  int? _selectedCard;
  _FractionField _activeField = _FractionField.numerator;
  int _round = 1;
  int _correctRounds = 0;
  final List<int> _attemptsUsed = [0, 0];
  final List<int> _playerScores = [0, 0];
  int _currentPlayer = 0;
  int _startingPlayer = 0;
  bool _resolved = false;
  bool _answerRevealed = false;
  bool _gameFinished = false;
  bool _tutorialVisible = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _difficulty = _loadDifficulty();
    _dealPuzzle();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showTutorialIfNeeded();
    });
  }

  String get _difficultyKey {
    final profile = ref.read(progressProvider).currentProfile;
    return 'fraction-clash.difficulty.profile.${profile ?? 'guest'}';
  }

  FractionClashDifficulty _loadDifficulty() {
    final saved = ProgressController.preferences.getString(_difficultyKey);
    for (final difficulty in FractionClashDifficulty.values) {
      if (difficulty.name == saved) return difficulty;
    }
    return FractionClashDifficulty.values[widget.initialDifficulty.index];
  }

  void _dealPuzzle() {
    _puzzle = createFractionClashPuzzle(
      seed: _random.nextInt(0x7fffffff),
      difficulty: _difficulty,
    );
    _numerator = null;
    _denominator = null;
    _selectedCard = null;
    _activeField = _FractionField.numerator;
    _attemptsUsed.fillRange(0, _attemptsUsed.length, 0);
    _resolved = false;
    _answerRevealed = false;
    _feedback = null;
  }

  Future<void> _showTutorialIfNeeded() async {
    if (ProgressController.preferences.getBool('tutorial.fraction-clash') ==
        true) {
      return;
    }
    await ProgressController.preferences.setBool('tutorial.fraction-clash', true);
    if (mounted) await _showTutorial();
  }

  Future<void> _showTutorial() async {
    if (!mounted || _tutorialVisible) return;
    _tutorialVisible = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to play Fraction Clash'),
        content: const Text(
          'Use the digit cards to build a numerator and denominator. Easy asks '
          'for the largest or smallest proper fraction; Medium asks you to '
          'find a fraction between two values or multiply fractions; Hard '
          'asks you to simplify or multiply and simplify. Zero cannot be a '
          'denominator. Medium gives 8 incorrect tries and Hard gives 6. '
          'There is no timer. Local multiplayer uses the same puzzle and '
          'takes turns on this device.',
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

  Future<void> _changeDifficulty(FractionClashDifficulty difficulty) async {
    if (_difficulty == difficulty || _gameFinished) return;
    setState(() {
      _difficulty = difficulty;
      _round = 1;
      _correctRounds = 0;
      _playerScores.fillRange(0, _playerScores.length, 0);
      _currentPlayer = 0;
      _startingPlayer = 0;
      _dealPuzzle();
    });
    await ProgressController.preferences.setString(
      _difficultyKey,
      difficulty.name,
    );
  }

  void _selectField(_FractionField field) {
    if (_resolved) return;
    setState(() {
      _activeField = field;
      _selectedCard = null;
    });
  }

  void _selectCard(int digit) {
    if (_resolved) return;
    final usedInOtherField = _activeField == _FractionField.numerator
        ? _denominator == digit
        : _numerator == digit;
    if (usedInOtherField) {
      _showToast('Use each digit card only once.');
      return;
    }
    setState(() => _selectedCard = digit);
  }

  void _placeSelectedCard() {
    final digit = _selectedCard;
    if (_resolved || digit == null) return;
    setState(() {
      if (_activeField == _FractionField.numerator) {
        _numerator = digit;
        _activeField = _FractionField.denominator;
      } else {
        _denominator = digit;
      }
      _selectedCard = null;
      _feedback = null;
    });
  }

  void _clearAnswer() {
    if (_resolved) return;
    setState(() {
      _numerator = null;
      _denominator = null;
      _selectedCard = null;
      _activeField = _FractionField.numerator;
      _feedback = null;
    });
  }

  bool get _answerComplete => _numerator != null && _denominator != null;

  int get _currentAttempts => _attemptsUsed[_currentPlayer];

  Future<void> _submit() async {
    if (_resolved || !_answerComplete) return;
    final correct = isValidFractionClashAnswer(
      puzzle: _puzzle,
      numerator: _numerator!,
      denominator: _denominator!,
    );
    if (correct) {
      setState(() {
        _resolved = true;
        _answerRevealed = true;
        _correctRounds++;
        if (widget.localMultiplayer) _playerScores[_currentPlayer]++;
        _feedback = widget.localMultiplayer
            ? 'Player ${_currentPlayer + 1} is correct! +1 point.'
            : 'Correct! ${_numerator!}/${_denominator!} is a valid answer.';
      });
      await ref.read(progressProvider.notifier).awardRoundReward(
        xp: 8,
        coins: 12,
      );
      return;
    }

    final maximumAttempts = _puzzle.maximumIncorrectAttempts;
    setState(() {
      _attemptsUsed[_currentPlayer]++;
      final exhausted = maximumAttempts != null &&
          (widget.localMultiplayer
              ? _attemptsUsed.every((used) => used >= maximumAttempts)
              : _currentAttempts >= maximumAttempts);
      if (exhausted) {
        _resolved = true;
        _answerRevealed = true;
        _feedback =
            'Tries used. One correct answer is ${_puzzle.expected.label}.';
      } else {
        _feedback = _denominator == 0
            ? 'A fraction denominator cannot be zero.'
            : 'Not quite. Check the fraction and try again.';
        if (widget.localMultiplayer) {
          final nextPlayer = 1 - _currentPlayer;
          if (maximumAttempts == null ||
              _attemptsUsed[nextPlayer] < maximumAttempts) {
            _currentPlayer = nextPlayer;
          }
          _numerator = null;
          _denominator = null;
          _selectedCard = null;
          _activeField = _FractionField.numerator;
          _feedback = '$_feedback Player ${_currentPlayer + 1}, your turn.';
        }
      }
    });
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String get _prompt => switch (_puzzle.challenge) {
    FractionClashChallenge.optimize =>
      'Make the ${_puzzle.findLargest! ? 'largest' : 'smallest'} proper fraction',
    FractionClashChallenge.between =>
      'Build a fraction strictly between ${_puzzle.lowerBound!.label} and ${_puzzle.upperBound!.label}',
    FractionClashChallenge.multiply =>
      'Multiply ${_puzzle.leftFactor!.label} × ${_puzzle.rightFactor!.label}',
    FractionClashChallenge.simplify =>
      'Simplify ${_puzzle.original!.label} to lowest terms',
    FractionClashChallenge.multiplyAndSimplify =>
      'Multiply and simplify ${_puzzle.leftFactor!.label} × ${_puzzle.rightFactor!.label}',
  };

  Future<void> _nextRound() async {
    if (_round == _roundsPerGame) {
      await _finishGame();
      return;
    }
    setState(() {
      _round++;
      if (widget.localMultiplayer) {
        _startingPlayer = 1 - _startingPlayer;
        _currentPlayer = _startingPlayer;
      }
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
      gameId: 'fraction-clash',
      xp: 0,
      coins: 0,
      stars: stars,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Fraction Clash complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${'★' * stars}${'☆' * (3 - stars)}',
              style: const TextStyle(fontSize: 32, color: AppColors.gold),
            ),
            if (widget.localMultiplayer)
              Text('Player 1: ${_playerScores[0]} · Player 2: ${_playerScores[1]}')
            else
              Text('Correct challenges: $_correctRounds of $_roundsPerGame'),
            if (widget.localMultiplayer)
              Text(
                _playerScores[0] == _playerScores[1]
                    ? 'It’s a tie!'
                    : 'Player ${_playerScores[0] > _playerScores[1] ? 1 : 2} wins!',
              ),
            Text('Rewards: +${_correctRounds * 8} XP · +${_correctRounds * 12} coins'),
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
      _playerScores.fillRange(0, _playerScores.length, 0);
      _currentPlayer = 0;
      _startingPlayer = 0;
      _gameFinished = false;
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
      title: const Text(
        'Fraction Clash',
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
                child: SegmentedButton<FractionClashDifficulty>(
                  segments: const [
                    ButtonSegment(
                      value: FractionClashDifficulty.easy,
                      label: Text('Easy'),
                    ),
                    ButtonSegment(
                      value: FractionClashDifficulty.medium,
                      label: Text('Medium'),
                    ),
                    ButtonSegment(
                      value: FractionClashDifficulty.hard,
                      label: Text('Hard'),
                    ),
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
                      widget.localMultiplayer
                          ? 'P1 ${_playerScores[0]} · P2 ${_playerScores[1]}'
                          : '$_correctRounds solved',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (widget.localMultiplayer)
                  Align(
                    alignment: Alignment.center,
                    child: Chip(
                      label: Text(
                        _resolved
                            ? 'Challenge complete'
                            : 'Player ${_currentPlayer + 1}’s turn',
                      ),
                      avatar: const Icon(Icons.people_alt_rounded),
                    ),
                  ),
                Card(
                  color: const Color(0xFFF2F7FF),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(
                          _prompt,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.navy,
                          ),
                        ),
                        if (_puzzle.maximumIncorrectAttempts case final limit?)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              widget.localMultiplayer
                                  ? 'Player ${_currentPlayer + 1} · $_currentAttempts/$limit incorrect'
                                  : _resolved && _answerRevealed
                                  ? 'Attempts used: $_currentAttempts of $limit'
                                  : 'Incorrect attempts: $_currentAttempts of $limit',
                              style: const TextStyle(
                                color: AppColors.darkGrey,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _FractionAnswerBuilder(
                  numerator: _numerator,
                  denominator: _denominator,
                  activeField: _activeField,
                  selectedCard: _selectedCard,
                  enabled: !_resolved,
                  onSelectField: _selectField,
                  onPlaceSelected: _placeSelectedCard,
                ),
                const SizedBox(height: 12),
                Text(
                  _difficulty == FractionClashDifficulty.easy
                      ? 'Choose from the four digit cards'
                      : 'Choose from the digit cards 0–9',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 7,
                  children: [
                    for (final digit in _puzzle.cards)
                      SizedBox(
                        key: ValueKey('fraction-clash-card-$digit'),
                        width: 52,
                        height: 66,
                        child: NumberCard(
                          value: digit,
                          selected: _selectedCard == digit,
                          dimmed:
                              _numerator == digit || _denominator == digit,
                          onTap: !_resolved &&
                                  _numerator != digit &&
                                  _denominator != digit
                              ? () => _selectCard(digit)
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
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
                        onPressed: _resolved
                            ? _nextRound
                            : _answerComplete
                            ? _submit
                            : null,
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
                if (_resolved && _answerRevealed)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'One correct answer: ${_puzzle.expected.label}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'NO TIMER',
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

class _FractionAnswerBuilder extends StatelessWidget {
  const _FractionAnswerBuilder({
    required this.numerator,
    required this.denominator,
    required this.activeField,
    required this.selectedCard,
    required this.enabled,
    required this.onSelectField,
    required this.onPlaceSelected,
  });

  final int? numerator;
  final int? denominator;
  final _FractionField activeField;
  final int? selectedCard;
  final bool enabled;
  final ValueChanged<_FractionField> onSelectField;
  final VoidCallback onPlaceSelected;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        'Your fraction',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _FractionInput(
            key: const ValueKey('fraction-clash-numerator'),
            label: 'Numerator',
            value: numerator,
            selected: activeField == _FractionField.numerator,
            enabled: enabled,
            onTap: () => onSelectField(_FractionField.numerator),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Container(width: 3, height: 68, color: AppColors.navy),
          ),
          _FractionInput(
            key: const ValueKey('fraction-clash-denominator'),
            label: 'Denominator',
            value: denominator,
            selected: activeField == _FractionField.denominator,
            enabled: enabled,
            onTap: () => onSelectField(_FractionField.denominator),
          ),
        ],
      ),
      const SizedBox(height: 8),
      FilledButton.tonal(
        onPressed: enabled && selectedCard != null ? onPlaceSelected : null,
        child: Text(
          selectedCard == null
              ? 'Select a digit card'
              : 'Place $selectedCard in the ${activeField.name}',
        ),
      ),
    ],
  );
}

class _FractionInput extends StatelessWidget {
  const _FractionInput({
    required this.label,
    required this.value,
    required this.selected,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final int? value;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: enabled,
    label: '$label${value == null ? ', empty' : ', $value'}',
    child: InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 78,
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.info : AppColors.darkGrey,
            width: selected ? 3 : 1.5,
          ),
        ),
        child: Text(
          value?.toString() ?? '?',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ),
  );
}
