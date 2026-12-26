import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bilingual_text.dart';
import '../../../progress/presentation/widgets/motion.dart';
import '../../domain/home_ad.dart';
import '../home_text.dart';
import 'effects.dart';

/// A compact, swipeable banner for promotions, between the welcome section and
/// the level card. With one ad it just sits there; with several it slides on
/// its own, stops while the player touches or hovers over it, and can always be
/// moved by swiping, the arrows or the dots.
class AdCarousel extends StatefulWidget {
  const AdCarousel({
    super.key,
    required this.ads,
    required this.onTap,
    this.interval = const Duration(seconds: 5),
  });

  final List<HomeAd> ads;
  final ValueChanged<HomeAd> onTap;

  /// How long each ad stays before sliding on.
  final Duration interval;

  @override
  State<AdCarousel> createState() => _AdCarouselState();
}

class _AdCarouselState extends State<AdCarousel> {
  /// How long auto-sliding stays off after the player lets go.
  static const Duration _resumeAfter = Duration(seconds: 4);

  /// The banner is an endless strip, so it can always keep moving right: the
  /// first ad follows the last. It starts in the middle of that strip.
  late final PageController _pages = PageController(
    initialPage: _startPage(widget.ads.length),
  );
  Timer? _autoTimer;
  Timer? _resumeTimer;

  /// Position on the endless strip, and which ad that is.
  late int _page = _startPage(widget.ads.length);
  bool _paused = false;

  static int _startPage(int count) => count == 0 ? 0 : count * 1000;

  bool get _multiple => widget.ads.length > 1;
  int get _index => widget.ads.isEmpty ? 0 : _page % widget.ads.length;

  @override
  void initState() {
    super.initState();
    _startAuto();
  }

  @override
  void didUpdateWidget(AdCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ads.length != widget.ads.length) {
      // A different number of ads: begin again from the first.
      _page = _startPage(widget.ads.length);
      if (_pages.hasClients) _pages.jumpToPage(_page);
      _startAuto();
    } else if (oldWidget.interval != widget.interval) {
      _startAuto();
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _resumeTimer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _startAuto() {
    _autoTimer?.cancel();
    if (!_multiple) return;
    _autoTimer = Timer.periodic(widget.interval, (_) {
      if (_paused || !mounted) return;
      _goTo(_page + 1);
    });
  }

  /// Auto-sliding stops while the player is touching the banner.
  void _pause() {
    _resumeTimer?.cancel();
    _paused = true;
  }

  void _resumeSoon() {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(_resumeAfter, () => _paused = false);
  }

  void _goTo(int page) {
    if (widget.ads.isEmpty || !_pages.hasClients) return;
    if (reducedMotion(context)) {
      // Still changes ad, just without the slide.
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  /// Slides forward to dot [dot]: always to the right, like the auto-slide.
  void _goToDot(int dot) {
    final count = widget.ads.length;
    final ahead = (dot - _index) % count;
    if (ahead != 0) _goTo(_page + ahead);
  }

  @override
  Widget build(BuildContext context) {
    final ads = widget.ads;
    if (ads.isEmpty) return const SizedBox.shrink();

    return Listener(
      onPointerDown: (_) => _pause(),
      onPointerUp: (_) => _resumeSoon(),
      onPointerCancel: (_) => _resumeSoon(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 118,
            child: PageView.builder(
              controller: _pages,
              // No itemCount: the strip never ends.
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, page) {
                final ad = ads[page % ads.length];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _AdCard(
                    ad: ad,
                    variant: page % ads.length,
                    onTap: () => widget.onTap(ad),
                  ),
                );
              },
            ),
          ),
          if (_multiple) ...[
            const SizedBox(height: 8),
            _Controls(
              count: ads.length,
              index: _index,
              onPrevious: () => _goTo(_page - 1),
              onNext: () => _goTo(_page + 1),
              onDot: _goToDot,
            ),
          ],
        ],
      ),
    );
  }
}

/// Previous / dots / next, under the banner.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.count,
    required this.index,
    required this.onPrevious,
    required this.onNext,
    required this.onDot,
  });

  final int count;
  final int index;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onDot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Arrow(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Previous',
          onTap: onPrevious,
        ),
        const SizedBox(width: 6),
        for (var i = 0; i < count; i++)
          Semantics(
            button: true,
            label: 'Show promotion ${i + 1} of $count',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onDot(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: i == index ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == index
                        ? AppTheme.primary
                        : AppTheme.primary.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(width: 6),
        _Arrow(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Next',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: AppTheme.primary),
        ),
      ),
    );
  }
}

/// Colour schemes the banners cycle through: orange, green and sky blue.
class _AdPalette {
  const _AdPalette(this.top, this.bottom, this.edge, this.cta);

