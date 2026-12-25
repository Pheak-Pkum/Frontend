import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../features/levels/domain/game_level.dart';

/// What a [GamePopup] says and how it is colored.
class GamePopupData {
  /// Two tiles spelled a word of this level.
  GamePopupData.match(WordEntry word, {required int this.points})
    : ribbon = 'ត្រឹមត្រូវ!', // "Correct!"
      color = AppTheme.success,
      edge = AppTheme.successDark,
      title = word.word,
      subtitle = word.romanization,
      message = word.meaningEn,
      wrongPair = null;

  /// The last matched word again, from the speaker button.
  GamePopupData.lastWord(WordEntry word)
    : ribbon = 'ពាក្យចុងក្រោយ', // "Last word"
      color = AppTheme.primary,
      edge = AppTheme.primaryDark,
      title = word.word,
      subtitle = word.romanization,
      message = word.meaningEn,
      points = null,
      wrongPair = null;

  /// A real Khmer word that does not belong to this level.
  const GamePopupData.notInLevel(String word)
    : ribbon = 'មិនមាននៅវគ្គនេះ', // "Not in this level"
      color = AppTheme.accentOrange,
      edge = AppTheme.accentOrangeDark,
      title = word,
      subtitle = null,
      message = 'A real Khmer word, but not in this level (0 pts)',
      points = null,
      wrongPair = null;

  /// No word can be made from the tiles left. Adding rows only copies those
  /// tiles, so the way out is to undo.
  const GamePopupData.noMatches()
    : ribbon = 'អស់គូហើយ!', // "No more pairs!"
      color = AppTheme.accentOrange,
      edge = AppTheme.accentOrangeDark,
      title = null,
      subtitle = null,
      message = 'No words left — tap Undo!',
      points = null,
      wrongPair = null;

  /// Two tiles that do not make a word, which cost the player a life.
  GamePopupData.wrong(WrongPair pair)
    : ribbon = 'មិនត្រឹមត្រូវ!', // "Incorrect!"
      color = AppTheme.error,
      edge = AppTheme.darker(AppTheme.error),
      title = null,
      subtitle = null,
      message = 'Not a word — try again!',
      points = null,
      wrongPair = pair;

  final String ribbon;
  final Color color;
  final Color edge;
  final String? title;
  final String? subtitle;
  final String message;

  /// Points won. Only a popup with points gets confetti.
  final int? points;

  /// The tiles that did not match. Only a popup with these shakes.
  final WrongPair? wrongPair;
}

/// The two tiles of a wrong move and the lives left after it.
class WrongPair {
  const WrongPair({
    required this.first,
    required this.second,
    required this.livesLeft,
    required this.maxLives,
  });

  final String first;
  final String second;
  final int livesLeft;
  final int maxLives;
}

/// A game message shown over the board: a card bounces in, stays long enough
/// to read, then floats away. It never blocks taps, so the player can keep
/// playing underneath.
///
/// Give each message a new [key] so the animation starts again.
class GamePopup extends StatefulWidget {
  const GamePopup({super.key, required this.data, required this.onDone});

  final GamePopupData data;

  /// Called once when the popup has finished and can be removed.
  final VoidCallback onDone;

  @override
  State<GamePopup> createState() => _GamePopupState();
}

