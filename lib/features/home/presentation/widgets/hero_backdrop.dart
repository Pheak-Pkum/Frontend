import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../progress/presentation/widgets/motion.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';

/// The purple welcome background: a slowly shifting gradient with floating
/// Khmer letters and twinkling stars behind the content. Everything stands
/// still when the system asks for reduced motion.
class HeroBackdrop extends StatefulWidget {
  const HeroBackdrop({super.key, required this.child, this.watermark});

  final Widget child;

  /// Large, faint Khmer letters in the corner.
  final String? watermark;

  @override
  State<HeroBackdrop> createState() => _HeroBackdropState();
}

class _HeroBackdropState extends State<HeroBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
    value: 0.25,
  );

  /// (letter, x, y in -1..1, size, phase)
  static const List<(String, double, double, double, double)> _letters = [
    ('ក', -0.92, -0.55, 46, 0.0),
    ('ម', 0.55, -0.9, 38, 0.3),
    ('ស', -0.55, 0.85, 42, 0.6),
    ('ខ', 0.95, 0.35, 50, 0.85),
    ('ឆ', 0.1, 0.95, 34, 0.45),
  ];

  /// (x, y in -1..1, size, phase)
  static const List<(double, double, double, double)> _stars = [
    (-0.2, -0.85, 13, 0.0),
    (0.82, -0.3, 10, 0.35),
    (-0.85, 0.3, 9, 0.7),
    (0.35, 0.75, 8, 0.15),
    (-0.4, 0.05, 7, 0.55),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0.25;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mark = widget.watermark;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _controller.value * 2 * math.pi;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1 + 0.5 * math.sin(t), -1),
                end: Alignment(1, 1 - 0.5 * math.cos(t)),
                colors: const [
                  Color(0xFFBFE4FF),
                  Color(0xFFD3EBFF),
                  Color(0xFFEAF5FF),
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -90 + 12 * math.sin(t),
                  right: -70,
                  child: const _Bubble(size: 230, opacity: 0.10),
                ),
                Positioned(
                  top: 70 + 8 * math.cos(t),
                  left: -26,
                  child: const _Dot(size: 70, color: Color(0xFFF7E3A1)),
                ),
                Positioned(
                  bottom: 96,
                  right: -22 + 6 * math.sin(t),
                  child: const _Dot(size: 54, color: Color(0xFFF8DCCB)),
                ),
                Positioned(
                  bottom: -80,
                  left: -60 + 10 * math.cos(t),
                  child: const _Bubble(size: 180, opacity: 0.08),
                ),
                for (final (char, x, y, size, phase) in _letters)
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: Align(
                        alignment: Alignment(x, y),
                        child: Transform.translate(
                          offset: Offset(
                            6 * math.sin(t + phase * 6),
                            8 * math.cos(t + phase * 5),
                          ),
                          child: Transform.rotate(
                            angle: 0.12 * math.sin(t + phase * 4),
                            child: Text(
                              char,
                              style: khmerText(
                                size,
                                weight: FontWeight.w800,
                                color: AppTheme.primary.withValues(alpha: 0.13),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                for (final (x, y, size, phase) in _stars)
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: Align(
                        alignment: Alignment(x, y),
                        child: Icon(
                          Icons.star_rounded,
                          size: size,
                          color: AppTheme.accentYellow.withValues(
                            alpha:
                                0.35 + 0.6 * _twinkle(t + phase * 2 * math.pi),
                          ),
                        ),
                      ),
                    ),
                  ),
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
                          color: AppTheme.primary.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                  ),
                child!,
              ],
            ),
          );
        },
      ),
    );
  }

  /// 0..1, slow and soft.
  static double _twinkle(double angle) => (math.sin(angle * 2) + 1) / 2;
}

/// A soft coloured circle (yellow or orange) peeking in from the edge.
class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.85),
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
        color: Colors.white.withValues(alpha: opacity * 5),
      ),
    );
  }
}
