import 'package:flutter/material.dart';

import '../../../progress/presentation/widgets/progress_styles.dart';
import '../../domain/home_level.dart';

/// The big, colourful card for the level to play next. The whole card (and its
/// round Play button) starts the level.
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
    final style = DifficultyStyle.of(level.level.difficulty);
    final name = level.name;
    final khmer = name.khmer;
    final glow = style.gradient.colors.last;
    final radius = BorderRadius.circular(26);

    return Semantics(
      button: true,
      label: 'Play level ${level.number}, ${name.english}',
      onTap: onPlay,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: softShadow(color: glow, opacity: 0.35, blur: 24, y: 12),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Material(
            type: MaterialType.transparency,
            child: Ink(
              decoration: BoxDecoration(gradient: style.gradient),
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
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                    if (khmer != null)
                      Positioned(
                        right: 16,
                        bottom: -20,
                        child: ExcludeSemantics(
                          child: Text(
                            khmer,
                            maxLines: 1,
                            style: khmerText(
                              60,
                              weight: FontWeight.w800,
                              color: Colors.white.withValues(alpha: 0.10),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _Tag('$label · LEVEL ${level.number}'),
                                    const SizedBox(height: 12),
                                    Text(
                                      name.english,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: khmerText(
                                        22,
                                        weight: FontWeight.w800,
                                        color: Colors.white,
                                        height: 1.2,
                                      ),
                                    ),
                                    if (khmer != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        khmer,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: khmerText(
                                          16,
                                          weight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              _PlayButton(color: glow),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Full width, so the chips stay on one line.
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _InfoChip(
                                icon: Icons.bolt_rounded,
                                label: level.level.difficulty,
                              ),
                              _InfoChip(
                                icon: Icons.grid_view_rounded,
                                label: '${level.level.pieceCount} tiles',
                              ),
                              _InfoChip(
                                icon: Icons.timer_outlined,
                                label: formatDuration(
                                  level.level.timeLimitSeconds,
                                ),
                              ),
                              if (level.hasPlayed)
                                _InfoChip(
                                  icon: Icons.star_rounded,
                                  label:
                                      'Best ${formatNumber(level.bestScore)}',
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
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: khmerText(
          11,
          weight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: khmerText(12, weight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.25),
      ),
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(Icons.play_arrow_rounded, size: 36, color: color),
      ),
    );
  }
}
