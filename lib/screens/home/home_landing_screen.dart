import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../features/home/presentation/widgets/app_nav_bar.dart';

/// The Home page shown to players who are not signed in (it replaces the old
/// onboarding): the game title, a sample word match and a big PLAY card.
/// PLAY opens the Level page (where guests can play); the tab bar opens the
/// other pages.
class HomeLandingScreen extends StatelessWidget {
  const HomeLandingScreen({super.key});

  static const Color _playGreen = Color(0xFF27C75E);
  static const Color _playGreenDark = Color(0xFF1B9F47);

  void _open(BuildContext context, int tab) {
    Navigator.of(context).pushReplacementNamed(AppNavBar.tabRoutes[tab]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppNavBar(
        currentIndex: 0,
        onSelect: (index) {
          if (index != 0) _open(context, index);
        },
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.screenGradient),
        child: Stack(
          children: [
            // Soft glow behind the title.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.45),
                    radius: 0.8,
                    colors: [
                      Colors.white.withValues(alpha: 0.8),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            ..._decorations(),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _TitlePill(),
                        const SizedBox(height: 10),
                        Text(
                          'ផ្គុំអក្សរខ្មែរ រីករាយជាមួយការរៀន! ✦',
                          textAlign: TextAlign.center,
                          style: AppTheme.kText(
                            size: 13,
                            weight: FontWeight.w600,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        const _WordMatchCard(),
                        const SizedBox(height: 18),
                        _PlayCard(onTap: () => _open(context, 1)),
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

  /// Letter circles and sparkles around the edges, partly cropped.
  List<Widget> _decorations() {
    return [
      Positioned(
        top: -14,
        left: -18,
        child: _DecoCircle('ក', size: 76, fill: const Color(0xFFF7E3A1)),
      ),
      Positioned(
        top: 150,
        right: -14,
        child: _DecoCircle('ខ', size: 44, fill: const Color(0xFFBFE4FF)),
      ),
      Positioned(
        top: 360,
        left: -26,
        child: _DecoCircle('គ', size: 80, fill: AppTheme.circlePalePeach),
      ),
      Positioned(
        bottom: 150,
        right: -20,
        child: _DecoCircle('ង', size: 66, fill: const Color(0xFFFBE29A)),
      ),
      Positioned(
        bottom: 60,
        left: 26,
        child: _DecoCircle('ច', size: 64, fill: const Color(0xFFBFE4FF)),
      ),
      const Positioned(
        top: 98,
        left: 30,
        child: Icon(
          Icons.chevron_left_rounded,
          size: 30,
          color: AppTheme.accentYellow,
        ),
      ),
      const Positioned(
        top: 296,
        right: 18,
        child: Icon(Icons.star_rounded, size: 22, color: AppTheme.accentOrange),
      ),
    ];
  }
}

class _DecoCircle extends StatelessWidget {
  const _DecoCircle(this.char, {required this.size, required this.fill});

  final String char;
  final double size;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final ink = Color.lerp(fill, AppTheme.accentOrangeDark, 0.55)!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill.withValues(alpha: 0.85),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        char,
        style: AppTheme.kText(
          size: size * 0.4,
          weight: FontWeight.w800,
          color: ink.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}

/// The white game-title pill with a gold star on each side.
class _TitlePill extends StatelessWidget {
  const _TitlePill();

  @override
  Widget build(BuildContext context) {
    const star = Icon(
      Icons.star_rounded,
      size: 16,
      color: AppTheme.accentYellow,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: Color(0xFFCFE7F7), offset: Offset(0, 4)),
          BoxShadow(
            color: Color(0x1A38B6FF),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            star,
            const SizedBox(width: 10),
            Text(
              'ពាក្យផ្គុំ',
              style: AppTheme.kText(
                size: 26,
                weight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            star,
          ],
        ),
      ),
    );
  }
}

/// Example of the game: two word pieces join into "សៀវភៅ" (Book).
class _WordMatchCard extends StatelessWidget {
  const _WordMatchCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFEAF3FA)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0xFFD3E5F1), offset: Offset(0, 5)),
          BoxShadow(
            color: Color(0x1F38B6FF),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // Warm glow in the top-right corner.
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.accentYellow.withValues(alpha: 0.45),
                    AppTheme.accentYellow.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _PieceTile('សៀវ', color: AppTheme.secondary),
                      Container(
                        width: 26,
                        height: 26,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: const BoxDecoration(
                          color: AppTheme.accentYellow,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: AppTheme.ink,
                        ),
                      ),
                      const _PieceTile('ភៅ', color: AppTheme.accentOrange),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCE8F1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 16,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'សៀវភៅ = Book',
                          style: AppTheme.kText(
                            size: 13,
                            weight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 16,
                          color: AppTheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PieceTile extends StatelessWidget {
  const _PieceTile(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: color, offset: const Offset(0, 4)),
          const BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 10,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Text(
        text,
        style: AppTheme.kText(size: 28, weight: FontWeight.w800, color: color),
      ),
    );
  }
}

/// The big green PLAY card.
class _PlayCard extends StatelessWidget {
  const _PlayCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Play',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
          decoration: BoxDecoration(
            color: HomeLandingScreen._playGreen,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: HomeLandingScreen._playGreenDark,
                offset: Offset(0, 8),
              ),
              BoxShadow(
                color: Color(0x3327C75E),
                blurRadius: 24,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.28),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 36,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'លេង',
                      style: AppTheme.kText(
                        size: 30,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'PLAY',
                      style: AppTheme.kText(
                        size: 20,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: HomeLandingScreen._playGreenDark.withValues(
                    alpha: 0.75,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'កម្រិត ១',
                      style: AppTheme.kText(
                        size: 12,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (var i = 0; i < 3; i++)
                      const Icon(
                        Icons.star_rounded,
                        size: 15,
                        color: AppTheme.accentYellow,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
