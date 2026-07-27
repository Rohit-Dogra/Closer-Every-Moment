import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final app = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ListTile(
          title: const Text('Account'),
          subtitle: Text(auth.email ?? (auth.isGuest ? 'Guest explorer' : 'Couple member')),
        ),
        if (auth.isGuest)
          ListTile(
            title: const Text('Upgrade to couple account'),
            subtitle: const Text('Sign out of guest, then create a couple account on welcome screen.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => auth.signOut(),
          ),
        ListTile(
          title: const Text('Sign out'),
          trailing: const Icon(Icons.logout_rounded),
          onTap: () => auth.signOut(),
        ),
        const Divider(),
        Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
        RadioListTile<ThemeMode>(
          title: const Text('System theme'),
          value: ThemeMode.system,
          groupValue: app.themeMode,
          onChanged: (v) => app.setThemeMode(v!),
        ),
        RadioListTile<ThemeMode>(
          title: const Text('Light'),
          value: ThemeMode.light,
          groupValue: app.themeMode,
          onChanged: (v) => app.setThemeMode(v!),
        ),
        RadioListTile<ThemeMode>(
          title: const Text('Dark'),
          value: ThemeMode.dark,
          groupValue: app.themeMode,
          onChanged: (v) => app.setThemeMode(v!),
        ),
        const Divider(),
        const ListTile(
          title: Text('API server'),
          subtitle: Text('Set mobile/.env → API_BASE_URL (rebuild APK after change).'),
        ),
        const ListTile(
          title: Text('CoupleSync v1.0'),
          subtitle: Text('Premium modules roll out in updates — Finance, AI, Memories connected to your backend.'),
        ),
      ],
    );
  }
}
