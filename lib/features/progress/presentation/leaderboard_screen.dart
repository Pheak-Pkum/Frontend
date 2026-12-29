import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/progress_provider.dart';
import 'widgets/content_width.dart';
import 'widgets/gradient_header.dart';
import 'widgets/leaderboard_widgets.dart';
import 'widgets/progress_styles.dart';

/// Top players, ranked by the sum of their best score on each level.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() {
    return context.read<ProgressProvider>().loadLeaderboard(
      signedIn: context.read<AuthProvider>().isAuthenticated,
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider>();
    final auth = context.watch<AuthProvider>();
    final signedIn = auth.isAuthenticated;

    int? myUserId;
    if (signedIn) {
      myUserId = auth.user?.id;
    } else if (progress.currentGuestUsername != null) {
      for (final entry in progress.leaderboard) {
        if (entry.userId < 0 &&
            entry.username == progress.currentGuestUsername) {
          myUserId = entry.userId;
          break;
        }
      }
    }

    final myRank = progress.myRank;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.canvas,
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    _Header(
                      progress: progress,
                      myUserId: myUserId,
                      onRefresh: _load,
                    ),
                    ContentWidth(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                        child: _Body(
                          progress: progress,
                          signedIn: signedIn,
                          myUserId: myUserId,
                          onRetry: _load,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (myRank?.rank != null)
              ContentWidth(
                child: YourRankBar(
                  rank: myRank!,
                  nudge: rankNudge(myRank, progress.leaderboard),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.progress,
    required this.myUserId,
    required this.onRefresh,
  });

  final ProgressProvider progress;
  final int? myUserId;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final loading = progress.isLoadingLeaderboard;

    return GradientHeader(
      child: ContentWidth(
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, top + 6, 8, 26),
          child: Column(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: canPop
                        ? const BackButton(color: Colors.white)
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      'Leaderboard',
                      textAlign: TextAlign.center,
                      style: khmerText(
                        20,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: IconButton(
                      onPressed: loading ? null : onRefresh,
                      tooltip: 'Refresh',
                      color: Colors.white,
                      disabledColor: Colors.white.withValues(alpha: 0.4),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ),
                ],
              ),
              Text(
                'Best score on every level, added up',
                textAlign: TextAlign.center,
                style: khmerText(
                  13,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              // Without a board yet: a spinner where the podium will be, or,
              // when loading failed, nothing (the error and retry sit below).
              if (progress.hasLeaderboard) ...[
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: LeaderboardPodium(
                    entries: progress.leaderboard.take(3).toList(),
                    myUserId: myUserId,
                  ),
                ),
              ] else if (progress.leaderboardError == null)
                const SizedBox(
                  height: 252,
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.progress,
    required this.signedIn,
    required this.myUserId,
    required this.onRetry,
  });

  final ProgressProvider progress;
  final bool signedIn;
  final int? myUserId;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final entries = progress.leaderboard;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!signedIn) ...[
          const LeaderboardGuestBanner(),
          const SizedBox(height: 16),
        ],
        if (!progress.hasLeaderboard)
          if (progress.leaderboardError != null)
            ErrorState(message: progress.leaderboardError!, onRetry: onRetry)
          else
            const SizedBox.shrink()
        else if (entries.isEmpty) ...[
          const LeaderboardEmpty(),
          const LeaderboardTipsCard(),
        ] else if (entries.length <= 3) ...[
          LeaderboardOpenSpotsCard(playerCount: entries.length),
          const SizedBox(height: 14),
          const LeaderboardTipsCard(),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Other players',
              style: khmerText(15, weight: FontWeight.w800),
            ),
          ),
          for (final (index, entry) in entries.skip(3).indexed)
            LeaderboardRow(
              entry: entry,
              isMe: entry.userId == myUserId,
              index: index,
            ),
        ],
      ],
    );
  }
}
