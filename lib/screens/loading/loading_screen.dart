import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          Navigator.of(context).pushReplacementNamed('/home');
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _floatingCircle(
    String char, {
    required Color fill,
    required Color textColor,
    double size = 52,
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
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(3),
          border: Border(bottom: BorderSide(color: edge, width: 6)),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: AppTheme.kText(
            size: 22,
            weight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _title() {
    final letters = [
      ('P', AppTheme.primary),
      ('H', AppTheme.secondary),
      ('E', AppTheme.accentOrange),
      ('A', AppTheme.accentYellow),
      ('K', AppTheme.primary),
      ('P', AppTheme.secondary),
      ('K', AppTheme.accentYellow),
      ('U', AppTheme.accentOrange),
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
        decoration: const BoxDecoration(
          gradient: AppTheme.screenGradient,
        ),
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
              child: _floatingCircle('ក',
                  fill: AppTheme.circleWhite,
                  textColor: AppTheme.primary.withValues(alpha: 0.7)),
            ),
            Positioned(
              top: 90,
              right: 25,
              child: _floatingCircle('ព',
                  size: 46,
                  fill: AppTheme.circlePaleYellow,
                  textColor: AppTheme.accentOrange.withValues(alpha: 0.7)),
            ),
            Positioned(
              bottom: 110,
              left: 40,
              child: _floatingCircle('ស',
                  fill: AppTheme.circlePalePeach,
                  textColor: AppTheme.accentOrange.withValues(alpha: 0.5)),
            ),
            Positioned(
              bottom: 65,
              right: 28,
              child: _floatingCircle('ខ',
                  size: 58,
                  fill: AppTheme.circleWhite,
                  textColor: AppTheme.primary.withValues(alpha: 0.7)),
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
                            text: 'ផ្ទុំ',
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