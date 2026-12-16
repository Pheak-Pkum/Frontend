import 'package:flutter/material.dart';

import 'progress_styles.dart';

/// A round avatar showing the player's initial on a colour picked from their name,
/// so the same player always looks the same.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.ringColor,
    this.solid = false,
  });

  final String name;
  final double size;

  /// Optional coloured ring, used for the podium medals.
  final Color? ringColor;

  /// A white disc instead of a tinted one, for avatars on a coloured header.
  final bool solid;

  static const List<Color> _palette = [
    Color(0xFF5267D8),
    Color(0xFF0891B2),
    Color(0xFF16A34A),
    Color(0xFFD97706),
    Color(0xFFDB2777),
    Color(0xFF7C3AED),
  ];

  static Color colorFor(String name) {
    var hash = 0;
    for (final unit in name.toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _palette[hash % _palette.length];
  }

  static String initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCodes(trimmed.runes.take(1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(name);
    final ring = ringColor;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: solid ? Colors.white : color.withValues(alpha: 0.14),
        border: ring == null
            ? null
            : Border.all(color: ring, width: size > 56 ? 4 : 3),
      ),
      child: Text(
        initialOf(name),
        style: khmerText(size * 0.4, weight: FontWeight.w800, color: color),
      ),
    );
  }
}
