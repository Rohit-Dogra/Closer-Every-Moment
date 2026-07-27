import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../couple/connect_partner_screen.dart';
import '../location/couple_live_map_panel.dart';

/// Partner tab — Love8-style live map + link partner.
class PartnerScreen extends StatelessWidget {
  const PartnerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cp = context.watch<CoupleProvider>();
    final padding = R.pagePadding(context);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: padding.copyWith(bottom: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Where we are', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  'Both of you on one map. Tap Share live on each phone when backend is running.',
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
                                'Guest mode — sign in as a couple to share live location.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ),
                        )
                      : const CoupleLiveMapPanel(),
                ),
                const SizedBox(height: 16),
                const SectionHeader(title: 'Connect partner'),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: padding.copyWith(top: 0),
            child: PremiumCard(
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              child: const ConnectPartnerScreen(embedded: true),
            ),
          ),
        ),
        if (cp.couple?['link_code'] != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: padding.copyWith(top: 12),
              child: Text(
                'Invite code: ${cp.couple!['link_code']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(letterSpacing: 1.5),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }
}
