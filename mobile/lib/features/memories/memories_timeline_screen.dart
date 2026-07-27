import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_card.dart';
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
    if (context.read<AuthProvider>().isGuest) {
      setState(() => loading = false);
      return;
    }
    setState(() => loading = true);
    try {
      final res = await context.read<AuthProvider>().api.get('/api/memories/') as Map<String, dynamic>;
      setState(() {
        items = (res['memories'] as List<dynamic>?) ?? [];
        loading = false;
      });
    } catch (_) {
      setState(() => loading = false);
    }
  }

  Future<void> _capture(ImageSource source) async {
    if (context.read<AuthProvider>().isGuest) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couple account required to save memories')),
      );
      return;
    }
    final picker = ImagePicker();
    final x = await picker.pickImage(source: source, imageQuality: 85);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final api = context.read<AuthProvider>().api;
    try {
      await api.postMultipart(
        '/api/memories/',
        fields: {
          'title': source == ImageSource.camera ? 'Captured moment' : 'Gallery memory',
          'body': 'Saved from CoupleSync',
          'memory_at': DateTime.now().toIso8601String(),
        },
        fileBytes: bytes,
        filename: x.name,
        mimeType: 'image/jpeg',
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Memory saved')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  List<String> _photoUrls(dynamic memory) {
    final raw = memory['photo_urls'];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String) return [raw];
    return [];
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final photos = <String>[];
    for (final m in items) {
      photos.addAll(_photoUrls(m));
    }

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Our memories', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              ),
              IconButton.filledTonal(
                onPressed: () => _capture(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                tooltip: 'Camera',
              ),
              IconButton.filledTonal(
                onPressed: () => _capture(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                tooltip: 'Gallery',
              ),
            ],
          ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Collage', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemCount: photos.length.clamp(0, 12),
              itemBuilder: (_, i) {
                final url = photos[i];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: url.startsWith('data:')
                      ? Image.memory(
                          base64Decode(url.split(',').last),
                          fit: BoxFit.cover,
                        )
                      : Image.network(url, fit: BoxFit.cover),
                );
              },
            ),
          ],
          const SizedBox(height: 16),
          ...items.map(
            (m) => PremiumCard(
              child: ListTile(
                title: Text('${m['title']}'),
                subtitle: Text('${m['memory_at']}'),
                leading: _photoUrls(m).isNotEmpty
                    ? CircleAvatar(backgroundImage: NetworkImage(_photoUrls(m).first), onBackgroundImageError: (_, __) {})
                    : const CircleAvatar(child: Icon(Icons.favorite)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
