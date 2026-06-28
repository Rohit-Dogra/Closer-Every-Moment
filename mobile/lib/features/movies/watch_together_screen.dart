import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';

/// Synced timer + TMDB discovery via REST API.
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
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tick();
      _loadMovies();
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
      if (running) {
        setState(() => _display = _sw.elapsed);
      }
      return mounted && _alive;
    });
  }

  Future<void> _loadMovies() async {
    try {
      final api = context.read<AuthProvider>().api;
      final res = await api.get('/api/movies/upcoming') as Map<String, dynamic>;
      setState(() => upcoming = (res['results'] as List<dynamic>?) ?? []);
    } catch (_) {}
  }

  DocumentReference<Map<String, dynamic>>? _ref(BuildContext context) {
    if (!AppConfig.useFirebase) return null;
    final id = context.read<CoupleProvider>().couple?['id']?.toString();
    if (id == null) return null;
    return FirebaseFirestore.instance.collection('couples').doc(id).collection('watch').doc('sync');
  }

  Future<void> _pushState(String state, int sec) async {
    if (!mounted) return;
    final ref = _ref(context);
    final uid = context.read<AuthProvider>().user?.uid;
    if (AppConfig.useFirebase && ref != null && uid != null) {
      await ref.set({
        'state': state,
        'positionSec': sec,
        'leader': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    if (!mounted) return;
    try {
      await context.read<AuthProvider>().api.post('/api/movies/sync', {
        'tmdb_id': 0,
        'title': 'Session',
        'synced_state': state,
        'sync_position_sec': sec,
      });
    } catch (_) {}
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
    final ref = _ref(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Watch together', style: Theme.of(context).textTheme.headlineSmall),
        const Text(
          AppConfig.useFirebase
              ? 'Timer syncs via Firestore + MySQL session row.'
              : 'Firebase off — local timer only; MySQL sync still works when you tap Start.',
        ),
        const SizedBox(height: 16),
        Text(
          '${_display.inMinutes.remainder(60).toString().padLeft(2, '0')}:'
          '${(_display.inSeconds % 60).toString().padLeft(2, '0')}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton(onPressed: _start, child: const Text('Start together')),
            const SizedBox(width: 8),
            FilledButton.tonal(onPressed: _pause, child: const Text('Pause')),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: _reset, child: const Text('Reset')),
          ],
        ),
        if (ref != null)
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: ref.snapshots(),
            builder: (context, snap) {
              final d = snap.data?.data();
              if (d == null) return const SizedBox.shrink();
              return Text('Partner state: ${d['state']} @ ${d['positionSec']}s');
            },
          ),
        const Divider(height: 32),
        Text('Upcoming (TMDB)', style: Theme.of(context).textTheme.titleMedium),
        ...upcoming.take(8).map(
              (m) => ListTile(
                leading: const Icon(Icons.movie_filter),
                title: Text('${m['title']}'),
                subtitle: Text('${m['release_date']}'),
              ),
            ),
      ],
    );
  }
}
