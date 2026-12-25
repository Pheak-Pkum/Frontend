import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bilingual_text.dart';
import '../../../progress/presentation/widgets/motion.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';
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
                  child: _AdCard(ad: ad, onTap: () => widget.onTap(ad)),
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

class _AdCard extends StatelessWidget {
  const _AdCard({required this.ad, required this.onTap});

  final HomeAd ad;
  final VoidCallback onTap;

  static const LinearGradient _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0, 0.62, 1],
    colors: [Color(0xFF4C61E0), Color(0xFF7B55E8), Color(0xFF14B88A)],
  );

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);

    return Pressable(
      child: Semantics(
        button: true,
        label: '${ad.sponsored ? 'Sponsored' : 'Promotion'}: ${ad.titleEn}',
        onTap: onTap,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: softShadow(
              color: const Color(0xFF7B55E8),
              opacity: 0.28,
              blur: 18,
              y: 8,
            ),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              type: MaterialType.transparency,
              child: Ink(
                decoration: const BoxDecoration(gradient: _gradient),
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
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: _Copy(ad: ad, onTap: onTap),
                            ),
                            const SizedBox(width: 10),
                            _Picture(url: ad.imageUrl),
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
    );
  }
}

class _Copy extends StatelessWidget {
  const _Copy({required this.ad, required this.onTap});

  final HomeAd ad;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BilingualText(
          khmer: ad.titleKm,
          english: ad.titleEn,
          khmerSize: 15,
          englishSize: 12,
          color: Colors.white,
          englishColor: Colors.white.withValues(alpha: 0.86),
          khmerMaxLines: 1,
          englishMaxLines: 1,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: BilingualText(
            khmer: ad.ctaKm,
            english: ad.ctaEn,
            khmerSize: 12,
            englishSize: 10,
            color: AppTheme.primary,
            alignment: CrossAxisAlignment.center,
            khmerMaxLines: 1,
            englishMaxLines: 1,
          ),
        ),
      ],
    );
  }
}

/// The promotional picture, or an icon tile when there is none (or it fails).
class _Picture extends StatelessWidget {
  const _Picture({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: Colors.white.withValues(alpha: 0.2),
      alignment: Alignment.center,
      child: const Icon(
        Icons.celebration_rounded,
        size: 34,
        color: Colors.white,
      ),
    );
    final link = url;

    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.55),
          width: 2,
        ),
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

/// "ឧបត្ថម្ភ / Sponsored" or "ផ្សព្វផ្សាយ / Promotion", always visible.
class _Label extends StatelessWidget {
  const _Label({required this.sponsored});

  final bool sponsored;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(10),
      ),
      child: BilingualText(
        khmer: sponsored ? HomeText.sponsored : HomeText.promotion,
        english: sponsored ? 'Sponsored' : 'Promotion',
        khmerSize: 9,
        englishSize: 8,
        color: Colors.white,
        alignment: CrossAxisAlignment.center,
        khmerMaxLines: 1,
        englishMaxLines: 1,
      ),
    );
  }
}
