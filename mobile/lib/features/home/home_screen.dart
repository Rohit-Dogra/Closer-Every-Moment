import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/couple_provider.dart';
import '../gesture/gesture_unlock_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cp = context.watch<CoupleProvider>();
    return Container(
      decoration: BoxDecoration(gradient: AppTheme.heroGradient),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Welcome home',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF2D1B3D),
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              cp.couple == null
                  ? 'Link your partner to unlock shared tools.'
                  : 'Couple #${cp.couple!['id']} · stay kind, stay curious.',
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: Lottie.network(
                'https://assets2.lottiefiles.com/packages/lf20_boMuQ0.json',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(Icons.auto_awesome, size: 72),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => const GestureUnlockSheet(),
              ),
              icon: const Icon(Icons.gesture),
              label: const Text('Gesture unlock (♥ chat · ○ map)'),
            ),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                leading: Icon(Icons.tips_and_updates_outlined),
                title: Text('Tip'),
                subtitle: Text(
                  'Use bottom navigation for Partner, Finance, Travel, AI Hub, Memories, and Settings.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
