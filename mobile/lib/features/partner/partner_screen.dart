import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../couple/connect_partner_screen.dart';

class PartnerScreen extends StatelessWidget {
  const PartnerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cp = context.watch<CoupleProvider>();
    final auth = context.watch<AuthProvider>();
    final coupleId = cp.couple?['id']?.toString();
    final me = auth.user?.uid;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text('Partner', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              const ConnectPartnerScreen(),
              if (coupleId != null && me != null) ...[
                const Divider(height: 32),
                Text('Realtime presence (Firestore)', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
              ],
            ]),
          ),
        ),
        if (coupleId != null && me != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('couples')
                  .doc(coupleId)
                  .collection('presence')
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No presence docs yet — open the app on both phones.'),
                  );
                }
                return ListView(
                  children: docs
                      .map(
                        (d) => ListTile(
                          title: Text(d.id == me ? 'You' : 'Partner'),
                          subtitle: Text(
                            d.data()['online'] == true ? 'Online' : 'Offline',
                          ),
                          trailing: Icon(
                            d.data()['online'] == true ? Icons.circle : Icons.circle_outlined,
                            color: d.data()['online'] == true ? Colors.green : Colors.grey,
                            size: 16,
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ),
      ],
    );
  }
}
