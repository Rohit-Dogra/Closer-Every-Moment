import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../../services/live_location_service.dart';

class LiveLocationScreen extends StatefulWidget {
  const LiveLocationScreen({super.key});

  @override
  State<LiveLocationScreen> createState() => _LiveLocationScreenState();
}

class _LiveLocationScreenState extends State<LiveLocationScreen> {
  LiveLocationService? _svc;
  bool sharing = false;
  DateTime? safeUntil;
  LatLng? _partnerPos;

  String _coupleId(CoupleProvider cp) => cp.couple?['id']?.toString() ?? '';

  String? _partnerFirebaseUid(AuthProvider auth, CoupleProvider cp) {
    final two = cp.partners?['two'] as Map<String, dynamic>?;
    final one = cp.partners?['one'] as Map<String, dynamic>?;
    final me = auth.user?.uid;
    if (one == null || me == null) return null;
    final u1 = one['firebase_uid']?.toString();
    final u2 = two?['firebase_uid']?.toString();
    if (two == null) return null;
    if (me == u1) return u2;
    if (me == u2) return u1;
    return u2 ?? u1;
  }

  @override
  void dispose() {
    _svc?.stop();
    super.dispose();
  }

  Future<void> _toggleShare(String coupleId, String uid) async {
    _svc ??= LiveLocationService(coupleId: coupleId, userId: uid);
    if (!sharing) {
      await _svc!.start(safeModeUntil: safeUntil);
      setState(() => sharing = true);
    } else {
      await _svc!.stop();
      setState(() => sharing = false);
    }
  }

  Future<void> _setHome(BuildContext context) async {
    final pos = await Geolocator.getCurrentPosition();
    if (!context.mounted) return;
    context.read<AppState>().setHome(pos.latitude, pos.longitude);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Home anchor saved on this device')),
    );
  }

  Future<void> _setWork(BuildContext context) async {
    final pos = await Geolocator.getCurrentPosition();
    if (!context.mounted) return;
    context.read<AppState>().setWork(pos.latitude, pos.longitude);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Work anchor saved on this device')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cp = context.watch<CoupleProvider>();
    final coupleId = _coupleId(cp);
    final me = auth.user?.uid;
    final partnerUid = _partnerFirebaseUid(auth, cp);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Live location', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              const Text(
                'Updates Firestore about every 2 seconds while sharing. '
                'Add your Google Maps API key for Android/iOS (see README).',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Safe mode until'),
                subtitle: Text(
                  safeUntil == null ? 'Off — you stop manually' : safeUntil!.toLocal().toString(),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.schedule),
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      initialDate: DateTime.now(),
                    );
                    if (date == null || !context.mounted) return;
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (time == null) return;
                    setState(() {
                      safeUntil = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time.hour,
                        time.minute,
                      );
                    });
                  },
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: coupleId.isEmpty || me == null
                        ? null
                        : () => _toggleShare(coupleId, me),
                    icon: Icon(sharing ? Icons.stop_circle_outlined : Icons.share_location),
                    label: Text(sharing ? 'Stop' : 'Share live'),
                  ),
                  OutlinedButton(
                    onPressed: () => _setHome(context),
                    child: const Text('Home here'),
                  ),
                  OutlinedButton(
                    onPressed: () => _setWork(context),
                    child: const Text('Work here'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: coupleId.isEmpty || partnerUid == null || me == null
              ? const Center(child: Text('Link your partner to view live map.'))
              : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('couples')
                      .doc(coupleId)
                      .collection('locations')
                      .doc(partnerUid)
                      .snapshots(),
                  builder: (context, snap) {
                    final d = snap.data?.data();
                    if (d != null && d['sharing'] == true && d['lat'] != null && d['lng'] != null) {
                      _partnerPos = LatLng(
                        (d['lat'] as num).toDouble(),
                        (d['lng'] as num).toDouble(),
                      );
                    }
                    final target = _partnerPos ?? const LatLng(37.3861, -122.0839);
                    return GoogleMap(
                      initialCameraPosition: CameraPosition(target: target, zoom: 13),
                      markers: _partnerPos == null
                          ? {}
                          : {
                              Marker(
                                markerId: const MarkerId('partner'),
                                position: _partnerPos!,
                                infoWindow: const InfoWindow(title: 'Partner'),
                              ),
                            },
                      myLocationEnabled: true,
                      myLocationButtonEnabled: true,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
