import 'dart:async';
import 'dart:math' as math;

import 'package:battery_plus/battery_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

import '../core/config/app_config.dart';
import 'api_service.dart';
import 'live_location_service.dart';

class LiveLocationPayload {
  LiveLocationPayload({
    required this.displayName,
    this.latitude,
    this.longitude,
    this.sharing = false,
    this.speedKmh,
    this.batteryPct,
    this.placeLabel,
    this.atPlaceSince,
    this.updatedAt,
  });

  final String displayName;
  final double? latitude;
  final double? longitude;
  final bool sharing;
  final double? speedKmh;
  final int? batteryPct;
  final String? placeLabel;
  final DateTime? atPlaceSince;
  final DateTime? updatedAt;

  factory LiveLocationPayload.fromJson(Map<String, dynamic>? j) {
    if (j == null) {
      return LiveLocationPayload(displayName: 'Partner');
    }
    DateTime? parseDt(Object? v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }
    return LiveLocationPayload(
      displayName: (j['display_name'] ?? 'Partner').toString(),
      latitude: j['latitude'] != null ? (j['latitude'] as num).toDouble() : null,
      longitude: j['longitude'] != null ? (j['longitude'] as num).toDouble() : null,
      sharing: j['sharing'] == true,
      speedKmh: j['speed_kmh'] != null ? (j['speed_kmh'] as num).toDouble() : null,
      batteryPct: j['battery_pct'] != null ? (j['battery_pct'] as num).toInt() : null,
      placeLabel: j['place_label'] as String?,
      atPlaceSince: parseDt(j['at_place_since']),
      updatedAt: parseDt(j['updated_at']),
    );
  }
}

class CoupleLiveSnapshot {
  CoupleLiveSnapshot({this.me, this.partner, this.distanceKm});

  final LiveLocationPayload? me;
  final LiveLocationPayload? partner;
  final double? distanceKm;
}

/// Sync live GPS via backend API (dev) or Firestore (Firebase production).
class CoupleLocationSync {
  CoupleLocationSync({
    required this.api,
    required this.coupleId,
    required this.myUserId,
    this.partnerFirebaseUid,
  });

  final ApiService api;
  final String coupleId;
  final String myUserId;
  final String? partnerFirebaseUid;

  LiveLocationService? _firestoreSvc;
  StreamSubscription<Position>? _posSub;
  Timer? _apiPoll;
  final _battery = Battery();

  bool sharing = false;
  String? _lastPlaceLabel;
  DateTime? _atPlaceSince;

  Future<bool> ensurePermission() async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    return perm == LocationPermission.always || perm == LocationPermission.whileInUse;
  }

  String resolvePlaceLabel(
    double lat,
    double lng, {
    double? homeLat,
    double? homeLng,
    double? workLat,
    double? workLng,
  }) {
    const thresholdM = 120.0;
    if (homeLat != null && homeLng != null) {
      if (Geolocator.distanceBetween(lat, lng, homeLat, homeLng) <= thresholdM) {
        return 'Home';
      }
    }
    if (workLat != null && workLng != null) {
      if (Geolocator.distanceBetween(lat, lng, workLat, workLng) <= thresholdM) {
        return 'Work';
      }
    }
    return 'On the move';
  }

  void _trackPlace(String label) {
    if (_lastPlaceLabel == label) return;
    _lastPlaceLabel = label;
    _atPlaceSince = DateTime.now();
  }

  Future<void> startSharing({
    double? homeLat,
    double? homeLng,
    double? workLat,
    double? workLng,
  }) async {
    if (!await ensurePermission()) return;
    await stopSharing();
    sharing = true;

    if (AppConfig.useFirebase) {
      _firestoreSvc = LiveLocationService(coupleId: coupleId, userId: myUserId);
      await _firestoreSvc!.start();
      return;
    }

    Future<void> push(Position pos) async {
      final speedKmh = pos.speed >= 0 ? pos.speed * 3.6 : 0.0;
      final label = resolvePlaceLabel(
        pos.latitude,
        pos.longitude,
        homeLat: homeLat,
        homeLng: homeLng,
        workLat: workLat,
        workLng: workLng,
      );
      _trackPlace(label);
      int? bat;
      try {
        bat = await _battery.batteryLevel;
      } catch (_) {}
      try {
        await api.put('/api/location/live', {
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'sharing': true,
          'speed_kmh': speedKmh,
          'battery_pct': bat,
          'place_label': label,
          'at_place_since': _atPlaceSince?.toUtc().toIso8601String(),
        });
      } catch (_) {}
    }

    final first = await Geolocator.getCurrentPosition();
    await push(first);

    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 8,
      ),
    ).listen(push);
  }

  Future<void> stopSharing() async {
    sharing = false;
    await _posSub?.cancel();
    _posSub = null;
    if (_firestoreSvc != null) {
      await _firestoreSvc!.stop();
      _firestoreSvc = null;
    }
    if (!AppConfig.useFirebase) {
      try {
        final pos = await Geolocator.getLastKnownPosition();
        await api.put('/api/location/live', {
          'latitude': pos?.latitude ?? 0,
          'longitude': pos?.longitude ?? 0,
          'sharing': false,
        });
      } catch (_) {}
    }
  }

  Future<CoupleLiveSnapshot> fetchSnapshot() async {
    if (AppConfig.useFirebase) {
      return _fetchFirestore();
    }
    final data = await api.get('/api/location/live') as Map<String, dynamic>;
    return CoupleLiveSnapshot(
      me: LiveLocationPayload.fromJson(data['me'] as Map<String, dynamic>?),
      partner: LiveLocationPayload.fromJson(data['partner'] as Map<String, dynamic>?),
      distanceKm: data['distance_km'] != null ? (data['distance_km'] as num).toDouble() : null,
    );
  }

  Future<CoupleLiveSnapshot> _fetchFirestore() async {
    if (partnerFirebaseUid == null) {
      return CoupleLiveSnapshot(me: LiveLocationPayload(displayName: 'You'));
    }
    final doc = await FirebaseFirestore.instance
        .collection('couples')
        .doc(coupleId)
        .collection('locations')
        .doc(partnerFirebaseUid)
        .get();
    final d = doc.data();
    final partner = LiveLocationPayload(
      displayName: 'Partner',
      latitude: d?['lat'] != null ? (d!['lat'] as num).toDouble() : null,
      longitude: d?['lng'] != null ? (d!['lng'] as num).toDouble() : null,
      sharing: d?['sharing'] == true,
      updatedAt: DateTime.now(),
    );
    return CoupleLiveSnapshot(partner: partner);
  }

  void startPolling(void Function(CoupleLiveSnapshot) onData, {Duration interval = const Duration(seconds: 3)}) {
    _apiPoll?.cancel();
    _apiPoll = Timer.periodic(interval, (_) async {
      try {
        onData(await fetchSnapshot());
      } catch (_) {}
    });
  }

  void stopPolling() {
    _apiPoll?.cancel();
    _apiPoll = null;
  }

  void dispose() {
    stopPolling();
    stopSharing();
  }
}

double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  final dLat = _deg2rad(lat2 - lat1);
  final dLon = _deg2rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_deg2rad(lat1)) * math.cos(_deg2rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _deg2rad(double d) => d * math.pi / 180;
