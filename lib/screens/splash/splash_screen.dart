import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

/// First screen shown on launch: the brand card on a soft blue background.
/// After [AppConstants.splashDuration] it hands over to the loading screen,
/// which decides where the user goes next (home, or the landing page when signed out).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(
      begin: 0.92,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _controller.forward();

    _timer = Timer(AppConstants.splashDuration, () {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed(RouteNames.loading);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Decorative letter circle. Positioned partly off-screen, as in the design.
  Widget _circle(String char, {required Color fill, required Color ink}) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        char,
        style: AppTheme.kText(size: 30, weight: FontWeight.w800, color: ink),
      ),
    );
  }

  Widget _brandCard() {
    const edge = Color(0xFF7FCFFF); // chunky light-blue bottom edge
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFF3FAFF)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: edge, offset: Offset(0, 6)),
          BoxShadow(
            color: Color(0x2238B6FF),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: AppTheme.accentYellow,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.accentYellowDark,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'pheakpkum',
                style: AppTheme.kText(
                  size: 38,
                  weight: FontWeight.w800,
                  color: AppTheme.primary,
                ).copyWith(height: 1.1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.accentYellow,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: AppTheme.accentYellowDark,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              'ពាក្យផ្ទុំ',
              style: AppTheme.kText(
                size: 20,
                weight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.screenGradient),
        child: Stack(
          children: [
            // Soft white glow behind the card.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, 0),
                    radius: 0.7,
                    colors: [
                      Colors.white.withValues(alpha: 0.85),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),

            // Decorative circles, cropped by the screen edges.
            Positioned(
              top: 40,
              left: -22,
              child: _circle(
                'ក',
                fill: const Color(0xFFD7E5BC),
                ink: const Color(0xFF9AAE6E),
              ),
            ),
            Positioned(
              bottom: 56,
              right: -22,
              child: _circle(
                'ខ',
                fill: AppTheme.circlePalePeach,
                ink: const Color(0xFFD9915F),
              ),
            ),

            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(scale: _scale, child: _brandCard()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