  final Color top;
  final Color bottom;
  final Color edge;
  final Color cta;

  static const List<_AdPalette> all = [
    // Pale gradient, deeper bottom edge, and one strong colour for the button.
    _AdPalette(
      Color(0xFFFFF1E0),
      Color(0xFFFFDDB8),
      Color(0xFFF3C592),
      Color(0xFFF2742A),
    ),
    _AdPalette(
      Color(0xFFE6F8EA),
      Color(0xFFC6EDD2),
      Color(0xFF9ED7B0),
      Color(0xFF22A84F),
    ),
    _AdPalette(
      Color(0xFFE3F4FF),
      Color(0xFFBFE2FA),
      Color(0xFF93C9EC),
      Color(0xFF1C8FCB),
    ),
  ];
}

class _AdCard extends StatelessWidget {
  const _AdCard({required this.ad, required this.variant, required this.onTap});

  final HomeAd ad;
  final int variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = _AdPalette.all[variant % _AdPalette.all.length];
    final radius = BorderRadius.circular(24);

    return Pressable(
      child: Semantics(
        button: true,
        label: '${ad.sponsored ? 'Sponsored' : 'Promotion'}: ${ad.titleEn}',
        onTap: onTap,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(color: palette.edge, offset: const Offset(0, 5)),
                BoxShadow(
                  color: palette.edge.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 12),
                ),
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
                      colors: [palette.top, palette.bottom],
                    ),
                  ),
                  child: InkWell(
                    onTap: onTap,
                    child: Stack(
                      children: [
                        Positioned(
                          right: -30,
                          top: -40,
                          child: Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -24,
                          bottom: -34,
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: _Copy(ad: ad, ctaColor: palette.cta),
                              ),
                              const SizedBox(width: 10),
                              _Picture(
                                url: ad.imageUrl,
                                action: ad.action,
                                color: palette.cta,
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: _Label(sponsored: ad.sponsored),
                        ),
                      ],
                    ),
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

class _Copy extends StatelessWidget {
  const _Copy({required this.ad, required this.ctaColor});

  final HomeAd ad;
  final Color ctaColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BilingualText(
          showEnglish: false,
          khmer: ad.titleKm,
          english: ad.titleEn,
          khmerSize: 15,
          englishSize: 12,
          color: AppTheme.ink,
          englishColor: AppTheme.textSecondary,
          khmerMaxLines: 1,
          englishMaxLines: 1,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            color: ctaColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppTheme.darker(ctaColor),
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: BilingualText(
            showEnglish: false,
            khmer: ad.ctaKm,
            english: ad.ctaEn,
            khmerSize: 12,
            englishSize: 10,
            color: Colors.white,
            alignment: CrossAxisAlignment.center,
            khmerMaxLines: 1,
            englishMaxLines: 1,
          ),
        ),
      ],
    );
  }
}

/// The promotional picture, or a bobbing icon tile when there is none (or it
/// fails to load).
class _Picture extends StatelessWidget {
  const _Picture({
    required this.url,
    required this.action,
    required this.color,
  });

  final String? url;
  final HomeAdAction action;
  final Color color;

  IconData get _icon => switch (action) {
    HomeAdAction.signIn => Icons.cloud_done_rounded,
    HomeAdAction.openLevels => Icons.sports_esports_rounded,
    HomeAdAction.openRanking => Icons.emoji_events_rounded,
    _ => Icons.celebration_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: Colors.white.withValues(alpha: 0.75),
      alignment: Alignment.center,
      child: _Bob(child: Icon(_icon, size: 38, color: color)),
    );
    final link = url;

    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: link == null || link.isEmpty
          ? fallback
          : Image.network(
              link,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : fallback,
            ),
    );
  }
}

/// Floats its child up and down, and tilts it a little. Still under reduced
/// motion.
class _Bob extends StatefulWidget {
  const _Bob({required this.child});

  final Widget child;

  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, -5 + 10 * t),
          child: Transform.rotate(angle: -0.12 + 0.24 * t, child: child),
        );
      },
    );
  }
}

/// "ឧបត្ថម្ភ / Sponsored" or "ផ្សព្វផ្សាយ / Promotion", always visible.
class _Label extends StatelessWidget {
  const _Label({required this.sponsored});

  final bool sponsored;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: BilingualText(
        showEnglish: false,
        khmer: sponsored ? HomeText.sponsored : HomeText.promotion,
        english: sponsored ? 'Sponsored' : 'Promotion',
        khmerSize: 9,
        englishSize: 8,
        color: AppTheme.ink,
        alignment: CrossAxisAlignment.center,
        khmerMaxLines: 1,
        englishMaxLines: 1,
      ),
    );
  }
}
