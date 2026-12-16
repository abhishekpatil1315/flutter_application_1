import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AnimatedRewardStars extends StatelessWidget {
  const AnimatedRewardStars({required this.stars, super.key});

  final int stars;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final clampedStars = stars.clamp(0, 3).toInt();
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduceMotion ? 1 : 0.65, end: 1),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 550),
      curve: Curves.elasticOut,
      builder: (context, scale, child) => Opacity(
        opacity: scale.clamp(0, 1),
        child: Transform.scale(scale: scale, child: child),
      ),
      child: Semantics(
        container: true,
        label: '$clampedStars out of 3 stars',
        child: Text(
          '${'★' * clampedStars}${'☆' * (3 - clampedStars)}',
          style: const TextStyle(fontSize: 32, color: AppColors.gold),
        ),
      ),
    );
  }
}
