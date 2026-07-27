import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_config.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _apiCtrl;
  bool _testingApi = false;
  bool? _apiOk;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _nameCtrl = TextEditingController(text: auth.displayName);
    _emailCtrl = TextEditingController(text: auth.email ?? '');
    _apiCtrl = TextEditingController(text: ApiConfig.baseUrl);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _apiCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _saveProfile() async {
    final auth = context.read<AuthProvider>();
    await auth.updateProfile(
      name: _nameCtrl.text,
      emailAddress: auth.isGuest ? null : _emailCtrl.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved')),
    );
    setState(() {});
  }

  Future<void> _saveApiUrl() async {
    await ApiConfig.setOverride(_apiCtrl.text);
    setState(() => _apiOk = null);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API URL saved — tap Test connection')),
    );
  }

  Future<void> _testApi() async {
    setState(() {
      _testingApi = true;
      _apiOk = null;
    });
    await ApiConfig.setOverride(_apiCtrl.text);
    final api = context.read<AuthProvider>().api;
    final ok = await api.pingHealth();
    if (!mounted) return;
    setState(() {
      _testingApi = false;
      _apiOk = ok;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Connected to backend' : 'Could not connect — check Wi‑Fi and backend'),
        backgroundColor: ok ? null : Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final app = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final display = auth.displayName.isNotEmpty ? auth.displayName : (auth.isGuest ? 'Guest' : 'Partner');

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            'Settings',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          PremiumCard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: cs.primaryContainer,
                  foregroundColor: cs.onPrimaryContainer,
                  child: Text(
                    _initials(display),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                Text(display, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  auth.email ?? (auth.isGuest ? 'Guest mode — no email' : 'No email'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Chip(
                  avatar: Icon(
                    auth.isGuest ? Icons.explore : Icons.favorite_rounded,
                    size: 18,
                    color: cs.primary,
                  ),
                  label: Text(auth.isGuest ? 'Guest explorer' : 'Couple account'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Profile', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Display name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                if (!auth.isGuest) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _saveProfile,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save profile'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Backend connection', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            'App talks to your Node server (port 4000), not Supabase directly. Supabase is only for the backend database.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _apiCtrl,
                  decoration: InputDecoration(
                    labelText: 'API URL',
                    hintText: 'http://192.168.x.x:4000',
                    prefixIcon: const Icon(Icons.dns_outlined),
                    suffixIcon: _apiOk == null
                        ? null
                        : Icon(
                            _apiOk! ? Icons.check_circle : Icons.error_outline,
                            color: _apiOk! ? Colors.green : cs.error,
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _testingApi ? null : _testApi,
                        child: _testingApi
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Test connection'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saveApiUrl,
                        child: const Text('Save URL'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (auth.isGuest) ...[
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
              title: const Text('Upgrade to couple account'),
              subtitle: const Text('Sign out, then create a couple account from the welcome screen.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => auth.signOut(),
            ),
          ],
          const SizedBox(height: 20),
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          PremiumCard(
            child: Column(
              children: [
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
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => auth.signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'CoupleSync · Closer Every Movement',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: cs.outline),
            ),
          ),
        ],
      ),
    );
  }
}
