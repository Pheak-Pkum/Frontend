import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/progress/presentation/widgets/motion.dart';
import '../theme/app_theme.dart';

/// Shared game-style layout for the sign-in and register pages: the app's
/// sky-blue world, floating Khmer letter bubbles, a chunky logo tile and the
/// form on a thick-edged white card. Everything stands still under reduced
/// motion.
class AuthShell extends StatefulWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.compact = false,
  });

  /// Tighter spacing and a smaller logo, so a long form fits one screen.
  final bool compact;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  State<AuthShell> createState() => _AuthShellState();
}

class _AuthShellState extends State<AuthShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0;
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
    return Scaffold(
      backgroundColor: AppTheme.bgTop,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.bgTop, AppTheme.bgBottom],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) =>
                      CustomPaint(painter: _Bubbles(_controller.value)),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    widget.compact ? 12 : 20,
                    20,
                    widget.compact ? 12 : 28,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Logo(
                          animation: _controller,
                          size: widget.compact ? 64 : 96,
                        ),
                        SizedBox(height: widget.compact ? 8 : 18),
                        FadeSlideIn(
                          child: Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: widget.compact ? 22 : 28,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                              fontFamily: 'Noto Sans Khmer',
                            ),
                          ),
                        ),
                        SizedBox(height: widget.compact ? 2 : 6),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 80),
                          child: Text(
                            widget.subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: widget.compact ? 13 : 14,
                              color: AppTheme.textSecondary,
                              fontFamily: 'Noto Sans Khmer',
                            ),
                          ),
                        ),
                        SizedBox(height: widget.compact ? 12 : 22),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 160),
                          offset: 26,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: widget.children,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The app logo as a chunky tile with a thick bottom edge, bobbing gently.
class _Logo extends StatelessWidget {
  const _Logo({required this.animation, required this.size});

  final Animation<double> animation;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, math.sin(animation.value * 2 * math.pi) * 5),
        child: child,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _LogoTile(
            text: 'ពាក្យ',
            width: size * 1.0,
            height: size * 0.78,
            fill: AppTheme.accentYellow,
            edge: const Color(0xFFE0A818),
            ink: AppTheme.ink,
            angle: -0.1,
            fontSize: size * 0.27,
          ),
          SizedBox(width: size * 0.14),
          _LogoTile(
            text: 'ផ្គុំ',
            width: size * 0.68,
            height: size * 0.78,
            fill: AppTheme.secondary,
            edge: AppTheme.primaryDark,
            ink: AppTheme.ink,
            angle: 0.04,
            fontSize: size * 0.3,
            yShift: size * 0.05,
          ),
        ],
      ),
    );
  }
}

/// One tilted word tile of the logo, with a thick bottom edge.
class _LogoTile extends StatelessWidget {
  const _LogoTile({
    required this.text,
    required this.width,
    required this.height,
    required this.fill,
    required this.edge,
    required this.ink,
    required this.angle,
    required this.fontSize,
    this.yShift = 0,
  });

  final String text;
  final double width;
  final double height;
  final Color fill;
  final Color edge;
  final Color ink;
  final double angle;
  final double fontSize;
  final double yShift;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, yShift),
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(height * 0.14),
            boxShadow: [
              BoxShadow(color: edge, offset: Offset(0, height * 0.07)),
              BoxShadow(
                color: const Color(0x330B3C5D),
                blurRadius: 14,
                offset: Offset(0, height * 0.16),
              ),
            ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: ink,
                    fontFamily: 'Noto Sans Khmer',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pale yellow / blue / peach letter bubbles floating at the screen edges,
/// the same ones used on the splash and home screens.
class _Bubbles extends CustomPainter {
  _Bubbles(this.t);

  final double t;

  // (letter, x, y fractions, diameter, fill, phase)
  static const _items = <(String, double, double, double, Color, double)>[
    ('ក', 0.07, 0.09, 64, Color(0xFFF7E3A1), 0.0),
    ('ខ', 0.90, 0.06, 46, Color(0xFFFFFFFF), 0.3),
    ('ង', 0.93, 0.36, 60, Color(0xFFF8DCCB), 0.6),
    ('ច', 0.05, 0.42, 48, Color(0xFFFFFFFF), 0.85),
    ('ម', 0.10, 0.86, 58, Color(0xFFF7E3A1), 0.45),
    ('ស', 0.90, 0.88, 52, Color(0xFFFFFFFF), 0.15),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (letter, x, y, d, fill, phase) in _items) {
      final bob = math.sin((t + phase) * 2 * math.pi) * 8;
      final c = Offset(size.width * x, size.height * y + bob);
      canvas.drawCircle(
        c.translate(0, 3),
        d / 2,
        Paint()..color = const Color(0x1A0B3C5D),
      );
      canvas.drawCircle(c, d / 2, Paint()..color = fill.withValues(alpha: 0.9));
      final tp = TextPainter(
        text: TextSpan(
          text: letter,
          style: TextStyle(
            fontSize: d * 0.5,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink.withValues(alpha: 0.55),
            fontFamily: 'Noto Sans Khmer',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_Bubbles old) => old.t != t;
}
