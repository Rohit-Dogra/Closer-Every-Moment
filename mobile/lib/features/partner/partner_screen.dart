import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../couple/connect_partner_screen.dart';
import '../location/couple_live_map_panel.dart';

/// Partner tab — live map + link partner.
class PartnerScreen extends StatefulWidget {
  const PartnerScreen({super.key});

  @override
  State<PartnerScreen> createState() => _PartnerScreenState();
}

class _PartnerScreenState extends State<PartnerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshCouple());
  }

  Future<void> _refreshCouple() async {
    final auth = context.read<AuthProvider>();
    if (auth.isGuest || !auth.canSyncCoupleData) return;
    try {
      await context.read<CoupleProvider>().refreshFromApi(auth.api);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cp = context.watch<CoupleProvider>();
    final padding = R.pagePadding(context);
    final mapKey = ValueKey('map_${cp.couple?['id']}_${cp.partners?['two']?['id']}');

    return RefreshIndicator(
      onRefresh: _refreshCouple,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: padding.copyWith(bottom: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Partner', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 6),
                  Text(
                    cp.isLinked
                        ? 'Connected — map & shared wallet sync dono phones par.'
                        : '2 phones, 2 alag accounts — phir code se connect.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: R.mapPanelHeight(context),
                    child: auth.isGuest
                        ? PremiumCard(
                            margin: EdgeInsets.zero,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  'Guest mode — couple account banao, phir partner connect karo.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ),
                          )
                        : CoupleLiveMapPanel(key: mapKey),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: padding.copyWith(top: 0),
              child: PremiumCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                child: ConnectPartnerScreen(embedded: true),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}
