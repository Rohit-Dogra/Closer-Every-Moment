import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../providers/auth_provider.dart';

class MoodAiScreen extends StatefulWidget {
  const MoodAiScreen({super.key});

  @override
  State<MoodAiScreen> createState() => _MoodAiScreenState();
}

class _MoodAiScreenState extends State<MoodAiScreen> {
  double mood = 2; // 0 sad 1 upset 2 happy 3 angry mapping
  final _note = TextEditingController();
  Map<String, dynamic>? response;
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool listening = false;

  String get _label {
    if (mood <= 0.5) return 'Sad';
    if (mood <= 1.5) return 'Upset';
    if (mood <= 2.5) return 'Happy';
    return 'Angry';
  }

  Future<void> _analyze() async {
    final api = context.read<AuthProvider>().api;
    final res = await api.post('/api/ai/mood', {
      'label': _label,
      'note': _note.text,
    }) as Map<String, dynamic>;
    setState(() => response = res);
  }

  Future<void> _shayari() async {
    final api = context.read<AuthProvider>().api;
    final res = await api.post('/api/ai/shayari', {'context': _note.text}) as Map<String, dynamic>;
    setState(() => response = {'gemini': res['text']});
  }

  Future<void> _sorry() async {
    final api = context.read<AuthProvider>().api;
    final res = await api.post('/api/ai/sorry', {'context': _note.text}) as Map<String, dynamic>;
    setState(() => response = {'gemini': res['text']});
  }

  Future<void> _listen() async {
    final ok = await _speech.initialize();
    if (!ok) return;
    setState(() => listening = true);
    _speech.listen(
      onResult: (r) => _note.text = r.recognizedWords,
    );
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Mood AI', style: Theme.of(context).textTheme.headlineSmall),
        const Text('Gemini + HuggingFace emotion/sentiment (server). Optional voice note.'),
        const SizedBox(height: 16),
        Text(_label, style: Theme.of(context).textTheme.titleLarge),
        Slider(
          value: mood,
          min: 0,
          max: 3,
          divisions: 3,
          label: _label,
          onChanged: (v) => setState(() => mood = v),
        ),
        TextField(
          controller: _note,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'What is on your heart?',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.tonal(
              onPressed: listening ? null : _listen,
              child: Text(listening ? 'Listening…' : 'Voice'),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () {
                _speech.stop();
                setState(() => listening = false);
              },
              icon: const Icon(Icons.stop),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(onPressed: _analyze, child: const Text('Analyze mood')),
            OutlinedButton(onPressed: _shayari, child: const Text('Shayari')),
            OutlinedButton(onPressed: _sorry, child: const Text('Sorry message')),
          ],
        ),
        if (response != null) ...[
          const SizedBox(height: 20),
          Text(response.toString(), style: const TextStyle(height: 1.35)),
        ],
      ],
    );
  }
}
