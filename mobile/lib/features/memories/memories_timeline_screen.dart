import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

class MemoriesTimelineScreen extends StatefulWidget {
  const MemoriesTimelineScreen({super.key});

  @override
  State<MemoriesTimelineScreen> createState() => _MemoriesTimelineScreenState();
}

class _MemoriesTimelineScreenState extends State<MemoriesTimelineScreen> {
  List<dynamic> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final api = context.read<AuthProvider>().api;
      final res = await api.get('/api/memories/') as Map<String, dynamic>;
      setState(() {
        items = (res['memories'] as List<dynamic>?) ?? [];
        loading = false;
      });
    } catch (_) {
      setState(() => loading = false);
    }
  }

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery);
    if (x == null) return;
    final api = context.read<AuthProvider>().api;
    // Multipart from mobile: use http.MultipartRequest in a dedicated helper — simplified text-only create:
    await api.post('/api/memories/', {
      'title': 'New moment',
      'body': 'Added from gallery (wire multipart in production)',
      'memory_at': DateTime.now().toIso8601String(),
    });
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Memory row added — enable multipart upload for photos')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Memories', style: Theme.of(context).textTheme.headlineSmall),
            ),
            FilledButton.tonal(
              onPressed: _pickAndUpload,
              child: const Text('Quick add'),
            ),
          ],
        ),
        const Text(
          'Visiting a new place can auto-suggest a card (geofence hook in `MemorySuggestionService`). '
          'Story builder exports are outlined in README.',
        ),
        const SizedBox(height: 12),
        ...items.map(
          (m) => Card(
            child: ListTile(
              title: Text('${m['title']}'),
              subtitle: Text('${m['memory_at']} · ${m['place_name'] ?? ''}'),
              isThreeLine: true,
            ),
          ),
        ),
      ],
    );
  }
}
