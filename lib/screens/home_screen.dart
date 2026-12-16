import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/game.dart';
import '../providers/progress_provider.dart';
import '../models/recommendation_engine.dart';
import '../games/grid_hunt/grid_hunt_logic.dart';
import '../games/grid_hunt/grid_hunt_screen.dart';
import '../games/math_array/math_array_screen.dart';
import '../games/combo_forge/combo_forge_screen.dart';
import '../games/math_snap/math_snap_screen.dart';
import '../games/number_leap/number_leap_screen.dart';
import '../games/number_builder/number_builder_screen.dart';
import '../games/pizza_party/pizza_party_screen.dart';
import '../games/slot_wars/slot_wars_screen.dart';
import '../games/fraction_clash/fraction_clash_screen.dart';
import '../games/fair_share/fair_share_screen.dart';
import '../games/factor_frenzy/factor_frenzy_screen.dart';
import '../games/decimal_dash/decimal_dash_screen.dart';
import '../games/math_bingo/math_bingo_logic.dart';
import '../games/math_bingo/math_bingo_screen.dart';
import '../games/ice_trail/ice_trail_screen.dart';
import '../theme/app_assets.dart';
import '../theme/app_theme.dart';
import '../widgets/animal_avatar.dart';
import '../widgets/number_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [const JourneyTab(), const RankTab(), const SettingsTab()];
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _tab, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: [
          NavigationDestination(
            icon: Image.asset(
              AppAssets.home,
              width: 28,
              height: 28,
              color: Colors.white,
            ),
            selectedIcon: Image.asset(
              AppAssets.home,
              width: 28,
              height: 28,
              color: AppColors.primaryDark,
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Image.asset(
              AppAssets.rank,
              width: 28,
              height: 28,
              color: Colors.white,
            ),
            selectedIcon: Image.asset(
              AppAssets.rank,
              width: 28,
              height: 28,
              color: AppColors.primaryDark,
            ),
            label: 'Rank',
          ),
          NavigationDestination(
            icon: Image.asset(
              AppAssets.settings,
              width: 28,
              height: 28,
              color: Colors.white,
            ),
            selectedIcon: Image.asset(
              AppAssets.settings,
              width: 28,
              height: 28,
              color: AppColors.primaryDark,
            ),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class JourneyTab extends ConsumerStatefulWidget {
  const JourneyTab({super.key});

  @override
  ConsumerState<JourneyTab> createState() => _JourneyTabState();
}

class _JourneyTabState extends ConsumerState<JourneyTab> {
  int? _selectedCourse;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final currentIndex = progress.currentProfile;
    final profile = currentIndex == null
        ? null
        : progress.profiles[currentIndex];
    final startingCourse = profile?.startingCourse ?? 1;
    final recommendedGame =
        allGames
            .where((game) => game.id == progress.recommendedGameId)
            .firstOrNull ??
        allGames.firstWhere(
          (game) => game.course == startingCourse && game.available,
          orElse: () =>
              allGames.firstWhere((game) => game.course == startingCourse),
        );
    final selectedCourse = _selectedCourse ?? recommendedGame.course;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, ${profile?.name ?? 'Adventurer'}!',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const Text('Ready for today’s quest?'),
                  ],
                ),
              ),
              Semantics(
                label: 'Switch player profile',
                button: true,
                child: IconButton(
                  tooltip: 'Switch player',
                  onPressed: () => context.go('/profiles'),
                  icon: const Icon(Icons.switch_account_rounded),
                ),
              ),
              _CoinPill(coins: progress.coins),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              AnimalAvatar(name: profile?.avatar ?? '', size: 40),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  button: true,
                  label:
                      'Open ${profile?.name ?? 'player'} profile, ${progress.xp} XP, ${progress.coins} coins',
                  child: InkWell(
                    onTap: () => context.push('/profile'),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'XP ${progress.xp}  ·  🔥 ${progress.streak}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _ContinueQuestCard(
            game: recommendedGame,
            stars: progress.gameStars[recommendedGame.id] ?? 0,
            onTap: () => _showGameQuickView(
              context,
              recommendedGame,
              progress.gameStars[recommendedGame.id] ?? 0,
              initialDifficulty:
                  progress.recommendedDifficulty ?? GameDifficulty.medium,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (var index = 1; index <= 3; index++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('Course $index'),
                          selected: selectedCourse == index,
                          onSelected: (_) {
                            final available = const RecommendationEngine()
                                .isCourseAvailable(
                                  learnerStartingCourse: startingCourse,
                                  course: index,
                                  masteredCourses: progress.masteredCourses,
                                );
                            if (!available) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Complete your current course to unlock this adventure.',
                                  ),
                                ),
                              );
                            } else {
                              setState(() => _selectedCourse = index);
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _JourneyMap(
                  course: selectedCourse,
                  learnerStartingCourse: startingCourse,
                  masteredCourses: progress.masteredCourses,
                  completedGameIds: progress.completedGameIds,
                  gameStars: progress.gameStars,
                  recommendedGameId: progress.recommendedGameId,
                  recommendedDifficulty: progress.recommendedDifficulty,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JourneyMap extends StatelessWidget {
  const _JourneyMap({
    required this.course,
    required this.learnerStartingCourse,
    required this.masteredCourses,
    required this.completedGameIds,
    required this.gameStars,
    required this.recommendedGameId,
    required this.recommendedDifficulty,
  });

  static const _nodeX = <double>[
    0.60,
    0.32,
    0.48,
    0.72,
    0.68,
    0.45,
    0.28,
    0.36,
    0.62,
    0.73,
    0.61,
    0.40,
    0.28,
    0.38,
    0.64,
    0.74,
    0.58,
    0.35,
    0.28,
    0.49,
    0.69,
  ];

  final int course;
  final int learnerStartingCourse;
  final Set<int> masteredCourses;
  final Set<String> completedGameIds;
  final Map<String, int> gameStars;
  final String? recommendedGameId;
  final GameDifficulty? recommendedDifficulty;

  @override
  Widget build(BuildContext context) {
    final courseTheme = CourseTheme.forCourse(course);
    final courseTitle =
        'Course $course · ${courseTheme.title} · ${courseTheme.region}';
    final games = allGames.where((game) => game.course == course).toList();
    final nextGame = games
        .where(
          (game) =>
              game.course == course && !completedGameIds.contains(game.id),
        )
        .firstOrNull;
    final suggestedGameId = recommendedGameId ?? nextGame?.id;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Icon(Icons.explore_rounded, color: courseTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$courseTitle · ${games.length} games',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final mapWidth = constraints.maxWidth;
              final mapHeight = mapWidth * (1920 / 1080);
              final nodeWidth = mapWidth < 390 ? mapWidth * 0.48 : 184.0;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 20),
                child: Center(
                  child: SizedBox(
                    width: mapWidth,
                    height: mapHeight,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Semantics(
                            label: 'MathQuest $courseTitle journey map',
                            child: Image.asset(
                              courseTheme.backgroundAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  ColoredBox(color: courseTheme.surface),
                            ),
                          ),
                          CustomPaint(
                            painter: _JourneyPathPainter(
                              xPositions: _nodeX.take(games.length).toList(),
                              color: courseTheme.primary,
                            ),
                          ),
                          for (var index = 0; index < games.length; index++)
                            Positioned(
                              left:
                                  ((mapWidth * _nodeX[index]) - (nodeWidth / 2))
                                      .clamp(4.0, mapWidth - nodeWidth - 4.0)
                                      .toDouble(),
                              top:
                                  _nodeCenterY(index, games.length, mapHeight) -
                                  26,
                              width: nodeWidth,
                              height: 52,
                              child: _animateJourneyEntry(
                                context,
                                _JourneyGameNode(
                                  key: ValueKey(
                                    'journey-game-${games[index].id}',
                                  ),
                                  number: index + 1,
                                  game: games[index],
                                  selectedCourse: course,
                                  available: const RecommendationEngine()
                                      .isCourseAvailable(
                                        learnerStartingCourse:
                                            learnerStartingCourse,
                                        course: games[index].course,
                                        masteredCourses: masteredCourses,
                                      ),
                                  recommended:
                                      games[index].id == suggestedGameId,
                                  completed: completedGameIds.contains(
                                    games[index].id,
                                  ),
                                  stars: gameStars[games[index].id] ?? 0,
                                  onTap: () {
                                    final game = games[index];
                                    final available =
                                        const RecommendationEngine()
                                            .isCourseAvailable(
                                              learnerStartingCourse:
                                                  learnerStartingCourse,
                                              course: game.course,
                                              masteredCourses: masteredCourses,
                                            );
                                    if (!available) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Master the previous course to unlock this adventure.',
                                              ),
                                            ),
                                          );
                                      return;
                                    }
                                    _showGameQuickView(
                                      context,
                                      game,
                                      gameStars[game.id] ?? 0,
                                      initialDifficulty:
                                          game.id == recommendedGameId
                                          ? recommendedDifficulty ??
                                                GameDifficulty.medium
                                          : GameDifficulty.medium,
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  double _nodeCenterY(int index, int count, double height) =>
      height * (0.88 - (count <= 1 ? 0 : index * (0.76 / (count - 1))));
}

Widget _animateJourneyEntry(BuildContext context, Widget child) {
  if (MediaQuery.disableAnimationsOf(context)) return child;
  return child
      .animate()
      .fadeIn(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      )
      .slideY(
        begin: 0.06,
        end: 0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
}

class _JourneyPathPainter extends CustomPainter {
  const _JourneyPathPainter({required this.xPositions, required this.color});

  final List<double> xPositions;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (xPositions.length < 2) return;
    final points = [
      for (var index = 0; index < xPositions.length; index++)
        Offset(
          size.width * xPositions[index],
          size.height * (0.88 - index * (0.76 / (xPositions.length - 1))),
        ),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final middleY = (previous.dy + current.dy) / 2;
      path.cubicTo(
        previous.dx,
        middleY,
        current.dx,
        middleY,
        current.dx,
        current.dy,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_JourneyPathPainter oldDelegate) =>
      oldDelegate.xPositions != xPositions || oldDelegate.color != color;
}

class _JourneyGameNode extends StatelessWidget {
  const _JourneyGameNode({
    required this.number,
    required this.game,
    required this.selectedCourse,
    required this.available,
    required this.recommended,
    required this.completed,
    required this.stars,
    required this.onTap,
    super.key,
  });

  final int number;
  final GameEntry game;
  final int selectedCourse;
  final bool available;
  final bool recommended;
  final bool completed;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mastered = stars == 3;
    final status = !available
        ? 'Locked'
        : mastered
        ? 'Mastered'
        : completed
        ? 'Completed · $stars stars'
        : recommended
        ? 'Recommended next'
        : 'Available';
    final icon = !available
        ? Icons.lock_outline_rounded
        : mastered
        ? Icons.star_rounded
        : completed
        ? Icons.check_rounded
        : recommended
        ? Icons.play_arrow_rounded
        : game.icon;
    final courseTheme = CourseTheme.forCourse(game.course);

    return Semantics(
      button: true,
      label: 'Game $number, ${game.title}, $status',
      child: Material(
        color: Colors.white.withValues(alpha: 0.96),
        elevation: recommended ? 5 : 2,
        shadowColor: AppColors.navy.withValues(alpha: 0.35),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          side: BorderSide(
            color: recommended
                ? AppColors.gold
                : game.course == selectedCourse
                ? AppColors.primaryDark
                : courseTheme.primary,
            width: recommended ? 3 : 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: available
                      ? courseTheme.surface
                      : AppColors.lightGrey,
                  foregroundColor: AppColors.navy,
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        game.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.2),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          status,
                          key: ValueKey(status),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.darkGrey,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    icon,
                    key: ValueKey(status),
                    size: 18,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinueQuestCard extends StatelessWidget {
  const _ContinueQuestCard({
    required this.game,
    required this.stars,
    required this.onTap,
  });

  final GameEntry game;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.primaryDark,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.explore_rounded, color: Colors.white, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Continue Your Quest',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  game.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Your best: ${'★' * stars}${'☆' * (3 - stars)}',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.navy,
            ),
            onPressed: onTap,
            child: const Text('Play'),
          ),
        ],
      ),
    ),
  );
}

void _showGameQuickView(
  BuildContext context,
  GameEntry game,
  int stars, {
  GameDifficulty initialDifficulty = GameDifficulty.medium,
}) {
  final pageContext = context;
  showModalBottomSheet<void>(
    context: pageContext,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(game.icon, size: 48, color: AppColors.primaryDark),
              const SizedBox(height: 8),
              Text(
                game.title,
                textAlign: TextAlign.center,
                style: Theme.of(sheetContext).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              if (game.id == 'number-builder') ...[
                const Text(
                  'Sample: build the smallest number from 3, 6, 1',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 3),
                    ),
                    SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 6),
                    ),
                    SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 1),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'combo-forge') ...[
                const Text(
                  'Sample: target 15 · 3 × 5',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 3),
                    ),
                    SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 5),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'math-snap') ...[
                const Text(
                  'Sample: 2 + 3 = target 5',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 2),
                    ),
                    SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 3),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'math-array') ...[
                const Text(
                  'Sample: 3 rows · 4 dots in each row',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  '3 × 4 = ?',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'number-leap') ...[
                const Text(
                  'Sample: 5 → 8 → ? → 14 → 17',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'pizza-party') ...[
                const Text(
                  'Sample: 3 red slices · 5 equal slices',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'What fraction is red?',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'slot-wars') ...[
                const Text(
                  'Sample: MAXIMIZE · _ + _ − _',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'fraction-clash') ...[
                const Text(
                  'Sample: 1/2 × 3/4 = ?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'fair-share') ...[
                const Text(
                  'Sample: Share 20 across 2 equal groups',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'factor-frenzy') ...[
                const Text(
                  'TARGET 12 · Find every factor card',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'decimal-dash') ...[
                const Text(
                  'Sample: Round 4.67 to the nearest tenth',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'math-bingo') ...[
                const Text(
                  'Cards 2 · 3 · 4 → claim a board number',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
              ] else if (game.id == 'grid-hunt') ...[
                const Text(
                  'Sample cards · target 9',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 2),
                    ),
                    SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 3),
                    ),
                    SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      height: 80,
                      child: NumberCard(value: 4),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              Text(
                game.id == 'number-builder'
                    ? 'Arrange digit cards into the best place-value number.'
                    : game.id == 'combo-forge'
                    ? 'Build an expression that reaches the target.'
                    : game.id == 'math-snap'
                    ? 'Race Prof Penguin to reach the target using two cards.'
                    : game.id == 'grid-hunt'
                    ? 'Trace a path through touching number cards to reach the target.'
                    : game.id == 'math-array'
                    ? 'Read equal rows and build the matching multiplication fact.'
                    : game.id == 'number-leap'
                    ? 'Find the number pattern and fill each missing step.'
                    : game.id == 'pizza-party'
                    ? 'Explore fraction puzzles with colorful, equal pizza slices.'
                    : game.id == 'slot-wars'
                    ? 'Place digit cards into equations to maximize, minimize, or reach a target.'
                    : game.id == 'fraction-clash'
                    ? 'Build, compare, multiply, and simplify fractions with digit cards.'
                    : game.id == 'fair-share'
                    ? 'Distribute every digit card into equal-total groups.'
                    : game.id == 'factor-frenzy'
                    ? 'Collect the digit cards that divide the target evenly.'
                    : game.id == 'decimal-dash'
                    ? 'Compare, round, and build decimals from digit cards.'
                    : game.id == 'math-bingo'
                    ? 'Make numbers on your board using card combinations.'
                    : 'Practice ${_skillForGame(game)} through a quick maths challenge.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Skill: ${_skillForGame(game)}  ·  Your best: ${'★' * stars}${'☆' * (3 - stars)}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _showGameSetup(
                    pageContext,
                    game,
                    initialDifficulty: initialDifficulty,
                  );
                },
                child: const Text('Play'),
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  showDialog<void>(
                    context: pageContext,
                    builder: (context) => AlertDialog(
                      title: Text('How to play ${game.title}'),
                      content: Text(
                        game.id == 'number-builder'
                            ? 'Place each digit into a slot to build the smallest or largest number. On Hard, get closest to the target. Leading zero is not allowed, and ties for closest answers are accepted.'
                            : game.id == 'combo-forge'
                            ? 'Build an expression from the available digit and operator cards. The result is hidden until you submit. Hard expressions must include multiplication; wrong submissions deduct game points, not coins.'
                            : game.id == 'math-snap'
                            ? 'Choose two number cards and use the operation for your difficulty to make the target. Press SNAP! to submit. A correct answer wins the round; wrong SNAP penalties apply on Medium and Hard. Online Player vs Player needs a server and is not available yet.'
                            : game.id == 'grid-hunt'
                            ? 'Select touching cards by dragging or tapping. Their sum must equal the target. A wrong claim does not advance the round.'
                            : game.id == 'math-array'
                            ? 'Count rows or groups first, then items in one row. Build rows × items = total using the digit pad. Each round has two tries; Hard may hide equal rows. Hints cost 3 coins. There is no timer.'
                            : game.id == 'number-leap'
                            ? 'Find one consistent skip-counting or multiplication pattern and enter each missing number with the digit pad. Hard can have two blanks. Each round has two tries; hints cost 3 coins. There is no timer.'
                            : game.id == 'pizza-party'
                            ? 'Easy names the red fraction, Medium adds two shares with the same denominator, and Hard finds an equivalent fraction. Each level has eight rounds, two tries per round, and one 3-coin hint per round. Solo is available now; online multiplayer needs a shared session backend.'
                            : game.id == 'slot-wars'
                            ? 'Place every 0–9 digit card into the visible equation, then SLAM. Easy uses addition and subtraction, Medium adds multiplication and division, and Hard adds brackets and negative values. Maximize, minimize, or reach the shown target using standard order of operations. Solo only, no timer.'
                            : game.id == 'fraction-clash'
                            ? 'Use digit cards 0–9 to build fractions. Easy finds the largest or smallest proper fraction; Medium finds a fraction between two values or multiplies; Hard simplifies fractions and products. Denominator cannot be zero. Solo is available; online multiplayer needs a shared session service.'
                            : game.id == 'fair-share'
                            ? 'Use every 0–9 card exactly once across the required number of groups. Easy has 2 groups, Medium 3, and Hard 4. Submit when each group has the same total. Any mathematically valid distribution is accepted. There is no timer.'
                            : game.id == 'factor-frenzy'
                            ? 'Tap each 1–9 card that divides the target evenly. Correct factors are collected for +1 coin; wrong cards stay. Easy is 4×4 for 60 seconds with a target up to 25; Medium and Hard are 4×5 for 45 seconds. The grid refreshes every 10 seconds, and Hard changes target each time. Solo only.'
                            : game.id == 'decimal-dash'
                            ? 'Easy builds the largest, smallest, or closest decimal from four cards. Medium rounds to a whole number or tenth. Hard converts a simple fraction to a decimal. Use individual 0–9 cards; solo only, no timer.'
                            : game.id == 'math-bingo'
                            ? 'Choose 2 or 3 digit cards and make an unclaimed number on your board. Easy adds, Medium multiplies, and Hard allows either operation. Get three in a row to win. Solo and vs AI are available; online Player vs Player needs a shared session service.'
                            : 'Follow the instructions shown when this game is available.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Got it'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('How to Play'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _skillForGame(GameEntry game) => switch (game.id) {
  'grid-hunt' => 'Addition',
  'math-snap' => 'Addition & multiplication',
  'number-builder' => 'Place value',
  'combo-forge' => 'Arithmetic & operations',
  'math-array' => 'Multiplication & equal groups',
  'number-leap' => 'Number patterns & skip counting',
  'pizza-party' => 'Fractions & equivalent fractions',
  'slot-wars' => 'Order of operations & algebraic reasoning',
  'fraction-clash' => 'Fractions',
  'fair-share' => 'Division & equal groups',
  'factor-frenzy' => 'Factors & divisibility',
  'decimal-dash' => 'Decimals & rounding',
  'math-bingo' => 'Mixed operations & strategy',
  'ice-trail' => 'Integer patterns & operations',
  'quick-grab' => 'Averages',
  _ => 'Number sense',
};

// TODO(multiplayer): Add online fraction sessions only after a shared service
// can distribute identical challenges and resolve competing submissions.
void _showGameSetup(
  BuildContext context,
  GameEntry game, {
  required GameDifficulty initialDifficulty,
}) {
  final pageContext = context;
  var difficulty = initialDifficulty;
  var mode = game.id == 'math-snap' ? 'vs AI' : 'Solo';
  final soloOnlyGame = {
    'number-builder',
    'combo-forge',
    'math-array',
    'number-leap',
    'pizza-party',
    'slot-wars',
    'fair-share',
    'factor-frenzy',
    'decimal-dash',
    'ice-trail',
  }.contains(game.id);
  showModalBottomSheet<void>(
    context: pageContext,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Set up ${game.title}',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              if (!soloOnlyGame) ...[
                const SizedBox(height: 12),
                const Text('Choose a mode'),
                SegmentedButton<String>(
                  segments: game.id == 'math-snap'
                      ? const [
                          ButtonSegment(value: 'vs AI', label: Text('vs AI')),
                          ButtonSegment(
                            value: 'Online PvP',
                            label: Text('Online PvP'),
                            enabled: false,
                          ),
                        ]
                      : game.id == 'fraction-clash'
                      ? const [
                          ButtonSegment(value: 'Solo', label: Text('Solo')),
                          ButtonSegment(
                            value: 'Local',
                            label: Text('Local 2-player'),
                          ),
                        ]
                      : game.id == 'math-bingo'
                      ? const [
                          ButtonSegment(value: 'Solo', label: Text('Solo')),
                          ButtonSegment(value: 'vs AI', label: Text('vs AI')),
                          ButtonSegment(
                            value: 'Online PvP',
                            label: Text('Online PvP'),
                            enabled: false,
                          ),
                        ]
                      : const [
                          ButtonSegment(value: 'Solo', label: Text('Solo')),
                          ButtonSegment(value: 'vs AI', label: Text('vs AI')),
                          ButtonSegment(value: 'Local', label: Text('Local')),
                        ],
                  selected: {mode},
                  onSelectionChanged: (selection) =>
                      setSheetState(() => mode = selection.first),
                  showSelectedIcon: false,
                ),
              ],
              if (game.id == 'math-snap') ...[
                const SizedBox(height: 6),
                Text(
                  'Online PvP will be available when server-based sessions are connected.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (game.id == 'fraction-clash') ...[
                const SizedBox(height: 6),
                Text(
                  'Local 2-player shares one device. Online play needs a session server.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (game.id == 'math-bingo') ...[
                const SizedBox(height: 6),
                Text(
                  'Online Player vs Player needs a shared session server. Solo and vs AI work now.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              const Text('Difficulty  ·  Recommended: Medium'),
              SegmentedButton<GameDifficulty>(
                segments: const [
                  ButtonSegment(
                    value: GameDifficulty.easy,
                    label: Text('Easy'),
                  ),
                  ButtonSegment(
                    value: GameDifficulty.medium,
                    label: Text('Medium'),
                  ),
                  ButtonSegment(
                    value: GameDifficulty.hard,
                    label: Text('Hard'),
                  ),
                ],
                selected: {difficulty},
                onSelectionChanged: (selection) =>
                    setSheetState(() => difficulty = selection.first),
                showSelectedIcon: false,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: game.id == 'grid-hunt'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => GridHuntScreen(
                              initialDifficulty:
                                  GridHuntDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'math-snap'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MathSnapScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'number-builder'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NumberBuilderScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'combo-forge'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ComboForgeScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'math-array'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MathArrayScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'number-leap'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NumberLeapScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'pizza-party'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PizzaPartyScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'slot-wars'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SlotWarsScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'fraction-clash'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => FractionClashScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                              localMultiplayer: mode == 'Local',
                            ),
                          ),
                        );
                      }
                    : game.id == 'fair-share'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => FairShareScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'factor-frenzy'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => FactorFrenzyScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'decimal-dash'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DecimalDashScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : game.id == 'math-bingo'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MathBingoScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                              mode: mode == 'vs AI'
                                  ? MathBingoMode.versusAI
                                  : MathBingoMode.solo,
                            ),
                          ),
                        );
                      }
                    : game.id == 'ice-trail'
                    ? () {
                        Navigator.pop(context);
                        Navigator.of(pageContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => IceTrailScreen(
                              initialDifficulty:
                                  GameDifficulty.values[difficulty.index],
                            ),
                          ),
                        );
                      }
                    : null,
                child: Text(game.available ? 'Start Game' : 'Coming soon'),
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                  showDialog<void>(
                    context: pageContext,
                    builder: (context) => AlertDialog(
                      title: Text('How to play ${game.title}'),
                      content: Text(
                        game.id == 'number-builder'
                            ? 'Use digit cards 0–9 to build the optimal 2- or 3-digit number. Do not start with zero. Hard adds a closest-to-target challenge. There is no timer.'
                            : game.id == 'combo-forge'
                            ? 'Build a valid arithmetic expression from digit cards. The result stays hidden until submission. Hard requires multiplication. There is no timer.'
                            : game.id == 'math-snap'
                            ? 'Select two cards that make the target. Easy uses addition, Medium uses multiplication, and Hard lets you choose. Press SNAP! to submit. Wrong SNAP penalties are 0, 1, and 2 coins for Easy, Medium, and Hard.'
                            : game.id == 'grid-hunt'
                            ? 'Select touching cards by dragging or tapping. Their sum must equal the target. A wrong claim does not advance the round.'
                            : game.id == 'math-array'
                            ? 'Count equal rows or groups first, then items in one row. Enter the ordered equation with the digit pad. You have two tries per round; hints cost 3 coins. There is no timer.'
                            : game.id == 'number-leap'
                            ? 'Find a consistent skip-counting or multiplication pattern. Enter each missing number using the digit pad. You have two tries per round; hints cost 3 coins. There is no timer.'
                            : game.id == 'pizza-party'
                            ? 'Solve eight fraction puzzles using the number-card keypad. Easy names fractions, Medium adds matching denominators, and Hard finds equivalent fractions. Hints cost 3 coins. Online multiplayer is planned after a shared session backend is available.'
                            : game.id == 'slot-wars'
                            ? 'Place every digit card into the equation slots. SLAM when the arrangement maximizes/minimizes the result or reaches the target. PEMDAS and Hard-level brackets apply. Solo only, untimed, with unlimited rearrangements.'
                            : game.id == 'fraction-clash'
                            ? 'Build answers using digit cards. Compare fractions, find any value strictly between the boundaries, multiply, or simplify to lowest terms. Easy has unlimited wrong tries, Medium 8, Hard 6. No timer. Local 2-player passes the same challenge between players; online play needs a shared session backend.'
                            : game.id == 'fair-share'
                            ? 'Distribute every digit card exactly once among 2, 3, or 4 groups. All group totals must match. Drag cards or tap a card and use a group’s placement button; tap a placed card to return it. It is solo and untimed.'
                            : game.id == 'factor-frenzy'
                            ? 'Tap cards 1–9 that divide the target without a remainder. A correct factor is removed and earns one coin; an incorrect card stays. The board refreshes every 10 seconds. Easy/Medium retain the target, while Hard picks a different target each refresh. Solo, timed, and no refresh countdown is shown.'
                            : game.id == 'decimal-dash'
                            ? 'Easy compares built decimals, Medium rounds a decimal to a whole or tenth, and Hard converts familiar fractions. Use the digit cards to build the answer. Solo and untimed.'
                            : game.id == 'math-bingo'
                            ? 'Choose 2 or 3 cards and claim the resulting number on your board. Easy uses addition, Medium multiplication, and Hard lets you choose either. Three in a row wins. Solo and vs AI are supported; online PvP is unavailable until a shared session backend is connected. No timer.'
                            : game.id == 'ice-trail'
                            ? 'Fill the missing stepping stone in each number pattern. Easy uses positive addition, Medium uses signed jumps across zero, and Hard uses multiplication. Five trails, solo, no timer.'
                            : 'Follow the instructions shown when this game is available.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Got it'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('How to Play'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CoinPill extends StatelessWidget {
  const _CoinPill({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.monetization_on_rounded,
            size: 18,
            color: AppColors.navy,
          ),
          const SizedBox(width: 5),
          AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            ),
            child: Text(
              '$coins',
              key: ValueKey(coins),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class RankTab extends StatefulWidget {
  const RankTab({super.key});

  @override
  State<RankTab> createState() => _RankTabState();
}

class _RankTabState extends State<RankTab> {
  String _period = 'This Week';

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Rank',
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final period in ['This Week', 'Monthly', 'All Time'])
            ChoiceChip(
              label: Text(period),
              selected: period == _period,
              onSelected: (_) => setState(() => _period = period),
            ),
        ],
      ),
      const SizedBox(height: 16),
      // TODO(backend/leaderboard): Fetch ranked players for the selected period.
      const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                'Your adventure is your own',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
              ),
              SizedBox(height: 8),
              Text(
                'Leaderboard rankings will appear when online play is connected.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(progressProvider);
    final index = state.currentProfile;
    final profile = index == null ? null : state.profiles[index];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Player profile',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back to quest'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            minTileHeight: 86,
            leading: AnimalAvatar(name: profile?.avatar ?? '', size: 56),
            title: Text(
              profile?.name ?? 'Adventurer',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: Text(
              profile == null
                  ? 'Add a profile to start'
                  : 'Grade ${profile.grade} · Course ${profile.startingCourse}',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatCard(
              icon: Icons.circle,
              label: 'Coins',
              value: '${state.coins}',
              color: AppColors.gold,
            ),
            const SizedBox(width: 10),
            _StatCard(
              icon: Icons.local_fire_department_rounded,
              label: 'Streak',
              value: '${state.streak} days',
              color: AppColors.warning,
            ),
            const SizedBox(width: 10),
            _StatCard(
              icon: Icons.bolt_rounded,
              label: 'Level ${state.xp ~/ 100 + 1}',
              value: '${state.xp} XP',
              color: AppColors.skyBlue,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Journey progress',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (state.completedGameIds.length / allGames.length)
                      .clamp(0.0, 1.0),
                  minHeight: 8,
                ),
                const SizedBox(height: 4),
                Text(
                  '${state.completedGameIds.length} of ${allGames.length} games completed',
                ),
              ],
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.warning,
            ),
            title: const Text('Achievements'),
            subtitle: const Text('View badges and achievements'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/achievements'),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.workspace_premium_outlined),
            title: Text('Certificates'),
            subtitle: Text('Course certificates will appear here.'),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.star_rounded, color: AppColors.gold),
            title: Text('Game stars'),
            subtitle: Text('Keep playing to collect stars!'),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
            Text(label),
          ],
        ),
      ),
    ),
  );
}

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool _effects = true;
  bool _music = true;
  bool _draggableCards = true;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Settings',
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w900),
      ),
      SwitchListTile(
        title: const Text('Sound effects'),
        value: _effects,
        onChanged: (value) => setState(() => _effects = value),
      ),
      SwitchListTile(
        title: const Text('Background music'),
        value: _music,
        onChanged: (value) => setState(() => _music = value),
      ),
      SwitchListTile(
        title: const Text('Draggable cards'),
        value: _draggableCards,
        onChanged: (value) => setState(() => _draggableCards = value),
      ),
      ListTile(
        leading: const Icon(Icons.help_outline),
        title: const Text('How to play'),
        onTap: () => _showInfo(
          context,
          'How to play',
          'Choose a game node on the journey map and follow the on-screen challenge.',
        ),
      ),
      ListTile(
        leading: const Icon(Icons.mail_outline),
        title: const Text('Contact us'),
        onTap: () => _showInfo(
          context,
          'Contact us',
          'Sommer Learning contact support will be connected in a future release.',
        ),
      ),
      ListTile(
        leading: const Icon(Icons.privacy_tip_outlined),
        title: const Text('Privacy policy'),
        onTap: () => _showInfo(
          context,
          'Privacy policy',
          'Privacy information will be provided before account services launch.',
        ),
      ),
      const Divider(),
      ListTile(
        leading: const Icon(Icons.lock_outline),
        title: const Text('Parent area'),
        subtitle: const Text('Solve a quick maths question to continue'),
        onTap: () => _showParentGate(context),
      ),
      // TODO(backend/subscriptions): Add parent-managed subscription controls.
    ],
  );
}

void _showInfo(BuildContext context, String title, String message) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

void _showParentGate(BuildContext context) {
  final answer = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Parent check'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('What is 8 + 7?'),
          const SizedBox(height: 10),
          TextField(
            controller: answer,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Answer',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final valid = answer.text.trim() == '15';
            Navigator.pop(dialogContext);
            if (valid) {
              _showInfo(
                context,
                'Parent area',
                'Parent controls and subscription options will be connected in a future release.',
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'That answer is not quite right. Please try again.',
                  ),
                ),
              );
            }
          },
          child: const Text('Continue'),
        ),
      ],
    ),
  ).whenComplete(answer.dispose);
}
