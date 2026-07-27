import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';

class WatchTogetherScreen extends StatefulWidget {
  const WatchTogetherScreen({super.key});

  @override
  State<WatchTogetherScreen> createState() => _WatchTogetherScreenState();
}

class _WatchTogetherScreenState extends State<WatchTogetherScreen> {
  final Stopwatch _sw = Stopwatch();
  Duration _display = Duration.zero;
  bool running = false;
  List<dynamic> upcoming = [];
  Map<String, dynamic>? partnerSession;
  Map<String, dynamic>? selectedMovie;
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tick();
      _loadMovies();
      _pollPartner();
    });
  }

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }

  void _tick() {
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!mounted || !_alive) return false;
      if (running) setState(() => _display = _sw.elapsed);
      return mounted && _alive;
    });
  }

  Future<void> _pollPartner() async {
    final api = context.read<AuthProvider>().api;
    while (_alive && mounted) {
      try {
        final res = await api.get('/api/movies/sync') as Map<String, dynamic>;
        if (mounted) setState(() => partnerSession = res['session'] as Map<String, dynamic>?);
      } catch (_) {}
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }

  Future<void> _loadMovies() async {
    try {
      final res = await context.read<AuthProvider>().api.get('/api/movies/upcoming') as Map<String, dynamic>;
      setState(() => upcoming = (res['results'] as List<dynamic>?) ?? []);
    } catch (_) {}
  }

  Future<void> _pushState(String state, int sec) async {
    if (!mounted) return;
    final movie = selectedMovie;
    try {
      await context.read<AuthProvider>().api.post('/api/movies/sync', {
        'tmdb_id': movie?['id'] ?? 0,
        'title': movie?['title'] ?? 'Watch party',
        'poster_path': movie?['poster_path'],
        'synced_state': state,
        'sync_position_sec': sec,
      });
    } catch (_) {}
    if (AppConfig.useFirebase) {
      final id = context.read<CoupleProvider>().couple?['id']?.toString();
      final uid = context.read<AuthProvider>().devFirebaseUid;
      if (id != null && uid != null) {
        await FirebaseFirestore.instance.collection('couples').doc(id).collection('watch').doc('sync').set({
          'state': state,
          'positionSec': sec,
          'leader': uid,
          'title': movie?['title'],
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }
  }

  void _start() {
    if (!running) {
      _sw.start();
      running = true;
      _pushState('playing', _sw.elapsed.inSeconds);
    }
  }

  void _pause() {
    if (running) {
      _sw.stop();
      running = false;
      _pushState('paused', _sw.elapsed.inSeconds);
    }
  }

  void _reset() {
    _sw.reset();
    running = false;
    setState(() => _display = Duration.zero);
    _pushState('idle', 0);
  }

  @override
  Widget build(BuildContext context) {
    final partnerState = partnerSession?['synced_state'] ?? 'idle';
    final partnerSec = partnerSession?['sync_position_sec'] ?? 0;
    return Container(
      decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Watch together', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _FaceCard(label: 'You', state: running ? 'playing' : 'paused', sec: _display.inSeconds)),
              const SizedBox(width: 12),
              Expanded(child: _FaceCard(label: 'Partner', state: '$partnerState', sec: partnerSec)),
            ],
          ),
          const SizedBox(height: 16),
          PremiumCard(
            child: Column(
              children: [
                Text(
                  '${_display.inMinutes.remainder(60).toString().padLeft(2, '0')}:'
                  '${(_display.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                Text(selectedMovie?['title']?.toString() ?? 'Pick a movie below'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton(onPressed: _start, child: const Text('Play together')),
                    FilledButton.tonal(onPressed: _pause, child: const Text('Pause')),
                    OutlinedButton(onPressed: _reset, child: const Text('Reset')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Choose tonight\'s movie', style: Theme.of(context).textTheme.titleMedium),
          ...upcoming.take(6).map((m) {
            final map = m as Map<String, dynamic>;
            return ListTile(
              leading: const Icon(Icons.movie_filter_outlined),
              title: Text('${map['title']}'),
              subtitle: Text('${map['release_date']}'),
              onTap: () {
                setState(() => selectedMovie = map);
                _pushState('idle', _sw.elapsed.inSeconds);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Selected ${map['title']} — partner will see sync')));
              },
            );
          }),
        ],
      ),
    );
  }
}

class _FaceCard extends StatelessWidget {
  const _FaceCard({required this.label, required this.state, required this.sec});
  final String label;
  final String state;
  final int sec;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(Icons.face_retouching_natural, color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('$state · ${sec}s', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
