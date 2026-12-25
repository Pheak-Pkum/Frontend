import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Asks a player who just lost whether to pay points and keep playing.
/// Resolves to true to continue. Nothing is saved while it is open.
Future<bool> showContinueDialog(
  BuildContext context, {
  required bool outOfLives,
  required int extraSeconds,
  required int cost,
  required int score,
}) async {
  final choice = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0x990A1A2F),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) => ContinueDialog(
      outOfLives: outOfLives,
      extraSeconds: extraSeconds,
      cost: cost,
      score: score,
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );
  return choice ?? false;
}

/// The "keep playing?" popup: a clean card that says what happened, what
/// continuing costs and what the player gets, over the blurred game.
class ContinueDialog extends StatefulWidget {
  const ContinueDialog({
    super.key,
    required this.outOfLives,
    required this.extraSeconds,
    required this.cost,
    required this.score,
  });

  /// True gives a heart back; false means the time ran out instead.
  final bool outOfLives;

  /// Seconds the player gets, or 0 when there is enough time left.
  final int extraSeconds;

  /// Points paid to continue.
  final int cost;

  /// The points in this game so far; the cost is taken from them.
  final int score;

  @override
  State<ContinueDialog> createState() => _ContinueDialogState();
}

class _ContinueDialogState extends State<ContinueDialog>
    with SingleTickerProviderStateMixin {
  /// The card's width; on a smaller screen the whole card shrinks to fit.
  static const double _width = 340;

  static const int _millis = 1200;

  /// Plays the entrance once: the card settles, the badge pops in with its
  /// halo and sparkles, then the heart cracks (or the clock rings).
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _millis),
  )..forward();

  _Look get _look => widget.outOfLives ? _Look.lives : _Look.time;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: false,
      child: Material(
        type: MaterialType.transparency,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Blurs the game behind, so only the card catches the eye.
              BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: const SizedBox.expand(),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  // On a small screen the whole card shrinks, so the buttons
                  // are never pushed off the bottom.
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: _width,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) => _card(
                            _Clock(
                              _controller.value * _millis / 1000,
                              still: still,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(_Clock c) {
    return Transform.scale(
      scale: 0.94 + 0.06 * c.step(0, 0.3, Curves.easeOutCubic),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          // A wash of color at the top, behind the badge.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: const Alignment(0, -0.25),
            colors: [_look.wash, Colors.white],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 32,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _badge(c)),
              const SizedBox(height: 12),
              _title(),
              const SizedBox(height: 14),
              _message(),
              const SizedBox(height: 16),
              _summary(),
              const SizedBox(height: 20),
              _continueButton(),
              const SizedBox(height: 10),
              _noButton(),
            ],
          ),
        ),
      ),
    );
  }

  /// The problem, as a white icon on a glossy disc inside a glowing halo
  /// with a few sparkles: a heart that cracks, or an alarm clock that rings.
  Widget _badge(_Clock c) {
    final look = _look;
    final halo = c.step(0.15, 0.6, Curves.easeOutCubic);
    return SizedBox.square(
      dimension: 100,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The halo spreads out from behind the disc, strongest near it.
          Container(
            width: 68 + 32 * halo,
            height: 68 + 32 * halo,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                stops: const [0.62, 1],
                colors: [
                  look.halo.withValues(alpha: 0.4 * halo),
                  look.halo.withValues(alpha: 0.15 * halo),
                ],
              ),
            ),
          ),
          CustomPaint(
            size: const Size.square(100),
            painter: _SparklePainter(
              grow: c.step(0.55, 0.95, Curves.easeOutBack),
              glow: look.dark,
            ),
          ),
          Transform.scale(
            scale: 0.5 + 0.5 * c.step(0.05, 0.45, Curves.easeOutBack),
            child: _disc(c),
          ),
        ],
      ),
    );
  }

  /// A glossy colored disc with a light, raised rim.
  Widget _disc(_Clock c) {
    final look = _look;
    return Container(
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [look.rimTop, look.rimBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: look.dark.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 1.1,
            colors: [look.light, look.dark],
          ),
        ),
        child: ClipOval(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // A soft light across the top of the disc.
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 28,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x40FFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ),
              _badgeIcon(c),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badgeIcon(_Clock c) {
    if (widget.outOfLives) {
      return CustomPaint(
        size: const Size(32, 28),
        painter: _BrokenHeartPainter(
          split: c.step(0.45, 0.85, Curves.easeOutBack),
        ),
      );
    }
    // The clock rings once, like an alarm.
    final ring = c.step(0.35, 1.2);
    final shake = c.still ? 0.0 : sin(ring * pi * 8) * 0.14 * (1 - ring);
    return Transform.rotate(
      angle: shake,
      child: const Icon(Icons.alarm_rounded, size: 32, color: Colors.white),
    );
  }

  Widget _title() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.outOfLives ? 'អស់បេះដូងហើយ!' : 'អស់ពេលហើយ!',
              style: AppTheme.kText(
                size: 24,
                weight: FontWeight.w800,
              ).copyWith(height: 1.3),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          widget.outOfLives ? 'Out of Lives!' : "Time's Up!",
          style: AppTheme.kText(
            size: 15,
            weight: FontWeight.w500,
            color: AppTheme.textSecondary,
          ).copyWith(height: 1.3),
        ),
      ],
    );
  }

  /// One plain sentence saying what the points are for.
  Widget _message() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'ប្រើ ${widget.cost} ពិន្ទុ ដើម្បីលេងបន្ត។',
          textAlign: TextAlign.center,
          style: AppTheme.kText(
            size: 15,
            weight: FontWeight.w600,
          ).copyWith(height: 1.5),
        ),
        Text(
          'Use ${widget.cost} points to keep playing.',
          textAlign: TextAlign.center,
          style: AppTheme.kText(
            size: 13.5,
            color: AppTheme.textSecondary,
          ).copyWith(height: 1.35),
        ),
      ],
    );
  }

  /// A short table of what changes when the player continues.
  Widget _summary() {
    final rows = [
      if (widget.outOfLives)
        _SummaryRow(
          icon: Icons.favorite_rounded,
          color: const Color(0xFFE0245E),
          tint: const Color(0xFFFFE6EC),
          ring: const Color(0xFFFFC7D4),
          khmer: 'បេះដូង',
          english: 'Heart',
          value: _gain('+1'),
        ),
      if (widget.extraSeconds > 0)
        _SummaryRow(
          icon: Icons.timer_rounded,
          color: const Color(0xFFF2631F),
          tint: const Color(0xFFFFEEDD),
          ring: const Color(0xFFFFD2AC),
          khmer: 'វិនាទី',
          english: 'Seconds',
          value: _gain('+${widget.extraSeconds}'),
        ),
      _SummaryRow(
        icon: Icons.star_rounded,
        color: AppTheme.accentYellowDark,
        tint: const Color(0xFFFFF6D6),
        ring: const Color(0xFFFFE48F),
        khmer: 'ពិន្ទុរបស់អ្នក',
        english: 'Your score',
        value: _scoreChange(),
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppTheme.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppTheme.border),
            row,
          ],
        ],
      ),
    );
  }

  /// What the player gains, as a green pill: "+1".
  Widget _gain(String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF57D672), Color(0xFF2DB04C)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x402DB04C),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        amount,
        style: AppTheme.kText(
          size: 15,
          weight: FontWeight.w800,
          color: Colors.white,
        ).copyWith(height: 1.5),
      ),
    );
  }

  /// The score now, and after paying.
  Widget _scoreChange() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${widget.score}',
          style: AppTheme.kText(
            size: 15,
            weight: FontWeight.w700,
            color: AppTheme.navInactive,
          ).copyWith(height: 1.2),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 16,
            color: AppTheme.navInactive,
          ),
        ),
        Text(
          '${widget.score - widget.cost}',
          style: AppTheme.kText(
            size: 20,
            weight: FontWeight.w800,
          ).copyWith(height: 1.2),
        ),
      ],
    );
  }

  Widget _continueButton() {
    return _PrimaryButton(
      onTap: () => Navigator.of(context).pop(true),
      semanticLabel: 'Continue for ${widget.cost} points',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.play_arrow_rounded, size: 26, color: Colors.white),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'លេងបន្ត',
                style: AppTheme.kText(
                  size: 16,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ).copyWith(height: 1.25),
              ),
              Text(
                'Continue',
                style: AppTheme.kText(
                  size: 12,
                  weight: FontWeight.w600,
                  color: const Color(0xE6FFFFFF),
                ).copyWith(height: 1.1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _noButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120B3C5D),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: OutlinedButton(
        onPressed: () => Navigator.of(context).pop(false),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.ink,
          backgroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
          side: const BorderSide(color: AppTheme.border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ទេ អរគុណ',
                style: AppTheme.kText(
                  size: 15,
                  weight: FontWeight.w700,
                ).copyWith(height: 1.25),
              ),
              Text(
                'No, thanks',
                style: AppTheme.kText(
                  size: 12,
                  weight: FontWeight.w500,
                  color: AppTheme.textSecondary,
                ).copyWith(height: 1.1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where the entrance animation is.
class _Clock {
  const _Clock(this.time, {required this.still});

  /// Seconds since the popup opened.
  final double time;

  /// Reduced motion: everything rests in its final state.
  final bool still;

  /// Goes from 0 to 1 between two times, eased. Always 1 when [still].
  double step(double from, double to, [Curve curve = Curves.linear]) => still
      ? 1
      : curve.transform(((time - from) / (to - from)).clamp(0.0, 1.0));
}

/// The colors of one version of the popup.
class _Look {
  const _Look({
    required this.wash,
    required this.halo,
    required this.rimTop,
    required this.rimBottom,
    required this.light,
    required this.dark,
  });

  /// The color at the top of the card.
  final Color wash;

  /// The glow around the badge.
  final Color halo;

  /// The badge's light rim, brighter at the top.
  final Color rimTop;
  final Color rimBottom;

  /// The badge's disc, from its lit top-left to its darker edge.
  final Color light;
  final Color dark;

  static const lives = _Look(
    wash: Color(0xFFFFE9EF),
    halo: Color(0xFFFF6F8F),
    rimTop: Color(0xFFFFE3EA),
    rimBottom: Color(0xFFFF9DB3),
    light: Color(0xFFFF8FA8),
    dark: Color(0xFFE3245F),
  );

  static const time = _Look(
    wash: Color(0xFFFFF1E3),
    halo: Color(0xFFFFA05A),
    rimTop: Color(0xFFFFF0DC),
    rimBottom: Color(0xFFFFC48A),
    light: Color(0xFFFFC072),
    dark: Color(0xFFF25E1C),
  );
}

/// One line of the table: an icon in a ringed circle, its name in Khmer
/// above English, and the value on the right.
class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.color,
    required this.tint,
    required this.ring,
    required this.khmer,
    required this.english,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final Color tint;
  final Color ring;
  final String khmer;
  final String english;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint,
              shape: BoxShape.circle,
              border: Border.all(color: ring, width: 1.5),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    khmer,
                    style: AppTheme.kText(
                      size: 14,
                      weight: FontWeight.w700,
                    ).copyWith(height: 1.35),
                  ),
                  Text(
                    english,
                    style: AppTheme.kText(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ).copyWith(height: 1.2),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          value,
        ],
      ),
    );
  }
}

