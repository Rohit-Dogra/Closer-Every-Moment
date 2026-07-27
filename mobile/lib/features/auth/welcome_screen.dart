import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/widgets/ambient_background.dart';
import '../../core/widgets/brand_logo.dart';
import '../../providers/auth_provider.dart';
import 'couple_auth_screen.dart';

/// Entry: couple signup/login vs explore without account.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final topSpace = h < 700 ? 24.0 : 48.0;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: R.pagePadding(context).copyWith(top: topSpace, bottom: 28),
            child: Column(
              children: [
                const BrandLogo(size: 128),
                SizedBox(height: h < 700 ? 20 : 32),
                Text(
                  'Plan money, moments & memories — together.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75),
                      ),
                ),
                SizedBox(height: h < 700 ? 32 : 56),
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
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () async {
                    await context.read<AuthProvider>().continueAsGuest();
                  },
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text('Continue without signing up'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Guest mode: browse UI only. Couple sync needs an account.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
