import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _bob;
  bool _animationDone = false;
  bool? _isAuthenticated;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _animationDone = true;
              _maybeNavigate();
            }
          })
          ..forward();

    // Resolve the stored session after the first frame so notifyListeners()
    // doesn't fire while Flutter is still building widgets.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthProvider>().checkAuthStatus().then((authenticated) {
        if (!mounted) return;
        _isAuthenticated = authenticated;
        _maybeNavigate();
      });
    });
  }

  void _maybeNavigate() {
    final authenticated = _isAuthenticated;
    if (!mounted || !_animationDone || authenticated == null) return;
    Navigator.of(context).pushReplacementNamed(
      authenticated ? RouteNames.home : RouteNames.welcome,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _bob.dispose();
    super.dispose();
  }

  Widget _floatingCircle(
    String char, {
    required Color fill,
    required Color textColor,
    double size = 52,
    double phase = 0,
  }) {
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, 6 * math.sin(_bob.value * 2 * math.pi + phase)),
        child: child,
      ),
      child: _circleBody(char, fill: fill, textColor: textColor, size: size),
    );
  }

  Widget _circleBody(
    String char, {
    required Color fill,
    required Color textColor,
    required double size,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        char,
        style: AppTheme.kText(
          size: size * 0.42,
          weight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  Widget _tile({
    required String text,
    required Color fill,
    required Color edge,
    required Color textColor,
    required double angle,
  }) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(4),
          border: Border(bottom: BorderSide(color: edge, width: 6)),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: AppTheme.kText(
            size: 24,
            weight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }

  static const Color _brown = Color(0xFF8A4B12);
  static const Color _olive = Color(0xFF7A6A12);

  Widget _title() {
    final letters = [
      ('P', AppTheme.primary),
      ('H', AppTheme.secondary),
      ('E', AppTheme.accentOrange),
      ('A', _brown),
      ('K', AppTheme.primary),
      ('P', _brown),
      ('K', AppTheme.secondary),
      ('U', _olive),
      ('M', AppTheme.primary),
    ];
    return RichText(
      text: TextSpan(
        children: [
          for (final l in letters)
            TextSpan(
              text: l.$1,
              style: AppTheme.kText(
                size: 36,
                weight: FontWeight.w800,
                color: l.$2,
              ),
            ),
        ],
      ),
    );
  }

  Widget _progressBar() {
    return Container(
      width: 240,
      height: 22,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.secondaryLight, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppTheme.secondaryLight.withValues(alpha: 0.7),
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: Curves.easeInOut.transform(_controller.value),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                  gradient: AppTheme.progressGradient,
                ),
                child: SizedBox.expand(),
              ),
            ),
          );
        },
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
            // Soft white glow behind the logo
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.1),
                    radius: 0.75,
                    colors: [
                      AppTheme.textOnColor.withValues(alpha: 0.9),
                      AppTheme.textOnColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),

            // Floating circles (Khmer letters)
            Positioned(
              top: 55,
              left: 25,
              child: _floatingCircle(
                'ក',
                fill: AppTheme.circleWhite,
                textColor: AppTheme.primary.withValues(alpha: 0.7),
              ),
            ),
            Positioned(
              top: 90,
              right: 25,
              child: _floatingCircle(
                'ព',
                size: 46,
                phase: 1.5,
                fill: AppTheme.circlePaleYellow,
                textColor: AppTheme.accentOrange.withValues(alpha: 0.7),
              ),
            ),
            Positioned(
              bottom: 110,
              left: 40,
              child: _floatingCircle(
                'ស',
                phase: 3,
                fill: AppTheme.circlePalePeach,
                textColor: AppTheme.accentOrange.withValues(alpha: 0.5),
              ),
            ),
            Positioned(
              bottom: 65,
              right: 28,
              child: _floatingCircle(
                'ខ',
                size: 58,
                phase: 4.5,
                fill: AppTheme.circleWhite,
                textColor: AppTheme.primary.withValues(alpha: 0.7),
              ),
            ),

            // Logo + title
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 60),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _tile(
                          text: 'ពាក្យ',
                          fill: AppTheme.accentYellow,
                          edge: AppTheme.accentYellowDark,
                          textColor: AppTheme.ink,
                          angle: -0.07,
                        ),
                        const SizedBox(width: 10),
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: _tile(
                            text: 'ផ្គុំ',
                            fill: AppTheme.secondary,
                            edge: AppTheme.primary,
                            textColor: AppTheme.ink,
                            angle: 0.03,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _title(),
                    const SizedBox(height: 4),
                    Text(
                      'KHMER WORD PUZZLE',
                      style: AppTheme.kText(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ).copyWith(letterSpacing: 2),
                    ),
                  ],
                ),
              ),
            ),

            // Loading text + progress bar
            Positioned(
              left: 0,
              right: 0,
              bottom: 62,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppStrings.loadingText,
                    style: AppTheme.kText(
                      size: 15,
                      weight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _progressBar(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
