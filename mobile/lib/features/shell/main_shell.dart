import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../../services/api_service.dart';
import '../ai_hub/ai_hub_screen.dart';
import '../finance/finance_dashboard_screen.dart';
import '../home/home_screen.dart';
import '../memories/memories_timeline_screen.dart';
import '../movies/watch_together_screen.dart';
import '../partner/partner_screen.dart';
import '../settings/settings_screen.dart';
import '../travel/travel_planner_screen.dart';
import '../../services/live_location_service.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  String? _connectivityHint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
      _checkHealth();
    });
  }

  Future<void> _checkHealth() async {
    final auth = context.read<AuthProvider>();
    try {
      await auth.api.get('/health');
      if (mounted) setState(() => _connectivityHint = null);
    } on ApiException catch (e) {
      if (mounted) setState(() => _connectivityHint = e.message);
    } catch (e) {
      if (mounted) setState(() => _connectivityHint = e.toString());
    }
  }

  Future<void> _bootstrap() async {
    final auth = context.read<AuthProvider>();
    if (auth.isGuest) return;
    try {
      await auth.api.post('/api/auth/register', {
        'display_name': auth.displayName.isNotEmpty ? auth.displayName : 'Partner',
        'email': auth.email,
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
      final uid = auth.devFirebaseUid;
      if (coupleId != null && uid != null) {
        await LiveLocationService.setOnline(coupleId, uid, true);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tab = context.watch<AppState>().tabIndex;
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/branding/app_logo.png', width: 32, height: 32),
            const SizedBox(width: 8),
            const Text('CoupleSync'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Watch together',
            icon: const Icon(Icons.slow_motion_video_outlined),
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
      body: Column(
        children: [
          if (_connectivityHint != null)
            MaterialBanner(
              backgroundColor: Theme.of(context).colorScheme.errorContainer,
              content: Text(_connectivityHint!, maxLines: 4, overflow: TextOverflow.ellipsis),
              leading: Icon(Icons.wifi_off, color: Theme.of(context).colorScheme.onErrorContainer),
              actions: [
                TextButton(
                  onPressed: () => context.read<AppState>().setTab(6),
                  child: const Text('Settings'),
                ),
                TextButton(onPressed: _checkHealth, child: const Text('Retry')),
              ],
            ),
          if (auth.isGuest)
            MaterialBanner(
              content: const Text('Guest mode — couple features are read-only previews.'),
              leading: const Icon(Icons.explore),
              actions: [
                TextButton(
                  onPressed: () => auth.signOut(),
                  child: const Text('Exit guest'),
                ),
              ],
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: pages[tab],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => context.read<AppState>().setTab(i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite_rounded), label: 'Partner'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Finance'),
          NavigationDestination(icon: Icon(Icons.flight_takeoff_outlined), selectedIcon: Icon(Icons.flight_takeoff), label: 'Travel'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'AI'),
          NavigationDestination(icon: Icon(Icons.photo_library_outlined), selectedIcon: Icon(Icons.photo_library_rounded), label: 'Memories'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Settings'),
        ],
      ),
    );
  }
}
