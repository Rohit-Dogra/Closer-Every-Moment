import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool register = false;
  String? error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => error = null);
    final auth = context.read<AuthProvider>();
    try {
      if (register) {
        await auth.registerEmail(_email.text.trim(), _pass.text, _name.text.trim());
      } else {
        await auth.signInEmail(_email.text.trim(), _pass.text);
        await auth.api.post('/api/auth/register', {
          'display_name': auth.user?.displayName ?? 'Partner',
          'email': _email.text.trim(),
        });
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message);
    } catch (e) {
      setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppTheme.heroGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  SizedBox(
                    height: 160,
                    child: Lottie.network(
                      'https://assets10.lottiefiles.com/packages/lf20_kxsd2ytq.json',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.favorite_rounded, size: 80, color: Colors.pinkAccent),
                    ),
                  ),
                  Text(
                    'Couple Companion',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF2D1B3D),
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'AI-powered relationship hub',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 28),
                  if (register)
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Display name'),
                    ),
                  TextField(
                    controller: _email,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  TextField(
                    controller: _pass,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(register ? 'Create account' : 'Sign in'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => register = !register),
                    child: Text(register ? 'Have an account? Sign in' : 'New here? Register'),
                  ),
                  const Divider(height: 32),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        await context.read<AuthProvider>().signInGoogle();
                      } catch (e) {
                        setState(() => error = e.toString());
                      }
                    },
                    icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                    label: const Text('Continue with Google'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Phone OTP: use Firebase Console phone auth + verifyPhoneNumber in production.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
