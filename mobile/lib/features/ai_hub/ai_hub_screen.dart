import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/auth_provider.dart';
import '../mood/mood_ai_screen.dart';
import '../../core/widgets/ambient_background.dart';

class AiHubScreen extends StatefulWidget {
  const AiHubScreen({super.key});

  @override
  State<AiHubScreen> createState() => _AiHubScreenState();
}

class _AiHubScreenState extends State<AiHubScreen> {
  String? _output;
  bool _busy = false;

  Future<void> _run(String key, Future<dynamic> Function() call) async {
    setState(() {
      _busy = true;
      _output = null;
    });
    try {
      final res = await call();
      if (res is Map<String, dynamic>) {
        setState(() => _output = res[key]?.toString() ?? res['gemini_analysis']?.toString());
      } else {
        setState(() => _output = '$res');
      }
    } catch (e) {
      setState(() => _output = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<AuthProvider>().api;
    final padding = R.pagePadding(context);

    return ListView(
      padding: padding,
      children: [
        Text('Love assistant', style: Theme.of(context).textTheme.headlineSmall),
        Text(
          'Powered by AI on your backend',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        _ActionTile(
          icon: Icons.format_quote_rounded,
          title: 'Daily shayari',
          onTap: _busy ? null : () => _run('text', () => api.post('/api/ai/shayari', {'context': 'missing you today'})),
        ),
        _ActionTile(
          icon: Icons.favorite_outline,
          title: 'Romantic message',
          onTap: _busy ? null : () => _run('text', () => api.post('/api/ai/tips', {'topic': 'Good morning love message'})),
        ),
        _ActionTile(
          icon: Icons.healing_outlined,
          title: 'Sorry / apology text',
          onTap: _busy ? null : () => _run('text', () => api.post('/api/ai/sorry', {'context': 'I was late'})),
        ),
        _ActionTile(
          icon: Icons.movie_outlined,
          title: 'Movie night pick',
          onTap: _busy ? null : () => _run('suggestion', () => api.post('/api/movies/ai-pick', {
                'mood': 'cozy',
                'time_of_day': 'night',
                'prefs_a': 'romance',
                'prefs_b': 'comedy',
              })),
        ),
        _ActionTile(
          icon: Icons.mood,
          title: 'Mood coach (full)',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Mood AI')),
                body: const AmbientBackground(child: MoodAiScreen()),
              ),
            ),
          ),
        ),
        if (_busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (_output != null) ...[
          const SizedBox(height: 12),
          PremiumCard(child: SelectableText(_output!, style: const TextStyle(height: 1.5))),
        ],
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            decoration: AppTheme.glassCard(context),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
