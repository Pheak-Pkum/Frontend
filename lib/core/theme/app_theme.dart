import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central design tokens for the Khmer Word Puzzle Figma design.
///
/// Every screen must reference these tokens instead of hard-coded colors so
/// the UI stays consistent and can be re-themed from one place.
class AppTheme {
  AppTheme._();

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Brand                                                          │
  // └──────────────────────────────────────────────────────────────┘
  static const Color primary = Color(0xFF0B6E99); // deep teal-blue
  static const Color secondary = Color(0xFF38B6FF); // sky blue
  static const Color secondaryLight = Color(0xFFBFE4FF); // light blue
  static const Color accentYellow = Color(0xFFFFCA28); // gold / yellow
  static const Color accentOrange = Color(0xFFFF8A3D); // orange
  static const Color success = Color(0xFF3DBE4F); // green
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFDC2626);

  // Darker shades of the brand colors, used for chunky 3D button edges.
  static const Color primaryDark = Color(0xFF095C80);
  static const Color secondaryDark = Color(0xFF2AA3E6);
  static const Color accentYellowDark = Color(0xFFD9A810);
  static const Color accentOrangeDark = Color(0xFFE67028);
  static const Color successDark = Color(0xFF2E9A3E);

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Background                                                     │
  // └──────────────────────────────────────────────────────────────┘
  static const Color bgTop = Color(0xFFBFE4FF);
  static const Color bgBottom = Color(0xFFDDF0FF);
  static const Color canvas = Color(0xFFF5F9FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primaryLight = Color(0xFFE3F2FD);
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color border = Color(0xFFD8E2EA);
  static const Color divider = border;

  /// Vertical light-blue background gradient used by all screens.
  static const LinearGradient screenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, bgBottom],
  );

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Text                                                           │
  // └──────────────────────────────────────────────────────────────┘
  static const Color ink = Color(0xFF0B3C5D);
  static const Color textSecondary = Color(0xFF3F4A56);
  static const Color textOnColor = Color(0xFFFFFFFF);

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Progress bar                                                   │
  // └──────────────────────────────────────────────────────────────┘
  static const Color progressStart = Color(0xFF2BB5C9);
  static const Color progressMid = Color(0xFFFFD54F);
  static const Color progressEnd = Color(0xFFFF8A3D);

  /// Progress fill gradient: teal → yellow → orange.
  static const LinearGradient progressGradient = LinearGradient(
    colors: [progressStart, progressMid, progressEnd],
  );

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Letter tiles (game board)                                      │
  // └──────────────────────────────────────────────────────────────┘
  static const Color tileYellow = Color(0xFFFFCA28);
  static const Color tileBlue = Color(0xFF38B6FF);
  static const Color tileOrange = Color(0xFFFF8A3D);
  static const Color tileGrey = Color(0xFFE3EAF0);

  static const List<Color> tileColors = [
    tileYellow,
    tileBlue,
    tileOrange,
    tileGrey,
  ];

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Difficulty accents                                             │
  // └──────────────────────────────────────────────────────────────┘
  static const Color beginnerColor = secondary;
  static const Color mediumColor = accentYellow;
  static const Color hardColor = accentOrange;

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Decorative floating circles (Khmer letters)                    │
  // └──────────────────────────────────────────────────────────────┘
  static const Color circleWhite = Color(0xE6FFFFFF); // white at 90% opacity
  static const Color circlePaleYellow = Color(0xFFF7E3A1);
  static const Color circlePalePeach = Color(0xFFF8DCCB);

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Bottom navigation                                              │
  // └──────────────────────────────────────────────────────────────┘
  static const Color navInactive = Color(0xFF8FA3B3);

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Effects                                                        │
  // └──────────────────────────────────────────────────────────────┘
  static const Color cardShadowColor = Color(0x12000000); // black ~7% opacity
  static const double cardRadius = 16.0;
  static const double cardShadowBlur = 12.0;

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: cardShadowColor,
      blurRadius: cardShadowBlur,
      offset: Offset(0, 4),
      spreadRadius: 0,
    ),
  ];

  // ┌──────────────────────────────────────────────────────────────┐
  // │ Text styles                                                    │
  // └──────────────────────────────────────────────────────────────┘
  /// Base text style: Noto Sans Khmer (declared in pubspec.yaml via
  /// google_fonts).
  static TextStyle kText({
    double size = 16,
    FontWeight weight = FontWeight.normal,
    Color color = ink,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'Noto Sans Khmer',
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle kHeading({double size = 24, Color color = ink}) {
    return kText(size: size, weight: FontWeight.w800, color: color);
  }

  static TextStyle kSubtitle({double size = 14, Color color = textSecondary}) {
    return kText(size: size, color: color);
  }

  /// Darker shade of [color], used for the chunky 3D bottom border.
  static Color darker(Color color) => Color.lerp(color, Colors.black, 0.22)!;

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: surface,
      textTheme: GoogleFonts.notoSansKhmerTextTheme(
        const TextTheme(
          displayLarge: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          headlineLarge: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          bodyLarge: TextStyle(fontSize: 16, color: ink),
          bodyMedium: TextStyle(fontSize: 14, color: textSecondary),
          labelLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
        ),
      ),
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        surface: surface,
        onPrimary: textOnColor,
        onSecondary: ink,
        onSurface: ink,
        error: accentOrange,
        onError: textOnColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: ink),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: textOnColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}
