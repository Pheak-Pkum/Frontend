import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../features/home/presentation/widgets/app_nav_bar.dart';
import '../../features/progress/domain/progress_models.dart';
import '../../features/progress/presentation/widgets/content_width.dart';
import '../../features/progress/presentation/widgets/gradient_header.dart';
import '../../features/progress/presentation/widgets/motion.dart';
import '../../features/progress/presentation/widgets/player_avatar.dart';
import '../../features/progress/presentation/widgets/player_progress_section.dart';
import '../../features/progress/presentation/widgets/progress_styles.dart';
import '../../features/progress/presentation/widgets/stat_tile.dart';
import '../../features/progress/presentation/widgets/tip_row.dart';
import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../providers/progress_provider.dart';
import '../../core/storage/guest_storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final game = context.read<GameProvider>();
      final progress = context.read<ProgressProvider>();
      if (context.read<AuthProvider>().isAuthenticated) {
        game.loadStats();
        progress.loadProgress();
        progress.loadLeaderboard(signedIn: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      bottomNavigationBar: const AppNavBar(currentIndex: 2),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Consumer<AuthProvider>(
          builder: (context, auth, child) {
            if (!auth.isAuthenticated) return const _GuestProfile();
            return _PlayerProfile(auth: auth);
          },
        ),
      ),
    );
  }
}

/// The signed-in player's header, stats, progress and log-out button.
class _PlayerProfile extends StatelessWidget {
  const _PlayerProfile({required this.auth});

  final AuthProvider auth;

  Future<void> _refresh(BuildContext context) async {
    final game = context.read<GameProvider>();
    final progress = context.read<ProgressProvider>();
    await Future.wait([
      game.loadStats(),
      progress.loadProgress(),
      progress.loadLeaderboard(signedIn: true),
    ]);
  }

