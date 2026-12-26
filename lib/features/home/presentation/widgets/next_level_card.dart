import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bilingual_text.dart';
import '../../../progress/presentation/widgets/motion.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';
import '../../domain/home_level.dart';
import '../home_text.dart';
import 'category_icons.dart';
import 'effects.dart';

/// The big, colourful card for the level to play next. The whole card (and its
/// pulsing Play button) starts the level. Green for an easy level, and the
/// matching colours for medium and hard.
class NextLevelCard extends StatelessWidget {
  const NextLevelCard({
    super.key,
    required this.level,
    required this.label,
    required this.onPlay,
  });

  final HomeLevel level;

  /// "UP NEXT", "START" or "REPLAY".
  final String label;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final name = level.name;
    final khmer = HomeText.category(name.english, name.khmer);
    // One calm blue for every difficulty (the difficulty chip says which).
    final base = AppTheme.primary;
    final glow = base;
    final pale1 = Color.lerp(base, Colors.white, 0.92)!;
    final pale2 = Color.lerp(base, Colors.white, 0.82)!;
    final radius = BorderRadius.circular(28);

    return Pressable(
      pressedScale: 0.98,
      hoverScale: 1.01,
      child: Semantics(
        button: true,
        label: 'Play level ${level.number}, ${name.english}',
        onTap: onPlay,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Color.lerp(base, Colors.white, 0.62)!,
                offset: const Offset(0, 6),
              ),
              ...softShadow(color: glow, opacity: 0.12, blur: 26, y: 14),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              type: MaterialType.transparency,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [pale1, pale2],
                  ),
                ),
                child: InkWell(
                  onTap: onPlay,
                  child: Stack(
                    children: [
                      Positioned(
                        top: -54,
                        right: -44,
                        child: Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                      const Positioned.fill(child: _FloatingLetters()),
                      if (khmer != null)
                        Positioned(
                          right: 16,
                          bottom: -20,
                          child: ExcludeSemantics(
                            child: Text(
                              khmer.split(' ').first,
                              maxLines: 1,
                              style: khmerText(
                                60,
                                weight: FontWeight.w800,
                                color: base.withValues(alpha: 0.14),
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 18, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      FadeSlideIn(
                                        offset: 10,
                                        child: _Tag(
                                          color: Color.lerp(
                                            base,
                                            Colors.white,
                                            0.82,
                                          )!,
                                          textColor: AppTheme.darker(base),
                                          khmer:
                                              '${HomeText.tag(label)} · ${HomeText.level} ${level.number}',
                                          english:
                                              '$label · LEVEL ${level.number}',
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      FadeSlideIn(
                                        delay: const Duration(milliseconds: 80),
                                        offset: 10,
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                                right: 10,
                                              ),
                                              child: CategoryIcon(
                                                english: name.english,
                                                size: 40,
                                                background: Colors.white,
                                                color: base,
                                              ),
                                            ),
                                            Expanded(
                                              child: khmer == null
                                                  ? Text(
                                                      name.english,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: khmerText(
                                                        22,
                                                        weight: FontWeight.w800,
                                                        color: AppTheme.ink,
                                                        height: 1.3,
                                                      ),
                                                    )
                                                  : BilingualText(
                                                      khmer: khmer,
                                                      english: name.english,
                                                      khmerSize: 22,
                                                      englishSize: 16,
                                                      color: AppTheme.ink,
                                                      englishColor: AppTheme
                                                          .textSecondary,
                                                      englishWeight:
                                                          FontWeight.w600,
                                                    ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                _PlayButton(
                                  color: Color.lerp(base, Colors.white, 0.55)!,
                                  icon: base,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // Full width, so the chips stay on one line.
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final (i, chip) in _chips(base).indexed)
                                  FadeSlideIn(
                                    delay: Duration(milliseconds: 200 + 80 * i),
                                    offset: 8,
                                    child: chip,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _chips(Color accent) {
    final seconds = level.level.timeLimitSeconds;
    return [
      _InfoChip(
        accent: accent,
        icon: Icons.bolt_rounded,
        khmer: HomeText.difficulty(level.level.difficulty),
        english: level.level.difficulty,
      ),
      _InfoChip(
        accent: accent,
        icon: Icons.grid_view_rounded,
        khmer: '${level.level.pieceCount} ${HomeText.tiles}',
        english: '${level.level.pieceCount} tiles',
      ),
      _InfoChip(
        accent: accent,
        icon: Icons.timer_outlined,
        khmer: '${formatDuration(seconds)} ${HomeText.minutes}',
        english: formatDuration(seconds),
      ),
      if (level.hasPlayed)
        _InfoChip(
          accent: accent,
          icon: Icons.star_rounded,
          khmer: HomeText.best,
          english: 'Best ${formatNumber(level.bestScore)}',
        ),
    ];
  }
}

/// A few Khmer letters drifting slowly behind the card's content.
class _FloatingLetters extends StatefulWidget {
  const _FloatingLetters();

  @override
  State<_FloatingLetters> createState() => _FloatingLettersState();
}

class _FloatingLettersState extends State<_FloatingLetters>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
    value: 0.2,
  );

  static const List<(String, double, double, double)> _letters = [
    ('ក', 0.55, -0.7, 0.0),
    ('ម', -0.1, 0.9, 0.4),
    ('ស', 0.95, 0.15, 0.75),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0.2;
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
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value * 2 * math.pi;
            return Stack(
              children: [
                for (final (char, x, y, phase) in _letters)
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment(x, y),
                      child: Transform.translate(
                        offset: Offset(
                          5 * math.sin(t + phase * 6),
                          7 * math.cos(t + phase * 5),
                        ),
                        child: Text(
                          char,
                          style: khmerText(
                            34,
                            weight: FontWeight.w800,
                            color: AppTheme.ink.withValues(alpha: 0.07),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.khmer,
    required this.english,
    required this.color,
    required this.textColor,
  });

  final Color textColor;
  final Color color;
  final String khmer;
  final String english;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: BilingualText(
        showEnglish: false,
        khmer: khmer,
        english: english,
        khmerSize: 12,
        englishSize: 10,
        color: textColor,
        khmerMaxLines: 1,
        englishMaxLines: 1,
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.accent,
    required this.icon,
    required this.khmer,
    required this.english,
  });

  final Color accent;
  final IconData icon;
  final String khmer;
  final String english;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: accent),
          const SizedBox(width: 6),
          BilingualText(
            showEnglish: false,
            khmer: khmer,
            english: english,
            khmerSize: 12,
            englishSize: 10.5,
            color: AppTheme.ink,
            englishColor: AppTheme.textSecondary,
            khmerMaxLines: 1,
            englishMaxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// The round Play button, breathing with a soft glow.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.color, required this.icon});

  final Color color;
  final Color icon;

  @override
  Widget build(BuildContext context) {
    return PulseGlow(
      color: color,
      shape: BoxShape.circle,
      blur: 26,
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.35),
        ),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color.lerp(color, Colors.black, 0.12)!,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(Icons.play_arrow_rounded, size: 36, color: icon),
        ),
      ),
    );
  }
}
