import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../progress/presentation/widgets/motion.dart';

/// One word tile in the game's chunky style: a flat face with a darker bottom
/// edge, holding a Khmer word or its English meaning.
class WordTile extends StatelessWidget {
  const WordTile({
    super.key,
    required this.text,
    required this.fill,
    required this.edge,
    required this.ink,
    this.fontSize = 18,
    this.minWidth = 78,
  });

  final String text;
  final Color fill;
  final Color edge;
  final Color ink;
  final double fontSize;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: minWidth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(13),
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
      ),
      child: Text(
        text,
        maxLines: 1,
        style: AppTheme.kText(
          size: fontSize,
          weight: FontWeight.w800,
          color: ink,
        ).copyWith(height: 1.55),
      ),
    );
  }
}

/// A Khmer word and its English meaning as two tiles that bob gently and now
/// and then "match": the link between them lights up and a tick appears.
/// Decorative, so it is hidden from screen readers.
class WordMatchPair extends StatefulWidget {
  const WordMatchPair({super.key, required this.khmer, required this.english});

  final String khmer;
  final String english;

  @override
  State<WordMatchPair> createState() => _WordMatchPairState();
}

class _WordMatchPairState extends State<WordMatchPair>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _controller.stop();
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
    final still = reducedMotion(context);

    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final bob = still ? 0.0 : math.sin(t * 2 * math.pi) * 4;
          // 0 most of the time, rising to 1 once per loop.
          final match = still
              ? 1.0
              : math.max(0.0, math.sin((t - 0.3) * 2 * math.pi)).toDouble();

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: Offset(0, bob),
                child: Transform.rotate(
                  angle: -0.05,
                  child: WordTile(
                    text: widget.khmer,
                    fill: Colors.white,
                    edge: const Color(0xFFBFD9EC),
                    ink: AppTheme.primary,
                    fontSize: 17,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.link_rounded,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.5 + 0.5 * match),
                    ),
                    Positioned(
                      left: 24,
                      child: Opacity(
                        opacity: match,
                        child: const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: Color(0xFFFFD66B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: Offset(0, -bob * 0.7),
                child: Transform.rotate(
                  angle: 0.04,
                  child: WordTile(
                    text: widget.english,
                    fill: AppTheme.accentYellow,
                    edge: AppTheme.accentYellowDark,
                    ink: AppTheme.ink,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