/// The main button: teal with a firm 3D edge, sinking a little when pressed.
class _PrimaryButton extends StatefulWidget {
  const _PrimaryButton({
    required this.onTap,
    required this.semanticLabel,
    required this.child,
  });

  final VoidCallback onTap;
  final String semanticLabel;
  final Widget child;

  @override
  State<_PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<_PrimaryButton> {
  static const double _height = 52;
  static const double _depth = 4;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      child: SizedBox(
        height: _height + _depth,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: _depth,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF084F70),
                  borderRadius: radius,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x380B6E99),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 70),
              left: 0,
              right: 0,
              top: _pressed ? _depth - 1.5 : 0,
              height: _height,
              child: Material(
                type: MaterialType.transparency,
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1A88BA), AppTheme.primary],
                    ),
                  ),
                  child: InkWell(
                    borderRadius: radius,
                    onTap: widget.onTap,
                    onHighlightChanged: (down) {
                      if (mounted) setState(() => _pressed = down);
                    },
                    splashColor: const Color(0x26FFFFFF),
                    highlightColor: Colors.transparent,
                    hoverColor: const Color(0x14FFFFFF),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ExcludeSemantics(child: widget.child),
                        ),
                      ),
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

/// Where the badge's sparkles sit: an angle around its middle (radians),
/// a distance from the middle, and a size.
const List<(double, double, double)> _sparkles = [
  (-2.3, 41, 4.5),
  (-0.85, 42, 3.5),
  (0.2, 44, 3),
  (0.95, 40, 4),
  (2.75, 43, 3),
];