class _GamePopupState extends State<GamePopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
    // Keep the reading time even when the system turns animations off.
    animationBehavior: AnimationBehavior.preserve,
  );

  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.28, curve: Curves.elasticOut),
  ).drive(Tween(begin: 0.4, end: 1));
  late final Animation<double> _fadeIn = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.07),
  );
  late final Animation<double> _leave = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.86, 1, curve: Curves.easeIn),
  );
  late final Animation<double> _burst = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.03, 0.5, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _shake = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.08, 0.36),
  );
  late final Animation<double> _heartBreak = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.26, 0.5),
  );

  /// Side to side a few times, smaller each time.
  double get _shakeOffset =>
      sin(_shake.value * pi * 7) * 14 * (1 - _shake.value);

  @override
  void initState() {
    super.initState();
    _controller
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final confetti = widget.data.points != null && !reduceMotion;
    final shake = widget.data.wrongPair != null && !reduceMotion;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        child: _card(reduceMotion),
        builder: (context, card) => Opacity(
          opacity: _fadeIn.value * (1 - _leave.value),
          child: Transform.translate(
            offset: Offset(
              shake ? _shakeOffset : 0,
              reduceMotion ? 0 : -40 * _leave.value,
            ),
            child: CustomPaint(
              painter: confetti ? _ConfettiPainter(_burst.value) : null,
              child: Transform.scale(
                scale: reduceMotion ? 1 : _scale.value,
                child: card,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(bool reduceMotion) {
    final data = widget.data;
    final title = data.title;
    final subtitle = data.subtitle;
    final points = data.points;
    final wrongPair = data.wrongPair;
    // The winning card is gold; the others match their ribbon.
    final border = points != null ? AppTheme.accentYellow : data.color;
    final borderEdge = points != null ? AppTheme.accentYellowDark : data.edge;
    return Semantics(
      liveRegion: true,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: 280,
            margin: const EdgeInsets.only(top: 20),
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: border, width: 4),
              boxShadow: [
                BoxShadow(color: borderEdge, offset: const Offset(0, 6)),
                const BoxShadow(
                  color: Color(0x400B3C5D),
                  blurRadius: 28,
                  offset: Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (wrongPair != null) ...[
                  _pair(wrongPair),
                  const SizedBox(height: 14),
                ],
                if (title != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      style: AppTheme.kText(
                        size: 44,
                        weight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: AppTheme.kText(
                      size: 15,
                      weight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  data.message,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.kText(
                    size: subtitle != null ? 18 : 16,
                    weight: FontWeight.w700,
                  ),
                ),
                if (wrongPair != null) ...[
                  const SizedBox(height: 10),
                  _lives(wrongPair, reduceMotion),
                ],
                if (points != null) ...[
                  const SizedBox(height: 12),
                  _points(points),
                ],
              ],
            ),
          ),
          _ribbon(),
        ],
      ),
    );
  }

  Widget _ribbon() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(
        color: widget.data.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: widget.data.edge, offset: const Offset(0, 4)),
        ],
      ),
      child: Text(
        widget.data.ribbon,
        style: AppTheme.kText(
          size: 17,
          weight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  /// The two tiles with a cross between them.
  Widget _pair(WrongPair pair) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _pairTile(pair.first, -0.08),
        Container(
          width: 34,
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            color: AppTheme.error,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.close_rounded, size: 24, color: Colors.white),
        ),
        _pairTile(pair.second, 0.08),
      ],
    );
  }

  Widget _pairTile(String label, double angle) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 68,
        height: 68,
        padding: const EdgeInsets.all(6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.errorLight,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0xFFF5B5B5), offset: Offset(0, 4)),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: AppTheme.kText(
              size: 30,
              weight: FontWeight.w800,
              color: AppTheme.error,
            ),
          ),
        ),
      ),
    );
  }

  /// The hearts, with the one just lost swelling and then breaking.
  Widget _lives(WrongPair pair, bool reduceMotion) {
    return Semantics(
      label: '${pair.livesLeft} of ${pair.maxLives} lives left',
      child: AnimatedBuilder(
        animation: _heartBreak,
        builder: (context, _) {
          final t = reduceMotion ? 1.0 : _heartBreak.value;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < pair.maxLives; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Transform.scale(
                    scale: i == pair.livesLeft ? 1 + 0.5 * sin(t * pi) : 1,
                    child: _heart(
                      alive: i < pair.livesLeft,
                      justLost: i == pair.livesLeft,
                      broken: t >= 0.5,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _heart({
    required bool alive,
    required bool justLost,
    required bool broken,
  }) {
    if (alive || (justLost && !broken)) {
      return const Icon(
        Icons.favorite_rounded,
        size: 30,
        color: Colors.redAccent,
      );
    }
    return Icon(
      justLost ? Icons.heart_broken_rounded : Icons.favorite_border_rounded,
      size: 30,
      color: Colors.grey.shade400,
    );
  }

  Widget _points(int points) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.accentYellow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 20, color: AppTheme.ink),
          const SizedBox(width: 4),
          Text(
            '+$points',
            style: AppTheme.kText(size: 17, weight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// Colored dots and chips flying out from behind the card.
class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.progress);

  /// 0 = still behind the card, 1 = fully spread and faded out.
  final double progress;

  static const int _pieces = 28;
  static const List<Color> _colors = [
    AppTheme.accentYellow,
    AppTheme.accentOrange,
    AppTheme.secondary,
    AppTheme.success,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = size.center(Offset.zero);
    // Fully visible for the first half of the flight, then fades out.
    final alpha = ((1 - progress) * 2).clamp(0.0, 1.0);

    for (var i = 0; i < _pieces; i++) {
      final angle = 2 * pi * i / _pieces;
      final reach = 0.8 + 0.12 * (i % 4);
      final position =
          center +
          Offset(
            cos(angle) * size.width * reach * progress,
            sin(angle) * size.height * reach * progress + 30 * progress,
          );
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: alpha);

      if (i.isEven) {
        canvas.drawCircle(position, 5, paint);
      } else {
        canvas
          ..save()
          ..translate(position.dx, position.dy)
          ..rotate(angle + progress * 6)
          ..drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: 14, height: 7),
              const Radius.circular(2),
            ),
            paint,
          )
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
