import 'package:flutter/material.dart';

import 'progress_styles.dart';

/// The brand gradient with rounded bottom corners, soft bubbles and a few
/// sparkles. Used as the header of Home and of the leaderboard.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key, required this.child, this.watermark});

  final Widget child;

  /// Large, faint Khmer letters drawn behind the content.
  final String? watermark;

  @override
  Widget build(BuildContext context) {
    final mark = watermark;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: brandGradient),
        child: Stack(
          children: [
            const Positioned(
              top: -90,
              right: -70,
              child: _Bubble(size: 230, opacity: 0.10),
            ),
            const Positioned(
              bottom: -80,
              left: -60,
              child: _Bubble(size: 180, opacity: 0.08),
            ),
            const Positioned(
              top: 70,
              left: -22,
              child: _Bubble(size: 60, opacity: 0.07),
            ),
            const Positioned(top: 30, right: 110, child: _Sparkle(size: 12)),
            const Positioned(top: 130, right: 28, child: _Sparkle(size: 9)),
            const Positioned(bottom: 46, left: 36, child: _Sparkle(size: 8)),
            if (mark != null)
              Positioned(
                right: -8,
                bottom: -28,
                child: ExcludeSemantics(
                  child: Text(
                    mark,
                    style: khmerText(
                      112,
                      weight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}

class _Sparkle extends StatelessWidget {
  const _Sparkle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.star_rounded,
      size: size,
      color: Colors.white.withValues(alpha: 0.35),
    );
  }
}
