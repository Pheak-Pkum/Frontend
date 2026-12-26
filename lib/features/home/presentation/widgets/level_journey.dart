import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bilingual_text.dart';
import '../../../progress/presentation/widgets/motion.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';
import '../../../progress/presentation/widgets/star_rating.dart';
import '../../domain/home_level.dart';
import '../home_text.dart';
import 'category_icons.dart';
import 'effects.dart';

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
  static const double _cardWidth = 158;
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
      height: 250,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(side, 6, side, 16),
        itemCount: levels.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, i) {
          final level = levels[i];
          // Cards arrive one after another, the first few at least.
          return FadeSlideIn(
            delay: Duration(milliseconds: 70 * (i < 6 ? i : 6)),
            offset: 14,
            child: _JourneyCard(
              level: level,
              isCurrent: level.index == widget.currentIndex,
              onTap: () => widget.onTap(level),
            ),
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
    final khmer = HomeText.category(name.english, name.khmer);
    final radius = BorderRadius.circular(20);
    // Soft, slightly greyed tints of the difficulty colour: never glaring.
    final tint = style.color;
    final muted = Color.lerp(tint, const Color(0xFF7A8794), 0.35)!;

    Widget card = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: locked
                ? const Color(0xFFF0F2F7)
                : Color.lerp(tint, Colors.white, 0.94),
            borderRadius: radius,
            border: Border.all(
              color: isCurrent
                  ? Color.lerp(tint, Colors.white, 0.45)!
                  : locked
                  ? AppTheme.border
                  : Color.lerp(tint, Colors.white, 0.75)!,
              width: 2,
            ),
            boxShadow: locked
                ? null
                : [
                    BoxShadow(
                      color: Color.lerp(tint, Colors.white, 0.65)!,
                      offset: const Offset(0, 5),
                    ),
                    ...softShadow(opacity: 0.06, blur: 16, y: 10),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryIcon(
                    english: name.english,
                    size: 42,
                    background: locked
                        ? AppTheme.border
                        : Color.lerp(tint, Colors.white, 0.85)!,
                    color: locked ? AppTheme.textSecondary : muted,
                  ),
                  const Spacer(),
                  _StateBadge(level: level, isCurrent: isCurrent),
                ],
              ),
              const SizedBox(height: 10),
              if (khmer == null)
                Text(
                  name.english,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: khmerText(14, weight: FontWeight.w800, height: 1.3),
                )
              else
                BilingualText(
                  khmer: khmer,
                  english: name.english,
                  khmerSize: 15,
                  englishSize: 12,
                  englishColor: AppTheme.textSecondary,
                  khmerMaxLines: 2,
                  englishMaxLines: 1,
                ),
              const SizedBox(height: 6),
              _DifficultyTag(
                color: locked ? AppTheme.textSecondary : muted,
                khmer: HomeText.difficulty(level.level.difficulty),
                english: level.level.difficulty,
              ),
              const Spacer(),
              _Footer(level: level, isCurrent: isCurrent),
            ],
          ),
        ),
      ),
    );

    // The level to play next glows softly.
    if (isCurrent) {
      card = PulseGlow(
        color: Color.lerp(tint, Colors.white, 0.4)!,
        borderRadius: radius,
        blur: 20,
        child: card,
      );
    }

    return Semantics(
      button: true,
      label: locked
          ? 'Level ${level.number}, ${name.english}, locked'
          : 'Level ${level.number}, ${name.english}',
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        // A locked card barely reacts: it cannot be played yet.
        pressedScale: locked ? 0.99 : 0.96,
        hoverScale: locked ? 1.0 : 1.03,
        child: Opacity(
          opacity: locked ? 0.7 : 1,
          child: SizedBox(width: _LevelJourneyState._cardWidth, child: card),
        ),
      ),
    );
  }
}

/// Cleared (tick), up next / open (its number) or locked (padlock).
class _StateBadge extends StatelessWidget {
  const _StateBadge({required this.level, required this.isCurrent});

  final HomeLevel level;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Widget child;
    if (level.isCompleted) {
      background = const Color.fromARGB(255, 182, 239, 190);
      child = const Icon(Icons.check_rounded, size: 18, color: Colors.white);
    } else if (!level.isUnlocked) {
      background = AppTheme.border;
      child = const Icon(
        Icons.lock_rounded,
        size: 15,
        color: AppTheme.textSecondary,
      );
    } else {
      background = isCurrent
          ? Color.lerp(AppTheme.primary, Colors.white, 0.2)!
          : AppTheme.primaryLight;
      child = Text(
        '${level.number}',
        style: khmerText(
          13,
          weight: FontWeight.w800,
          color: isCurrent ? Colors.white : AppTheme.primary,
        ),
      );
    }

    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: child,
    );
  }
}

class _DifficultyTag extends StatelessWidget {
  const _DifficultyTag({
    required this.color,
    required this.khmer,
    required this.english,
  });

  final Color color;
  final String khmer;
  final String english;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: BilingualText(
            showEnglish: false,
            khmer: khmer,
            english: english,
            khmerSize: 11,
            englishSize: 10,
            color: color,
            khmerWeight: FontWeight.w700,
            khmerMaxLines: 1,
            englishMaxLines: 1,
          ),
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
            size: 16,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(width: 5),
          const Flexible(
            child: BilingualText(
              showEnglish: false,
              khmer: HomeText.locked,
              english: 'Locked',
              khmerSize: 12,
              englishSize: 10.5,
              color: AppTheme.textSecondary,
              khmerWeight: FontWeight.w700,
              khmerMaxLines: 1,
              englishMaxLines: 1,
            ),
          ),
        ],
      );
    }

    // Real progress only: the stars and best score the player has earned.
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
      padding: const EdgeInsets.fromLTRB(8, 2, 14, 2),
      decoration: BoxDecoration(
        color: isCurrent ? AppTheme.primary : AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.play_arrow_rounded, size: 18, color: foreground),
          const SizedBox(width: 3),
          BilingualText(
            showEnglish: false,
            khmer: HomeText.play,
            english: 'Play',
            khmerSize: 12,
            englishSize: 10.5,
            color: foreground,
            khmerMaxLines: 1,
            englishMaxLines: 1,
          ),
        ],
      ),
    );
  }
}
