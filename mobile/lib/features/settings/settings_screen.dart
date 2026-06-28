import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
        ListTile(
          title: const Text('Account'),
          subtitle: Text(context.watch<AuthProvider>().user?.email ?? ''),
        ),
        ListTile(
          title: const Text('Sign out'),
          trailing: const Icon(Icons.logout),
          onTap: () => context.read<AuthProvider>().signOut(),
        ),
        const Divider(),
        const ListTile(
          title: Text('Android quick tile'),
          subtitle: Text(
            'Add a Quick Settings tile via platform channel (see android/QuickTileBridge.kt in README).',
          ),
        ),
        const ListTile(
          title: Text('Home screen slideshow widget'),
          subtitle: Text('Use home_widget + Firebase Storage URLs (documented in README).'),
        ),
        const ListTile(
          title: Text('API base URL'),
          subtitle: Text('Edit mobile/.env → API_BASE_URL'),
        ),
      ],
    );
  }
}
