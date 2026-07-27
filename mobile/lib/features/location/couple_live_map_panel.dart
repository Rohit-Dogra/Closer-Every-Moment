import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../../services/couple_location_sync.dart';

class CoupleLiveMapPanel extends StatefulWidget {
  const CoupleLiveMapPanel({super.key});

  @override
  State<CoupleLiveMapPanel> createState() => _CoupleLiveMapPanelState();
}

class _CoupleLiveMapPanelState extends State<CoupleLiveMapPanel> {
  final _mapController = MapController();
  CoupleLocationSync? _sync;
  CoupleLiveSnapshot? _snap;
  ll.LatLng? _myPos;
  bool _sharing = false;
  bool _loading = true;
  String? _error;
  String? _linkedKey;

  String? _myUid(AuthProvider auth) =>
      AppConfig.useFirebase ? auth.user?.uid : auth.devFirebaseUid;

  String? _partnerFirebaseUid(AuthProvider auth, CoupleProvider cp) {
    final one = cp.partners?['one'] as Map<String, dynamic>?;
    final two = cp.partners?['two'] as Map<String, dynamic>?;
    final me = _myUid(auth);
    if (me == null) return null;
    final u1 = one?['firebase_uid']?.toString();
    final u2 = two?['firebase_uid']?.toString();
    if (u1 == me) return u2;
    if (u2 == me) return u1;
    return u2 ?? u1;
  }

  String _linkKey(CoupleProvider cp) =>
      '${cp.couple?['id']}_${cp.partners?['two']?['id']}_${cp.partners?['one']?['firebase_uid']}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cp = context.read<CoupleProvider>();
    final key = _linkKey(cp);
    if (_linkedKey != null && _linkedKey != key && !_loading) {
      _linkedKey = key;
      _init();
    }
  }

  Future<void> _init() async {
    final auth = context.read<AuthProvider>();
    final cp = context.read<CoupleProvider>();
    _linkedKey = _linkKey(cp);
    final coupleId = cp.couple?['id']?.toString() ?? '';
    final uid = _myUid(auth);

    _sync?.dispose();
    _sync = null;

    if (coupleId.isEmpty || uid == null) {
      setState(() {
        _loading = false;
        _error = 'Couple account se login karo.';
      });
      return;
    }

    if (!cp.isLinked) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }

    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }

    _sync = CoupleLocationSync(
      api: auth.api,
      coupleId: coupleId,
      myUserId: uid,
      partnerFirebaseUid: _partnerFirebaseUid(auth, cp),
    );

    try {
      final pos = await Geolocator.getCurrentPosition();
      _myPos = ll.LatLng(pos.latitude, pos.longitude);
    } catch (_) {}

    _sync!.startPolling((s) {
      if (!mounted) return;
      if (s.me?.latitude != null && s.me?.longitude != null) {
        _myPos = ll.LatLng(s.me!.latitude!, s.me!.longitude!);
      }
      setState(() => _snap = s);
      _fitBounds();
    });

    try {
      final s = await _sync!.fetchSnapshot();
      if (mounted) setState(() => _snap = s);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _sync?.dispose();
    super.dispose();
  }

  void _fitBounds() {
    final points = <ll.LatLng>[];
    if (_myPos != null) points.add(_myPos!);
    final p = _snap?.partner;
    if (p?.sharing == true && p?.latitude != null && p?.longitude != null) {
      points.add(ll.LatLng(p!.latitude!, p.longitude!));
    }
    if (points.isEmpty) return;
    if (points.length == 1) {
      _mapController.move(points.first, 14);
      return;
    }
    final bounds = LatLngBounds.fromPoints(points);
    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(56)),
    );
  }

  Future<void> _toggleShare() async {
    final sync = _sync;
    if (sync == null) return;
    final app = context.read<AppState>();
    if (!_sharing) {
      final ok = await sync.ensurePermission();
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission allow karo (Settings → App permissions)')),
          );
        }
        return;
      }
      await sync.startSharing(
        homeLat: app.homeLat,
        homeLng: app.homeLng,
        workLat: app.workLat,
        workLng: app.workLng,
      );
      setState(() => _sharing = true);
    } else {
      await sync.stopSharing();
      setState(() => _sharing = false);
    }
    try {
      final s = await sync.fetchSnapshot();
      if (mounted) setState(() => _snap = s);
    } catch (_) {}
  }

  Future<void> _markHome() async {
    final pos = await Geolocator.getCurrentPosition();
    if (!mounted) return;
    context.read<AppState>().setHome(pos.latitude, pos.longitude);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Home set')));
  }

  List<Marker> _markers(AuthProvider auth) {
    final markers = <Marker>[];
    final meName = auth.displayName.isNotEmpty ? auth.displayName : 'You';
    if (_myPos != null) {
      markers.add(
        Marker(
          point: _myPos!,
          width: 44,
          height: 44,
          child: _Pin(label: meName.substring(0, 1), color: AppColors.rose),
        ),
      );
    }
    final p = _snap?.partner;
    if (p?.sharing == true && p?.latitude != null && p?.longitude != null) {
      final name = p!.displayName.isNotEmpty ? p.displayName : 'P';
      markers.add(
        Marker(
          point: ll.LatLng(p.latitude!, p.longitude!),
          width: 44,
          height: 44,
          child: _Pin(label: name.substring(0, 1), color: Colors.blue),
        ),
      );
    }
    return markers;
  }

  List<Polyline> _polylines() {
    final p = _snap?.partner;
    if (_myPos == null || p?.sharing != true || p?.latitude == null) return [];
    return [
      Polyline(
        points: [_myPos!, ll.LatLng(p!.latitude!, p.longitude!)],
        color: AppColors.rose.withValues(alpha: 0.75),
        strokeWidth: 4,
      ),
    ];
  }

  List<CircleMarker> _circles() {
    final p = _snap?.partner;
    if (p?.sharing != true || p?.latitude == null) return [];
    return [
      CircleMarker(
        point: ll.LatLng(p!.latitude!, p.longitude!),
        radius: 40,
        useRadiusInMeter: true,
        color: AppColors.coral.withValues(alpha: 0.15),
        borderColor: AppColors.coral.withValues(alpha: 0.5),
        borderStrokeWidth: 2,
      ),
    ];
  }

  String _formatDuration(DateTime? since) {
    if (since == null) return '—';
    final d = DateTime.now().difference(since);
    if (d.inHours >= 1) return '${d.inHours} hr ${d.inMinutes % 60} min';
    if (d.inMinutes >= 1) return '${d.inMinutes} min';
    return 'Just arrived';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cp = context.watch<CoupleProvider>();
    final partner = _snap?.partner;
    final dist = _snap?.distanceKm;
    final initial = _myPos ?? const ll.LatLng(28.6139, 77.2090);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!cp.isLinked) {
      return _PlaceholderMap(
        message: 'Pehle partner connect karo (neeche code / Join).\nPhir dono phones par "Share my location" dabao.',
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initial,
              initialZoom: 13,
              onMapReady: _fitBounds,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.couple.companion',
              ),
              CircleLayer(circles: _circles()),
              PolylineLayer(polylines: _polylines()),
              MarkerLayer(markers: _markers(auth)),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: _GlassBar(
              child: Row(
                children: [
                  Icon(Icons.map_outlined, color: Theme.of(context).colorScheme.primary, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Live map',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          dist != null ? '${dist.toStringAsFixed(1)} km apart' : 'Share location to see distance',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null)
            Positioned(
              top: 72,
              left: 16,
              right: 16,
              child: Material(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(_error!, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onErrorContainer)),
                ),
              ),
            ),
          Positioned(
            right: 12,
            bottom: 120,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'home_anchor',
                  onPressed: _markHome,
                  child: const Icon(Icons.home_outlined),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'locate',
                  onPressed: _fitBounds,
                  child: const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: _PartnerStatusCard(
              name: partner?.displayName ?? cp.partnerDisplayName(_myUid(auth)) ?? 'Partner',
              placeLabel: partner?.placeLabel ?? (partner?.sharing == true ? 'Live' : 'Not sharing'),
              duration: _formatDuration(partner?.atPlaceSince),
              battery: partner?.batteryPct,
              sharing: partner?.sharing == true,
              updatedAt: partner?.updatedAt,
              onShareToggle: _toggleShare,
              sharingSelf: _sharing,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderMap extends StatelessWidget {
  const _PlaceholderMap({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            AppColors.peach.withValues(alpha: 0.25),
            AppColors.cream,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.2)),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.map_outlined, size: 48, color: AppColors.coral.withValues(alpha: 0.7)),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
          ),
          child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ),
        const Icon(Icons.arrow_drop_down, color: Colors.black54, size: 28),
      ],
    );
  }
}

