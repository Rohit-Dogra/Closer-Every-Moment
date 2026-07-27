import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'features/auth/welcome_screen.dart';
import 'features/shell/main_shell.dart';
import 'providers/auth_provider.dart';

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!auth.isSignedIn) {
      return const WelcomeScreen();
    }
    return const MainShell();
  }
}
