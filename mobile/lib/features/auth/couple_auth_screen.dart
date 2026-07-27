import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/widgets/ambient_background.dart';
import '../../core/widgets/brand_logo.dart';
import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';

enum _AuthTab { email, phone }

class CoupleAuthScreen extends StatefulWidget {
  const CoupleAuthScreen({super.key, this.signUp = true, this.initialLogin = false});

  final bool signUp;
  final bool initialLogin;

  @override
  State<CoupleAuthScreen> createState() => _CoupleAuthScreenState();
}

class _CoupleAuthScreenState extends State<CoupleAuthScreen> with SingleTickerProviderStateMixin {
  late bool _signUp = widget.signUp;
  _AuthTab _tab = _AuthTab.email;
  late TabController _tabController;

  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  String? _phoneVerificationId;
  String? error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _signUp = widget.signUp;
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _goToHomeAfterAuth() {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (!auth.isSignedIn) return;
    context.read<AppState>().setTab(0);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _submitEmail() async {
    setState(() {
      error = null;
      _busy = true;
    });
    final auth = context.read<AuthProvider>();
    try {
      if (_signUp) {
        if (_name.text.trim().length < 2) {
          throw Exception('Enter your display name');
        }
        await auth.registerEmail(_email.text.trim(), _pass.text, _name.text.trim());
      } else {
        await auth.signInEmail(_email.text.trim(), _pass.text);
      }
      if (!mounted) return;
      _goToHomeAfterAuth();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome back — you\'re logged in to CoupleSync')),
      );
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message);
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final mail = _email.text.trim();
    if (mail.isEmpty) {
      setState(() => error = 'Enter email first');
      return;
    }
    try {
      await context.read<AuthProvider>().resetPassword(mail);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent (if Firebase is enabled).')),
      );
    } catch (e) {
      setState(() => error = e.toString());
    }
  }

  Future<void> _sendPhoneOtp() async {
    setState(() {
      error = null;
      _busy = true;
    });
    try {
      final auth = context.read<AuthProvider>();
      await auth.verifyPhone(
        phoneNumber: _phone.text.trim(),
        onVerified: (cred) async {
          await auth.signInPhone(_phone.text.trim(), cred);
          if (mounted) _goToHomeAfterAuth();
        },
        onCodeSent: (id) {
          setState(() => _phoneVerificationId = id);
        },
      );
      if (!mounted) return;
      if (_phoneVerificationId == 'dev_phone_verification') {
        await auth.signInDevCouple(
          email: '${_phone.text.trim()}@phone.couplesync.app',
          password: _otp.text,
          name: _name.text.trim().isEmpty ? 'Partner' : _name.text.trim(),
        );
        _goToHomeAfterAuth();
      }
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              const BrandLogo(size: 80, showTagline: false),
              const SizedBox(height: 8),
              Text(
                _signUp ? 'Couple sign up' : 'Couple log in',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'For partners sharing expenses, goals & memories',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              TabBar(
                controller: _tabController,
                onTap: (i) => setState(() => _tab = i == 0 ? _AuthTab.email : _AuthTab.phone),
                tabs: const [
                  Tab(text: 'Email'),
                  Tab(text: 'Phone'),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: R.pagePadding(context),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _tab == _AuthTab.email ? _emailForm() : _phoneForm(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emailForm() {
    return Column(
      key: const ValueKey('email'),
      children: [
        if (_signUp)
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Your name'),
            textInputAction: TextInputAction.next,
          ),
        if (_signUp) const SizedBox(height: 12),
        TextField(
          controller: _email,
          decoration: const InputDecoration(labelText: 'Email'),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _pass,
          decoration: const InputDecoration(labelText: 'Password'),
          obscureText: true,
          onSubmitted: (_) => _busy ? null : _submitEmail(),
        ),
        if (!_signUp)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: _forgotPassword, child: const Text('Forgot password?')),
          ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy ? null : _submitEmail,
          child: _busy
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(_signUp ? 'Create account' : 'Log in'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _busy = true);
                  try {
                    await context.read<AuthProvider>().signInGoogle();
                    if (mounted) _goToHomeAfterAuth();
                  } catch (e) {
                    setState(() => error = e.toString());
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
          icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
          label: const Text('Continue with Google'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _signUp = !_signUp),
          child: Text(_signUp ? 'Already a couple? Log in' : 'New couple? Sign up'),
        ),
      ],
    );
  }

  Widget _phoneForm() {
    return Column(
      key: const ValueKey('phone'),
      children: [
        if (_signUp)
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Your name'),
          ),
        if (_signUp) const SizedBox(height: 12),
        TextField(
          controller: _phone,
          decoration: const InputDecoration(labelText: 'Phone (+91…)', prefixIcon: Icon(Icons.phone)),
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _otp,
          decoration: const InputDecoration(labelText: 'OTP code'),
          keyboardType: TextInputType.number,
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy ? null : _sendPhoneOtp,
          child: const Text('Verify & continue'),
        ),
      ],
    );
  }
}
