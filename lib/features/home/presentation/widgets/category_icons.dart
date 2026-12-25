import 'package:flutter/material.dart';

/// The icon for a level's category, picked from its English name.
IconData categoryIconFor(String english) {
  final name = english.toLowerCase();
  if (name.contains('family') || name.contains('people')) {
    return Icons.family_restroom_rounded;
  }
  if (name.contains('animal')) return Icons.pets_rounded;
  if (name.contains('daily') || name.contains('life')) {
    return Icons.wb_sunny_rounded;
  }
  if (name.contains('nature') || name.contains('sky')) {
    return Icons.park_rounded;
  }
  if (name.contains('subscript')) return Icons.text_fields_rounded;
  if (name.contains('master') || name.contains('challenge')) {
    return Icons.emoji_events_rounded;
  }
  return Icons.extension_rounded;
}

/// A category icon in a rounded tile.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    super.key,
    required this.english,
    required this.background,
    required this.color,
    this.size = 40,
  });

  final String english;
  final Color background;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(categoryIconFor(english), size: size * 0.55, color: color),
    );
  }
}