  Future<void> _logOut(BuildContext context) async {
    await auth.logout();
    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.user;
    // Saved stats are fresher than the profile captured at sign-in.
    final stats = context.watch<GameProvider>().stats;
    final rank = context.watch<ProgressProvider>().myRank;
    final name = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : user?.username ?? 'Player';
    final xp = stats?.totalXP ?? user?.totalXP ?? user?.xp ?? 0;

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _ProfileHeader(
            name: name,
            email: user?.email ?? '',
            xp: xp,
            rank: rank,
          ),
          // Pulled up so the stats float over the header's edge.
          Transform.translate(
            offset: const Offset(0, -36),
            child: ContentWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeSlideIn(
                      child: Row(
                        children: [
                          Expanded(
                            child: StatTile(
                              icon: Icons.sports_esports_rounded,
                              color: AppTheme.primary,
                              value:
                                  stats?.gamesPlayed ?? user?.gamesPlayed ?? 0,
                              label: 'Games played',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatTile(
                              icon: Icons.bolt_rounded,
                              color: const Color(0xFF7C5CE8),
                              value: xp,
                              label: 'Total XP',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatTile(
                              icon: Icons.emoji_events_rounded,
                              color: const Color(0xFFF59E0B),
                              value: stats?.totalScore ?? user?.totalScore ?? 0,
                              label: 'Total score',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 12),
                            child: Text(
                              'Your progress',
                              style: khmerText(18, weight: FontWeight.w800),
                            ),
                          ),
                          const PlayerProgressSection(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 220),
                      child: _LogOutButton(
                        onPressed: auth.isLoading
                            ? null
                            : () => _logOut(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar, name, email, tier and rank on the brand gradient.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.email,
    required this.xp,
    this.rank,
  });

  final String name;
  final String email;
  final int xp;
  final MyRank? rank;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final tier = PlayerTier.progressFor(xp).tier;
    final place = rank?.rank;
    final players = rank?.totalPlayers ?? 0;

    return GradientHeader(
      watermark: 'ខ្ញុំ',
      child: ContentWidth(
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, top + 6, 8, 60),
          child: Column(
            children: [
              const _TitleBar(),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.25),
                  boxShadow: softShadow(opacity: 0.18, blur: 24, y: 8),
                ),
                child: PlayerAvatar(name: name, size: 88, solid: true),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: khmerText(
                    24,
                    weight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
              ),
              if (email.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
                  child: Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: khmerText(
                      13.5,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeaderChip(
                    icon: Icons.workspace_premium_rounded,
                    label: tier.name,
                  ),
                  if (place != null)
                    _HeaderChip(
                      icon: Icons.emoji_events_rounded,
                      label: players > 0
                          ? 'Rank #$place of $players'
                          : 'Rank #$place',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Profile", centred, with a back button when the page was pushed.
class _TitleBar extends StatelessWidget {
  const _TitleBar();

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;

    return Row(
      children: [
        SizedBox(
          width: 48,
          child: canPop ? const BackButton(color: Colors.white) : null,
        ),
        Expanded(
          child: Text(
            'Profile',
            textAlign: TextAlign.center,
            style: khmerText(18, weight: FontWeight.w800, color: Colors.white),
          ),
        ),
        const SizedBox(width: 48, height: 48),
      ],
    );
  }
}

/// A small frosted label on the header.
class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFFFFD66B)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: khmerText(
                13,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A full-width, soft red button.
class _LogOutButton extends StatelessWidget {
  const _LogOutButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: AppTheme.errorLight,
        foregroundColor: AppTheme.error,
        disabledBackgroundColor: AppTheme.errorLight.withValues(alpha: 0.6),
        disabledForegroundColor: AppTheme.error.withValues(alpha: 0.45),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: khmerText(15, weight: FontWeight.w700),
      ),
      icon: const Icon(Icons.logout_rounded, size: 20),
      label: const Text('Log out'),
    );
  }
}

/// Nobody is signed in: an invitation on the header and what signing in gives.
class _GuestProfile extends StatelessWidget {
  const _GuestProfile();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          watermark: 'ខ្ញុំ',
          child: ContentWidth(
            child: Padding(
              padding: EdgeInsets.fromLTRB(8, top + 6, 8, 30),
              child: Column(
                children: [
                  const _TitleBar(),
                  const SizedBox(height: 10),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      size: 52,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Playing as a guest',
                    textAlign: TextAlign.center,
                    style: khmerText(
                      24,
                      weight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FutureBuilder<String>(
                    future: GuestStorageService().getOrCreateGuestId(),
                    builder: (context, snapshot) {
                      final guestId = snapshot.data;
                      if (guestId == null) return const SizedBox.shrink();
                      final prefix = guestId.length >= 6
                          ? guestId.substring(0, 6)
                          : guestId;
                      return _HeaderChip(
                        icon: Icons.badge_rounded,
                        label: 'ID: Guest $prefix',
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Sign in to view your profile and keep your progress.',
                      textAlign: TextAlign.center,
                      style: khmerText(
                        14,
                        color: Colors.white.withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () =>
                        Navigator.of(context)
                            .pushNamedAndRemoveUntil('/login', (_) => false),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.login_rounded, size: 20),
                    label: Text(
                      'Sign in',
                      style: khmerText(
                        15,
                        weight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const ContentWidth(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: FadeSlideIn(child: _WhySignInCard()),
          ),
        ),
      ],
    );
  }
}

class _WhySignInCard extends StatelessWidget {
  const _WhySignInCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      decoration: floatingCard(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Why sign in?', style: khmerText(15.5, weight: FontWeight.w800)),
          const SizedBox(height: 12),
          const TipRow(
            icon: Icons.star_rounded,
            color: Color(0xFFFFB020),
            text: 'Keep your stars and best score on every level.',
          ),
          const TipRow(
            icon: Icons.workspace_premium_rounded,
            color: AppTheme.primary,
            text: 'Earn XP and rise from Beginner to Master.',
          ),
          const TipRow(
            icon: Icons.leaderboard_rounded,
            color: AppTheme.success,
            text: 'Get your own place on the leaderboard.',
          ),
        ],
      ),
    );
  }
}
