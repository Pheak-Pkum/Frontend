import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bilingual_text.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';
import '../home_text.dart';

/// A section title with an optional action on the right ("See all").
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.khmerTitle,
    this.action,
    this.khmerAction,
    this.onAction,
    this.icon,
  });

  /// A small icon shown before the title.
  final IconData? icon;

  final String title;

  /// [title] in Khmer, shown above it.
  final String? khmerTitle;
  final String? action;
  final String? khmerAction;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = action;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.accentYellow,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: AppTheme.accentYellowDark,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, size: 20, color: AppTheme.ink),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: khmerTitle == null
                ? Text(title, style: khmerText(18, weight: FontWeight.w800))
                : BilingualText(
                    showEnglish: false,
                    khmer: khmerTitle!,
                    english: title,
                    khmerSize: 18,
                    englishSize: 13,
                    englishColor: AppTheme.textSecondary,
                    khmerMaxLines: 1,
                    englishMaxLines: 1,
                  ),
          ),
          if (label != null)
            TextButton(
              onPressed: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (khmerAction == null)
                    Text(
                      label,
                      style: khmerText(
                        14,
                        weight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    )
                  else
                    BilingualText(
                      showEnglish: false,
                      khmer: khmerAction!,
                      english: label,
                      khmerSize: 13,
                      englishSize: 11,
                      color: AppTheme.primary,
                      alignment: CrossAxisAlignment.end,
                      khmerMaxLines: 1,
                      englishMaxLines: 1,
                    ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppTheme.primary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The player's place on the leaderboard, opening the Ranking tab.
class RankTeaserCard extends StatelessWidget {
  const RankTeaserCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleKm,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// [title] in Khmer, shown above it. The [subtitle] stays one English line.
  final String? titleKm;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF4CC), Color(0xFFFFE08A)],
            ),
            border: Border.all(color: const Color(0xFFFFD34D), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0xFFE0A818), offset: Offset(0, 5)),
              BoxShadow(
                color: Color(0x33FFCA28),
                blurRadius: 18,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFD66B), Color(0xFFF59E0B)],
                  ),
                  boxShadow: softShadow(
                    color: const Color(0xFFF59E0B),
                    opacity: 0.35,
                    blur: 12,
                    y: 4,
                  ),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (titleKm != null)
                      BilingualText(
                        showEnglish: false,
                        khmer: titleKm!,
                        english: title,
                        khmerSize: 14.5,
                        englishSize: 12.5,
                        englishColor: AppTheme.ink,
                        englishWeight: FontWeight.w700,
                      )
                    else
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: khmerText(15.5, weight: FontWeight.w800),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(12.5, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stands in for the level card while levels load, or when they could not.
class LevelsPlaceholderCard extends StatelessWidget {
  const LevelsPlaceholderCard({
    super.key,
    required this.isLoading,
    required this.onRetry,
  });

  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      padding: const EdgeInsets.all(20),
      decoration: floatingCard(radius: 26),
      alignment: Alignment.center,
      child: isLoading
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BilingualText(
                  khmer: HomeText.couldNotLoadLevels,
                  english: 'Could not load the levels',
                  khmerSize: 16,
                  englishSize: 13,
                  alignment: CrossAxisAlignment.center,
                ),
                const SizedBox(height: 4),
                const BilingualText(
                  khmer: HomeText.checkConnection,
                  english: 'Check your connection and try again.',
                  khmerSize: 12.5,
                  englishSize: 12,
                  khmerWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                  alignment: CrossAxisAlignment.center,
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: onRetry,
                  child: const BilingualText(
                    khmer: HomeText.tryAgain,
                    english: 'Try again',
                    khmerSize: 14,
                    englishSize: 11.5,
                    color: AppTheme.primary,
                    alignment: CrossAxisAlignment.center,
                    khmerMaxLines: 1,
                    englishMaxLines: 1,
                  ),
                ),
              ],
            ),
    );
  }
}