/// Small white four-point stars on the badge's halo, each with a soft glow.
class _SparklePainter extends CustomPainter {
  const _SparklePainter({required this.grow, required this.glow});

  /// 0 hides the stars; 1 shows them at full size.
  final double grow;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (grow <= 0) return;
    final middle = size.center(Offset.zero);
    final fade = grow.clamp(0.0, 1.0);
    final halo = Paint()
      ..color = glow.withValues(alpha: 0.35 * fade)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    final star = Paint()..color = Colors.white.withValues(alpha: fade);
    for (final (angle, distance, radius) in _sparkles) {
      final at = middle + Offset.fromDirection(angle, distance);
      final r = radius * grow;
      canvas
        ..drawCircle(at, r * 0.8, halo)
        ..drawPath(
          Path()
            ..moveTo(at.dx, at.dy - r)
            ..quadraticBezierTo(at.dx, at.dy, at.dx + r, at.dy)
            ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy + r)
            ..quadraticBezierTo(at.dx, at.dy, at.dx - r, at.dy)
            ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy - r)
            ..close(),
          star,
        );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) =>
      oldDelegate.grow != grow || oldDelegate.glow != glow;
}

/// A white heart that cracks along a zigzag, its halves tipping apart.
class _BrokenHeartPainter extends CustomPainter {
  const _BrokenHeartPainter({required this.split});

