import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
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

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Where we are',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Both of you on one map — like Love8. Tap Share live on each phone (same Wi‑Fi + backend running).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.52,
                    child: auth.isGuest
                        ? PremiumCard(
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'Guest mode — sign in as a couple to share live location.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ),
                            ),
                          )
                        : const CoupleLiveMapPanel(),
                  ),
                  const SizedBox(height: 16),
                  Text('Connect partner', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PremiumCard(
                child: const ConnectPartnerScreen(),
              ),
            ),
          ),
          if (cp.couple?['link_code'] != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Invite code: ${cp.couple!['link_code']}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(letterSpacing: 2),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}
