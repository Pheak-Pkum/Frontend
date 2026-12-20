import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/progress_models.dart';
import 'progress_button.dart';
import 'progress_styles.dart';

enum LevelResultAction { back, next, retry }

/// Everything the result dialog shows about a finished game.
class LevelResultData {
  const LevelResultData({
    required this.isWin,
    required this.levelTitle,
    required this.pairsMatched,
    required this.totalPairs,
    required this.matchScore,
    required this.timeBonus,
    required this.targetScore,
    int? stars,
    this.failTitle = "Time's Up!",
  }) : _starsOverride = stars;

  final bool isWin;
  final String levelTitle;
  final int pairsMatched;
  final int totalPairs;
  final int matchScore;
  final int timeBonus;
  final int targetScore;
  final int? _starsOverride;
  final String failTitle;

  int get totalScore => matchScore + timeBonus;
  bool get reachedTarget => targetScore > 0 && totalScore >= targetScore;
  int get stars => _starsOverride ?? starsForMatches(pairsMatched, totalPairs);
}

/// Shows the end-of-level result. Resolves to the button the player chose.
Future<LevelResultAction?> showLevelResultDialog(
  BuildContext context, {
  required LevelResultData data,
  required bool hasNextLevel,
  Future<Map<String, dynamic>?>? saved,
}) {
  return showDialog<LevelResultAction>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        LevelResultDialog(data: data, hasNextLevel: hasNextLevel, saved: saved),
  );
}

class LevelResultDialog extends StatelessWidget {
  const LevelResultDialog({
    super.key,
    required this.data,
    required this.hasNextLevel,
    this.saved,
  });

  final LevelResultData data;
  final bool hasNextLevel;

  /// Resolves to the server's reply once the result is saved; null means the
  /// result could not be saved (for example the player is a guest).
  final Future<Map<String, dynamic>?>? saved;

