import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';

/// Text style used across the progress screens (same font as the rest of the app).
TextStyle khmerText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppTheme.ink,
  double? height,
  double? letterSpacing,
}) {
  return TextStyle(
    fontFamily: 'Noto Sans Khmer',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

final NumberFormat _numberFormat = NumberFormat.decimalPattern();

/// 1234 -> "1,234"
String formatNumber(int value) => _numberFormat.format(value);

/// 90 -> "1:30"
String formatDuration(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

/// The card look used on Home, Profile and the leaderboard.
BoxDecoration cardDecoration({
  Color color = AppTheme.surface,
  Color borderColor = AppTheme.border,
  double radius = 20,
  double borderWidth = 1,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor, width: borderWidth),
  );
}

/// Indigo to violet, built on the app's primary colour. Used for the headers
/// of Home and the leaderboard and for the player's own rank bar.
const LinearGradient brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF4C61E0), Color(0xFF7B55E8)],
);

/// A soft, wide shadow for cards that float above the page.
List<BoxShadow> softShadow({
  Color color = const Color(0xFF1E2550),
  double opacity = 0.08,
  double blur = 24,
  double y = 10,
}) {
  return [
    BoxShadow(
      color: color.withValues(alpha: opacity),
      blurRadius: blur,
      offset: Offset(0, y),
    ),
  ];
}

/// A white card that floats on the page.
BoxDecoration floatingCard({
  double radius = 20,
  Color color = AppTheme.surface,
  Color? borderColor,
  double borderWidth = 1.5,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: borderColor == null
        ? null
        : Border.all(color: borderColor, width: borderWidth),
    boxShadow: softShadow(),
  );
}

/// Colours for a level's difficulty.
class DifficultyStyle {
  const DifficultyStyle._(this.color, this.gradient);

  /// For text and dots on a white background.
  final Color color;

  /// For big, colourful level cards with white text.
  final LinearGradient gradient;

  static const easy = DifficultyStyle._(
    Color(0xFF0E9F6E),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF14B88A), Color(0xFF0A7F77)],
    ),
  );

  static const medium = DifficultyStyle._(
    Color(0xFFE07A0B),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF59E0B), Color(0xFFE2550C)],
    ),
  );

  static const hard = DifficultyStyle._(
    Color(0xFFE11D48),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF0476C), Color(0xFFB5179E)],
    ),
  );

  static DifficultyStyle of(String difficulty) {
    return switch (difficulty.trim().toLowerCase()) {
      'medium' => medium,
      'hard' => hard,
      _ => easy,
    };
  }
}

/// Medal colours for the top three.
class MedalColors {
  const MedalColors._(this.ring, this.deep);

  /// Bright colour for rings and crowns.
  final Color ring;

  /// Darker shade for text on light backgrounds.
  final Color deep;

  static const gold = MedalColors._(Color(0xFFFFC53D), Color(0xFFB7791F));
  static const silver = MedalColors._(Color(0xFFD5DCE8), Color(0xFF64748B));
  static const bronze = MedalColors._(Color(0xFFEFA066), Color(0xFFB45309));

  static MedalColors forPlace(int place) => switch (place) {
    1 => gold,
    2 => silver,
    _ => bronze,
  };
}
