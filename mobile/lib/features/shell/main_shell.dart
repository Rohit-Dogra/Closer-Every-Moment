import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../../services/live_location_service.dart';
import '../ai_hub/ai_hub_screen.dart';
import '../finance/finance_dashboard_screen.dart';
import '../home/home_screen.dart';
import '../memories/memories_timeline_screen.dart';
import '../movies/watch_together_screen.dart';
import '../partner/partner_screen.dart';
import '../settings/settings_screen.dart';
import '../travel/travel_planner_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final auth = context.read<AuthProvider>();
    try {
      await auth.api.post('/api/auth/register', {
        'display_name': auth.user?.displayName ?? 'Partner',
        'email': auth.user?.email,
      });
    } catch (_) {}
    try {
      final res = await auth.api.post('/api/couple/create') as Map<String, dynamic>;
      if (!mounted) return;
      context.read<CoupleProvider>().setCouple(
            res['couple'] as Map<String, dynamic>?,
            p: res['partners'] as Map<String, dynamic>?,
          );
      final coupleId = res['couple']?['id']?.toString();
      final uid = auth.user?.uid;
      if (coupleId != null && uid != null) {
        await LiveLocationService.setOnline(coupleId, uid, true);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomeScreen(),
      const PartnerScreen(),
      const FinanceDashboardScreen(),
      const TravelPlannerScreen(),
      const AiHubScreen(),
      const MemoriesTimelineScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Couple Companion'),
        actions: [
          IconButton(
            tooltip: 'Watch together',
            icon: const Icon(Icons.slow_motion_video),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Watch together')),
                  body: const WatchTogetherScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: pages[index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Partner'),
          NavigationDestination(icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: 'Finance'),
          NavigationDestination(icon: Icon(Icons.flight_takeoff_outlined), selectedIcon: Icon(Icons.flight_takeoff), label: 'Travel'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'AI Hub'),
          NavigationDestination(icon: Icon(Icons.photo_library_outlined), selectedIcon: Icon(Icons.photo_library), label: 'Memories'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