  @override
  Widget build(BuildContext context) {
    final win = data.isWin;

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: AppTheme.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The summary scrolls on short screens; the buttons below never do.
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _HeaderBadge(isWin: win),
                      const SizedBox(height: 12),
                      Text(
                        win ? 'Level Completed!' : data.failTitle,
                        textAlign: TextAlign.center,
                        style: khmerText(22, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.levelTitle,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: khmerText(13, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      _AnimatedStars(stars: data.stars),
                      const SizedBox(height: 14),
                      _ScoreCard(data: data),
                      _SaveStatus(saved: saved),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _buildActions(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context) {
    void choose(LevelResultAction action) => Navigator.of(context).pop(action);

    final primary = data.isWin && hasNextLevel
        ? ProgressButton(
            label: 'Next Level',
            icon: Icons.arrow_forward_rounded,
            onPressed: () => choose(LevelResultAction.next),
          )
        : data.isWin
        ? ProgressButton(
            label: 'Back to Levels',
            onPressed: () => choose(LevelResultAction.back),
          )
        : ProgressButton(
            label: 'Try Again',
            icon: Icons.replay_rounded,
            onPressed: () => choose(LevelResultAction.retry),
          );

    // After the last level there is only one way out, so no second button.
    final showBack = !(data.isWin && !hasNextLevel);
    return [
      primary,
      if (showBack) ...[
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            onPressed: () => choose(LevelResultAction.back),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.ink,
              side: const BorderSide(color: AppTheme.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Back to Levels',
              style: khmerText(15, weight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ];
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({required this.isWin});

  final bool isWin;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isWin ? AppTheme.secondaryLight : AppTheme.errorLight,
        ),
        child: Icon(
          isWin ? Icons.emoji_events_rounded : Icons.timer_off_rounded,
          size: 34,
          color: isWin ? AppTheme.warning : AppTheme.error,
        ),
      ),
    );
  }
}

/// Stars that pop in one after another.
class _AnimatedStars extends StatefulWidget {
  const _AnimatedStars({required this.stars});

  final int stars;

  @override
  State<_AnimatedStars> createState() => _AnimatedStarsState();
}

class _AnimatedStarsState extends State<_AnimatedStars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${widget.stars} of 3 stars',
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                child: _star(i),
              ),
          ],
        ),
      ),
    );
  }

  Widget _star(int index) {
    final earned = index < widget.stars;
    // The middle star is larger, like a medal row.
    final size = index == 1 ? 52.0 : 40.0;
    final icon = Icon(
      Icons.star_rounded,
      size: size,
      color: earned ? AppTheme.secondary : AppTheme.border,
    );
    if (!earned) return icon;

    final start = index * 0.22;
    final scale = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        start,
        (start + 0.5).clamp(0.0, 1.0),
        curve: Curves.elasticOut,
      ),
    );
    return ScaleTransition(scale: scale, child: icon);
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.data});

  final LevelResultData data;

  @override
  Widget build(BuildContext context) {
    final progress = data.targetScore <= 0
        ? 1.0
        : (data.totalScore / data.targetScore).clamp(0.0, 1.0);
    final reached = data.reachedTarget;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.canvas,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _ScoreRow(label: 'Pairs matched', value: '${data.pairsMatched}'),
          const SizedBox(height: 8),
          _ScoreRow(label: 'Match score', value: formatNumber(data.matchScore)),
          if (data.isWin) ...[
            const SizedBox(height: 8),
            _ScoreRow(
              label: 'Time bonus',
              value: '+${formatNumber(data.timeBonus)}',
              valueColor: AppTheme.success,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppTheme.border),
          ),
          _ScoreRow(
            label: 'Total score',
            value: formatNumber(data.totalScore),
            emphasized: true,
          ),
          if (data.targetScore > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: AppTheme.border,
                valueColor: AlwaysStoppedAnimation(
                  reached ? AppTheme.success : AppTheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Target ${formatNumber(data.targetScore)}',
                    style: khmerText(12, color: AppTheme.textSecondary),
                  ),
                ),
                if (reached) ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppTheme.success,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Target reached',
                    style: khmerText(
                      12,
                      weight: FontWeight.w600,
                      color: AppTheme.success,
                    ),
                  ),
                ] else
                  Text(
                    '${formatNumber(data.targetScore - data.totalScore)} to go',
                    style: khmerText(12, color: AppTheme.textSecondary),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.label,
    required this.value,
    this.valueColor = AppTheme.ink,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: khmerText(
              emphasized ? 16 : 14,
              weight: emphasized ? FontWeight.w700 : FontWeight.w400,
              color: emphasized ? AppTheme.ink : AppTheme.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: khmerText(
            emphasized ? 22 : 15,
            weight: emphasized ? FontWeight.w800 : FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

/// "Saving…", then what the game earned, or why it was not saved.
class _SaveStatus extends StatelessWidget {
  const _SaveStatus({required this.saved});

  final Future<Map<String, dynamic>?>? saved;

  @override
  Widget build(BuildContext context) {
    final future = saved;
    if (future == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  'Saving your progress…',
                  style: khmerText(13, color: AppTheme.textSecondary),
                ),
              ],
            );
          }

          final data = snapshot.data;
          if (data == null) {
            return const _StatusPill(
              icon: Icons.cloud_off_rounded,
              iconColor: AppTheme.textSecondary,
              background: AppTheme.divider,
              label: 'Not saved · sign in to keep your scores',
            );
          }

          final xp = (data['xp_earned'] as num?)?.toInt() ?? 0;
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatusPill(
                icon: Icons.check_circle_rounded,
                iconColor: AppTheme.success,
                background: AppTheme.successLight,
                label: '+$xp XP saved',
              ),
              if (data['is_new_best'] == true)
                const _StatusPill(
                  icon: Icons.military_tech_rounded,
                  iconColor: AppTheme.warning,
                  background: AppTheme.secondaryLight,
                  label: 'New best!',
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color background;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label, style: khmerText(13, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
