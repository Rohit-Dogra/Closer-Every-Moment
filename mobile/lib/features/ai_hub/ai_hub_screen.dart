import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../mood/mood_ai_screen.dart';

class AiHubScreen extends StatelessWidget {
  const AiHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('AI Hub', style: Theme.of(context).textTheme.headlineSmall),
        const Text('Gemini + HuggingFace orchestration lives on the API. Quick actions below.'),
        const SizedBox(height: 16),
        ListTile(
          leading: const Icon(Icons.mood),
          title: const Text('Mood assistant'),
          subtitle: const Text('Open full mood tools'),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Mood AI')),
                body: const MoodAiScreen(),
              ),
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.movie),
          title: const Text('Movie match'),
          subtitle: const Text('Calls /api/movies/ai-pick'),
          onTap: () async {
            final api = context.read<AuthProvider>().api;
            final res = await api.post('/api/movies/ai-pick', {
              'mood': 'cozy',
              'time_of_day': 'night',
              'prefs_a': 'romcom, sci-fi',
              'prefs_b': 'thriller, drama',
            }) as Map<String, dynamic>;
            if (context.mounted) {
              showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('AI pick'),
                  content: SingleChildScrollView(child: Text('${res['suggestion']}')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
                  ],
                ),
              );
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.favorite_outline),
          title: const Text('Relationship tips'),
          onTap: () async {
            final api = context.read<AuthProvider>().api;
            final res = await api.post('/api/ai/tips', {'topic': 'Healthy boundaries'}) as Map<String, dynamic>;
            if (context.mounted) {
              showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  content: Text('${res['text']}'),
                ),
              );
            }
          },
        ),
      ],
    );
  }
}
