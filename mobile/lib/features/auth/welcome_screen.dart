import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';
import '../../providers/auth_provider.dart';
import 'couple_auth_screen.dart';

/// Entry: couple signup/login vs explore without account.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const Spacer(flex: 2),
                const BrandLogo(size: 140),
                const SizedBox(height: 28),
                Text(
                  'Plan money, moments & memories — together.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75),
                        height: 1.4,
                      ),
                ),
                const Spacer(flex: 2),
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CoupleAuthScreen(signUp: true),
                    ),
                  ),
                  child: const Text('Create couple account'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CoupleAuthScreen(signUp: false),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Log in'),
                ),
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: () async {
                    await context.read<AuthProvider>().continueAsGuest();
                  },
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text('Continue without signing up'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Guest mode: browse UI only. Couple sync, chat & shared data need an account.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
