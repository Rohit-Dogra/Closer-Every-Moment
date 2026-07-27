import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/ambient_background.dart';
import '../../core/widgets/couple_bottom_nav.dart';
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
    final compact = MediaQuery.sizeOf(context).width < 360;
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/branding/app_logo.png', width: 28, height: 28),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'CoupleSync',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).appBarTheme.titleTextStyle,
              ),
            ),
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
                  body: const AmbientBackground(child: WatchTogetherScreen()),
                ),
              ),
            ),
          ),
        ],
      ),
      body: AmbientBackground(
        child: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top + kToolbarHeight),
            if (_connectivityHint != null)
              MaterialBanner(
                backgroundColor: Theme.of(context).colorScheme.errorContainer,
                content: Text(
                  _connectivityHint!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                leading: Icon(Icons.wifi_off, color: Theme.of(context).colorScheme.onErrorContainer),
                actions: [
                  TextButton(
                    onPressed: () => context.read<AppState>().setTab(6),
                    child: Text(compact ? 'Set' : 'Settings'),
                  ),
                  TextButton(onPressed: _checkHealth, child: const Text('Retry')),
                ],
              ),
            if (auth.isGuest)
              MaterialBanner(
                content: Text(
                  'Guest mode — previews only.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                leading: const Icon(Icons.explore),
                actions: [
                  TextButton(
                    onPressed: () => auth.signOut(),
                    child: const Text('Exit'),
                  ),
                ],
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: KeyedSubtree(
                  key: ValueKey<int>(tab),
                  child: pages[tab],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CoupleBottomNav(
        selectedIndex: tab,
        onSelected: (i) => context.read<AppState>().setTab(i),
        items: CoupleBottomNav.defaultItems,
      ),
    );
  }
}
