import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Khmer text with its English translation directly underneath.
///
/// Khmer is the primary line: larger, bolder and with extra line height so
/// stacked vowels and subscripts are never clipped. English is the secondary
/// line. The two are never placed side by side.
class BilingualText extends StatelessWidget {
  const BilingualText({
    super.key,
    required this.khmer,
    required this.english,
    this.khmerSize = 16,
    this.englishSize,
    this.color = AppTheme.ink,
    this.englishColor,
    this.alignment = CrossAxisAlignment.start,
    this.khmerWeight = FontWeight.w800,
    this.englishWeight = FontWeight.w500,
    this.khmerMaxLines = 2,
    this.englishMaxLines = 2,
    this.gap = 0,
    this.showEnglish = true,
  });

  final String khmer;
  final String english;
  final double khmerSize;

  /// Defaults to a little under [khmerSize].
  final double? englishSize;
  final Color color;

  /// Defaults to [color], slightly softened.
  final Color? englishColor;

  /// How the two lines line up: start, center or end.
  final CrossAxisAlignment alignment;
  final FontWeight khmerWeight;
  final FontWeight englishWeight;
  final int khmerMaxLines;
  final int englishMaxLines;

  /// Extra space between the two lines.
  final double gap;

  /// When false, only the Khmer shows; the English stays as the accessible
  /// label for screen readers.
  final bool showEnglish;

  TextAlign get _textAlign => switch (alignment) {
    CrossAxisAlignment.center => TextAlign.center,
    CrossAxisAlignment.end => TextAlign.end,
    _ => TextAlign.start,
  };

  @override
  Widget build(BuildContext context) {
    if (!showEnglish) {
      return Semantics(
        label: english,
        child: ExcludeSemantics(
          child: Text(
            khmer,
            maxLines: khmerMaxLines,
            overflow: TextOverflow.ellipsis,
            textAlign: _textAlign,
            style: AppTheme.kText(
              size: khmerSize,
              weight: khmerWeight,
              color: color,
            ).copyWith(height: 1.55),
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          khmer,
          maxLines: khmerMaxLines,
          overflow: TextOverflow.ellipsis,
          textAlign: _textAlign,
          style: AppTheme.kText(
            size: khmerSize,
            weight: khmerWeight,
            color: color,
          ).copyWith(height: 1.55),
        ),
        if (gap > 0) SizedBox(height: gap),
        Text(
          english,
          maxLines: englishMaxLines,
          overflow: TextOverflow.ellipsis,
          textAlign: _textAlign,
          style: AppTheme.kText(
            size: englishSize ?? khmerSize * 0.78,
            weight: englishWeight,
            color: englishColor ?? color.withValues(alpha: 0.86),
          ).copyWith(height: 1.3),
        ),
      ],
    );
  }
}
