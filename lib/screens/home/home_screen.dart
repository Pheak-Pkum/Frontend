import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../features/home/presentation/home_dashboard.dart';
import '../../features/home/presentation/widgets/app_nav_bar.dart';
import '../../features/levels/presentation/levels_screen.dart';
import '../../features/progress/presentation/leaderboard_screen.dart';
import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../providers/progress_provider.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final game = context.read<GameProvider>();
      final progress = context.read<ProgressProvider>();
      game.loadLevels();
      if (context.read<AuthProvider>().isAuthenticated) {
        game.loadStats();
        progress.loadProgress();
      } else {
        game.clearStats();
        progress.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      bottomNavigationBar: AppNavBar(
        currentIndex: _selectedIndex,
        onSelect: (index) => setState(() => _selectedIndex = index),
      ),
      body: _buildPage(_selectedIndex),
    );
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return _buildHomePage();
      case 1:
        return const LevelsScreen();
      case 2:
        return const LeaderboardScreen();
      case 3:
        return const ProfileScreen();
      default:
        return _buildHomePage();
    }
  }

  Widget _buildHomePage() {
    return HomeDashboard(
      onOpenLevels: () => setState(() => _selectedIndex = 1),
      onOpenRanking: () => setState(() => _selectedIndex = 2),
      onOpenProfile: () => setState(() => _selectedIndex = 3),
    );
  }
}
