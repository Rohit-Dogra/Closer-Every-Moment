import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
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
  GoogleMapController? _mapCtrl;
  CoupleLocationSync? _sync;
  CoupleLiveSnapshot? _snap;
  LatLng? _myPos;
  bool _sharing = false;
  bool _loading = true;
  String? _error;

  String? _myUid(AuthProvider auth) =>
      AppConfig.useFirebase ? auth.user?.uid : auth.devFirebaseUid;

  String? _partnerFirebaseUid(AuthProvider auth, CoupleProvider cp) {
    final one = cp.partners?['one'] as Map<String, dynamic>?;
    final two = cp.partners?['two'] as Map<String, dynamic>?;
    final me = _myUid(auth);
    if (one == null || me == null) return two?['firebase_uid']?.toString();
    final u1 = one['firebase_uid']?.toString();
    final u2 = two?['firebase_uid']?.toString();
    if (u1 == me) return u2;
    if (u2 == me) return u1;
    return u2 ?? u1;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final auth = context.read<AuthProvider>();
    final cp = context.read<CoupleProvider>();
    final coupleId = cp.couple?['id']?.toString() ?? '';
    final uid = _myUid(auth);
    if (coupleId.isEmpty || uid == null) {
      setState(() {
        _loading = false;
        _error = 'Create a couple account to share location.';
      });
      return;
    }

    _sync = CoupleLocationSync(
      api: auth.api,
      coupleId: coupleId,
      myUserId: uid,
      partnerFirebaseUid: _partnerFirebaseUid(auth, cp),
    );

    try {
      final pos = await Geolocator.getCurrentPosition();
      _myPos = LatLng(pos.latitude, pos.longitude);
    } catch (_) {}

    _sync!.startPolling((s) {
      if (!mounted) return;
      if (s.me?.latitude != null && s.me?.longitude != null) {
        _myPos = LatLng(s.me!.latitude!, s.me!.longitude!);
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
    _mapCtrl?.dispose();
    super.dispose();
  }

  Future<void> _fitBounds() async {
    final ctrl = _mapCtrl;
    if (ctrl == null) return;
    final points = <LatLng>[];
    if (_myPos != null) points.add(_myPos!);
    final p = _snap?.partner;
    if (p?.sharing == true && p?.latitude != null && p?.longitude != null) {
      points.add(LatLng(p!.latitude!, p.longitude!));
    }
    final me = _snap?.me;
    if (me?.sharing == true && me?.latitude != null && me?.longitude != null) {
      points.add(LatLng(me!.latitude!, me.longitude!));
    }
    if (points.length < 2) {
      if (points.isNotEmpty) {
        await ctrl.animateCamera(CameraUpdate.newLatLngZoom(points.first, 14));
      }
      return;
    }
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;
    for (final pt in points) {
      minLat = minLat < pt.latitude ? minLat : pt.latitude;
      maxLat = maxLat > pt.latitude ? maxLat : pt.latitude;
      minLng = minLng < pt.longitude ? minLng : pt.longitude;
      maxLng = maxLng > pt.longitude ? maxLng : pt.longitude;
    }
    await ctrl.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - 0.01, minLng - 0.01),
          northeast: LatLng(maxLat + 0.01, maxLng + 0.01),
        ),
        80,
      ),
    );
  }

  Future<void> _toggleShare() async {
    final sync = _sync;
    if (sync == null) return;
    final app = context.read<AppState>();
    if (!_sharing) {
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
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Home set for “at home” label')));
  }

  Set<Marker> _markers(AuthProvider auth) {
    final markers = <Marker>{};
    final meName = auth.displayName.isNotEmpty ? auth.displayName : 'You';
    if (_myPos != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('me'),
          position: _myPos!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
          infoWindow: InfoWindow(title: meName, snippet: _sharing ? 'Sharing live' : 'You'),
        ),
      );
    }
    final p = _snap?.partner;
    if (p?.sharing == true && p?.latitude != null && p?.longitude != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('partner'),
          position: LatLng(p!.latitude!, p.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
            title: p.displayName,
            snippet: p.placeLabel ?? 'Live',
          ),
        ),
      );
    }
    return markers;
  }

  Set<Circle> _circles() {
    final circles = <Circle>{};
    final p = _snap?.partner;
    if (p?.sharing == true && p?.latitude != null && p?.longitude != null) {
      circles.add(
        Circle(
          circleId: const CircleId('partner_pulse'),
          center: LatLng(p!.latitude!, p.longitude!),
          radius: 45,
          fillColor: AppColors.coral.withValues(alpha: 0.15),
          strokeColor: AppColors.coral.withValues(alpha: 0.5),
          strokeWidth: 2,
        ),
      );
    }
    return circles;
  }

  Set<Polyline> _polylines() {
    final p = _snap?.partner;
    if (_myPos == null || p?.sharing != true || p?.latitude == null) return {};
    return {
      Polyline(
        polylineId: const PolylineId('between'),
        points: [_myPos!, LatLng(p!.latitude!, p.longitude!)],
        color: AppColors.rose.withValues(alpha: 0.7),
        width: 3,
        patterns: [PatternItem.dash(20), PatternItem.gap(12)],
      ),
    };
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
    final initial = _myPos ?? const LatLng(28.6139, 77.2090);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: initial, zoom: 13),
            onMapCreated: (c) {
              _mapCtrl = c;
              _fitBounds();
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            markers: _markers(auth),
            circles: _circles(),
            polylines: _polylines(),
            mapToolbarEnabled: false,
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: _GlassBar(
              child: Row(
                children: [
                  Icon(Icons.location_on_rounded, color: Theme.of(context).colorScheme.primary, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Real-time location',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          dist != null ? '${dist.toStringAsFixed(1)} km apart' : 'Share to see distance',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (partner?.speedKmh != null && partner!.speedKmh! > 5)
                    _ChipTag(label: '${partner.speedKmh!.round()} km/h'),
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
              name: partner?.displayName ?? (cp.partners?['two'] == null ? 'Waiting for partner' : 'Partner'),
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

class _ChipTag extends StatelessWidget {
  const _ChipTag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.peach.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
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
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (sharing)
                        Text(
                          'Stay $duration',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        )
                      else
                        Text(
                          'Ask partner to tap Share live',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                if (battery != null)
                  Column(
                    children: [
                      Icon(
                        battery! > 20 ? Icons.battery_std_rounded : Icons.battery_alert_rounded,
                        size: 22,
                        color: battery! > 20 ? Colors.green : cs.error,
                      ),
                      Text('$battery%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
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
              label: Text(sharingSelf ? 'Stop sharing my location' : 'Share my location live'),
            ),
          ],
        ),
      ),
    );
  }
}