class _GlassBar extends StatelessWidget {
  const _GlassBar({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
      elevation: 4,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: child),
    );
  }
}

class _PartnerStatusCard extends StatelessWidget {
  const _PartnerStatusCard({
    required this.name,
    required this.placeLabel,
    required this.duration,
    required this.sharing,
    required this.sharingSelf,
    required this.onShareToggle,
    this.battery,
    this.updatedAt,
  });

  final String name;
  final String placeLabel;
  final String duration;
  final bool sharing;
  final bool sharingSelf;
  final int? battery;
  final DateTime? updatedAt;
  final VoidCallback onShareToggle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final initials = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';
    final timeFmt = updatedAt != null ? DateFormat.jm().format(updatedAt!.toLocal()) : '';

    return Material(
      color: cs.surface,
      elevation: 8,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: cs.primaryContainer,
                  foregroundColor: cs.onPrimaryContainer,
                  child: Text(initials, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sharing ? '$name · $placeLabel' : name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        sharing ? 'Stay $duration' : 'Dono phones par Share live dabao',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (battery != null)
                  Text('$battery%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
            if (timeFmt.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Updated $timeFmt', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.outline)),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onShareToggle,
              icon: Icon(sharingSelf ? Icons.location_disabled : Icons.share_location_rounded),
              label: Text(sharingSelf ? 'Stop sharing' : 'Share my location live'),
            ),
          ],
        ),
      ),
    );
  }
}
