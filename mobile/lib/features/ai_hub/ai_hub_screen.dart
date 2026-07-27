import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/auth_provider.dart';
import '../mood/mood_ai_screen.dart';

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
    return Container(
      decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Love assistant', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const Text('Powered by Claude (Anthropic) on your backend'),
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
                  body: const MoodAiScreen(),
                ),
              ),
            ),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          if (_output != null) ...[
            const SizedBox(height: 12),
            PremiumCard(child: SelectableText(_output!, style: const TextStyle(height: 1.45))),
          ],
        ],
      ),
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
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
