import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AnimatedGameFeedback extends StatefulWidget {
  const AnimatedGameFeedback({
    required this.message,
    required this.isPositive,
    super.key,
  });

  final String message;
  final bool isPositive;

  @override
  State<AnimatedGameFeedback> createState() => _AnimatedGameFeedbackState();
}

class _AnimatedGameFeedbackState extends State<AnimatedGameFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.isPositive) _shakeController.forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedGameFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.message != oldWidget.message ||
        widget.isPositive != oldWidget.isPositive) {
      if (!widget.isPositive) {
        _shakeController.forward(from: 0);
      } else {
        _shakeController
          ..stop()
          ..value = 0;
      }
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      liveRegion: true,
      child: AnimatedBuilder(
        animation: _shakeController,
        builder: (context, child) {
          final progress = reduceMotion || widget.isPositive
              ? 1.0
              : _shakeController.value;
          final offset = math.sin(progress * math.pi * 6) * (1 - progress) * 5;
          return Transform.translate(offset: Offset(offset, 0), child: child);
        },
        child: AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.15),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: Row(
            key: ValueKey('${widget.message}:${widget.isPositive}'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.isPositive
                    ? Icons.check_circle_rounded
                    : Icons.refresh_rounded,
                size: 20,
                color: widget.isPositive
                    ? AppColors.primaryDark
                    : AppColors.error,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: widget.isPositive
                        ? AppColors.primaryDark
                        : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
