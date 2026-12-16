import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';
import '../../../progress/presentation/widgets/star_rating.dart';
import '../../domain/home_level.dart';

/// Every level as a swipeable row of cards: cleared, up next, or locked.
/// When the current level would be off screen the row scrolls to it, and it
/// glides along when the player moves on to a new level.
class LevelJourney extends StatefulWidget {
  const LevelJourney({
    super.key,
    required this.levels,
    required this.currentIndex,
    required this.onTap,
    this.sidePadding = 20,
  });

  final List<HomeLevel> levels;

  /// The level marked as "up next", if any.
  final int? currentIndex;
  final ValueChanged<HomeLevel> onTap;

  /// Space before the first card and after the last. On a wide window the row
  /// runs the full width while its first card lines up with the page content.
  final double sidePadding;

  @override
  State<LevelJourney> createState() => _LevelJourneyState();
}

class _LevelJourneyState extends State<LevelJourney> {
  static const double _cardWidth = 150;
  static const double _gap = 12;
  static const double _step = _cardWidth + _gap;

  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    // Whether the current level fits on screen is only known after layout.
    // The row is still fading in then, so the jump is not seen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.jumpTo(_targetFor(widget.currentIndex));
    });
  }

  @override
  void didUpdateWidget(LevelJourney oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final target = _targetFor(widget.currentIndex);
      if ((target - _controller.position.pixels).abs() < 1) return;
      _controller.animateTo(
        target,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// Where the row should be for the current level to be in view: where it
  /// already is when the card fits, otherwise with the card before it at the
  /// left edge, so the player also sees where they came from.
  double _targetFor(int? index) {
    final position = _controller.position;
    final pixels = position.pixels;
    if (index == null) return pixels;
    final cardLeft = widget.sidePadding + index * _step;
    final cardRight = cardLeft + _cardWidth;
    if (cardLeft >= pixels &&
        cardRight <= pixels + position.viewportDimension) {
      return pixels;
    }
    final target = index <= 1 ? 0.0 : (index - 1) * _step;
    return target.clamp(position.minScrollExtent, position.maxScrollExtent);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final levels = widget.levels;
    final side = widget.sidePadding;

    return SizedBox(
      height: 196,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(side, 6, side, 16),
        itemCount: levels.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, i) {
          final level = levels[i];
          return _JourneyCard(
            level: level,
            isCurrent: level.index == widget.currentIndex,
            onTap: () => widget.onTap(level),
          );
        },
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.level,
    required this.isCurrent,
    required this.onTap,
  });

  final HomeLevel level;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = !level.isUnlocked;
    final style = DifficultyStyle.of(level.level.difficulty);
    final name = level.name;
    final khmer = name.khmer;
    final radius = BorderRadius.circular(20);

    return Semantics(
      button: true,
      label: locked
          ? 'Level ${level.number}, ${name.english}, locked'
          : 'Level ${level.number}, ${name.english}',
      onTap: onTap,
      excludeSemantics: true,
      child: Opacity(
        opacity: locked ? 0.62 : 1,
        child: SizedBox(
          width: _LevelJourneyState._cardWidth,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Ink(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: locked ? const Color(0xFFF0F2F7) : AppTheme.surface,
                  borderRadius: radius,
                  border: Border.all(
                    color: isCurrent
                        ? AppTheme.primary
                        : locked
                        ? AppTheme.border
                        : Colors.transparent,
                    width: isCurrent ? 2 : 1,
                  ),
                  boxShadow: locked
                      ? null
                      : softShadow(opacity: 0.07, blur: 18, y: 8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _NumberBadge(level: level, isCurrent: isCurrent),
                        const Spacer(),
                        _DifficultyTag(
                          color: style.color,
                          label: level.level.difficulty,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      name.english,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(
                        14,
                        weight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    if (khmer != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        khmer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: khmerText(
                          12,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const Spacer(),
                    _Footer(level: level, isCurrent: isCurrent),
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

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.level, required this.isCurrent});

  final HomeLevel level;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Widget child;
    if (level.isCompleted) {
      background = AppTheme.success;
      child = const Icon(Icons.check_rounded, size: 19, color: Colors.white);
    } else if (!level.isUnlocked) {
      background = AppTheme.border;
      child = const Icon(
        Icons.lock_rounded,
        size: 16,
        color: AppTheme.textSecondary,
      );
    } else {
      background = isCurrent ? AppTheme.primary : AppTheme.primaryLight;
      child = Text(
        '${level.number}',
        style: khmerText(
          14,
          weight: FontWeight.w800,
          color: isCurrent ? Colors.white : AppTheme.primary,
        ),
      );
    }

    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: child,
    );
  }
}

class _DifficultyTag extends StatelessWidget {
  const _DifficultyTag({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: khmerText(11, weight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.level, required this.isCurrent});

  final HomeLevel level;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    if (!level.isUnlocked) {
      return Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 14,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            'Locked',
            style: khmerText(
              12,
              weight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      );
    }

    if (level.hasPlayed) {
      return Row(
        children: [
          StarRating(stars: level.stars, size: 16, spacing: 1),
          const Spacer(),
          Text(
            formatNumber(level.bestScore),
            style: khmerText(
              12,
              weight: FontWeight.w800,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      );
    }

    final foreground = isCurrent ? Colors.white : AppTheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      decoration: BoxDecoration(
        color: isCurrent ? AppTheme.primary : AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.play_arrow_rounded, size: 16, color: foreground),
          const SizedBox(width: 2),
          Text(
            'Play',
            style: khmerText(12, weight: FontWeight.w800, color: foreground),
          ),
        ],
      ),
    );
  }
}
