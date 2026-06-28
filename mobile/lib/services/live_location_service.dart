import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

/// Writes partner GPS to Firestore every [interval] (default 2s) while sharing is on.
class LiveLocationService {
  LiveLocationService({
    required this.coupleId,
    required this.userId,
    this.interval = const Duration(seconds: 2),
  });

  final String coupleId;
  final String userId;
  final Duration interval;

  Timer? _timer;
  StreamSubscription<Position>? _sub;

  DocumentReference<Map<String, dynamic>> get _doc => FirebaseFirestore.instance
      .collection('couples')
      .doc(coupleId)
      .collection('locations')
      .doc(userId);

  Future<bool> ensurePermission() async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    return perm == LocationPermission.always || perm == LocationPermission.whileInUse;
  }

  Future<void> start({
    DateTime? safeModeUntil,
    bool highAccuracy = true,
  }) async {
    await stop();
    if (!await ensurePermission()) return;

    await _doc.set({
      'sharing': true,
      'safeModeUntil': safeModeUntil?.toIso8601String(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    _sub = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
        distanceFilter: 5,
      ),
    ).listen((pos) async {
      await _doc.set({
        'lat': pos.latitude,
        'lng': pos.longitude,
        'accuracy': pos.accuracy,
        'heading': pos.heading,
        'updatedAt': FieldValue.serverTimestamp(),
        'safeModeUntil': safeModeUntil?.toIso8601String(),
        'sharing': true,
      }, SetOptions(merge: true));
    });

    _timer = Timer.periodic(interval, (_) async {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos == null) return;
      await _doc.set({
        'lat': pos.latitude,
        'lng': pos.longitude,
        'accuracy': pos.accuracy,
        'updatedAt': FieldValue.serverTimestamp(),
        'sharing': true,
      }, SetOptions(merge: true));
    });
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _sub?.cancel();
    _sub = null;
    await _doc.set({
      'sharing': false,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> partnerStream(String partnerUserId) {
    return FirebaseFirestore.instance
        .collection('couples')
        .doc(coupleId)
        .collection('locations')
        .doc(partnerUserId)
        .snapshots();
  }

  /// Presence: online flag in `couples/{id}/presence/{userId}`
  static Future<void> setOnline(String coupleId, String userId, bool online) async {
    await FirebaseFirestore.instance
        .collection('couples')
        .doc(coupleId)
        .collection('presence')
        .doc(userId)
        .set({
      'online': online,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
