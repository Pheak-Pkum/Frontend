import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../features/home/presentation/home_dashboard.dart';
import '../../features/home/presentation/widgets/app_nav_bar.dart';
import '../../providers/app_data.dart';

/// The Home tab: the dashboard above the bottom bar.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) loadAppData(context);
    });
  }

  void _openTab(int index) {
    Navigator.of(context).pushReplacementNamed(AppNavBar.tabRoutes[index]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      bottomNavigationBar: const AppNavBar(currentIndex: 0),
      body: HomeDashboard(
        onOpenLevels: () => _openTab(1),
        onOpenRanking: () =>
            Navigator.of(context).pushNamed(RouteNames.leaderboard),
        onOpenProfile: () => _openTab(2),
      ),
    );
  }
}