  /// 0 is a whole heart; 1 is the crack fully open.
  final double split;

  /// The crack, as fractions of the box, from above the top to below the tip.
  static const List<Offset> _crack = [
    Offset(0.50, -0.10),
    Offset(0.50, 0.18),
    Offset(0.42, 0.38),
    Offset(0.57, 0.55),
    Offset(0.45, 0.73),
    Offset(0.52, 0.88),
    Offset(0.50, 1.10),
  ];

  /// A plump heart with a softly rounded tip, filling the box.
  static Path _heart(Size size) {
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    final path = Path();
    void curve(Offset a, Offset b, Offset end) =>
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
    final top = at(0.5, 0.18);
    final tip = at(0.5, 1.01);
    path.moveTo(top.dx, top.dy);
    curve(at(0.46, 0.07), at(0.38, 0), at(0.27, 0));
    curve(at(0.12, 0), at(0, 0.14), at(0, 0.32));
    curve(at(0, 0.52), at(0.16, 0.70), at(0.44, 0.95));
    path.quadraticBezierTo(
      tip.dx,
      tip.dy,
      at(0.56, 0.95).dx,
      at(0.56, 0.95).dy,
    );
    curve(at(0.84, 0.70), at(1, 0.52), at(1, 0.32));
    curve(at(1, 0.14), at(0.88, 0), at(0.73, 0));
    curve(at(0.62, 0), at(0.54, 0.07), top);
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final heart = _heart(size);
    final paint = Paint()..color = Colors.white;
    if (split <= 0) {
      canvas.drawPath(heart, paint);
      return;
    }
    // Each half tips outward around the heart's bottom tip, so the crack
    // opens wider at the top, and the color behind shows through it.
    final tip = Offset(size.width / 2, size.height * 0.98);
    for (final side in const [-1.0, 1.0]) {
      final edge = side < 0 ? -size.width : size.width * 2;
      final half = Path()..moveTo(edge, -size.height);
      for (final point in _crack) {
        half.lineTo(point.dx * size.width, point.dy * size.height);
      }
      half
        ..lineTo(edge, size.height * 2)
        ..close();
      canvas
        ..save()
        ..translate(side * size.width * 0.03 * split, 0)
        ..translate(tip.dx, tip.dy)
        ..rotate(side * 0.1 * split)
        ..translate(-tip.dx, -tip.dy)
        ..clipPath(half)
        ..drawPath(heart, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BrokenHeartPainter oldDelegate) =>
      oldDelegate.split != split;
}
