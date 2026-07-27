import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../../services/api_service.dart';

class ConnectPartnerScreen extends StatefulWidget {
  const ConnectPartnerScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ConnectPartnerScreen> createState() => _ConnectPartnerScreenState();
}

class _ConnectPartnerScreenState extends State<ConnectPartnerScreen> {
  final _code = TextEditingController();
  String? _qrPayload;
  bool loading = true;
  bool joining = false;
  String? error;
  String? success;

  @override
  void initState() {
    super.initState();
    _loadCouple();
  }

  Future<void> _loadCouple() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final auth = context.read<AuthProvider>();
      final api = auth.api;
      final res = await api.post('/api/couple/create') as Map<String, dynamic>;
      final couple = res['couple'] as Map<String, dynamic>?;
      final partners = res['partners'] as Map<String, dynamic>?;
      if (!mounted) return;
      context.read<CoupleProvider>().setCouple(couple, p: partners);
      setState(() {
        _qrPayload = res['qr_payload'] as String?;
        loading = false;
        if (context.read<CoupleProvider>().isLinked) {
          success = 'Connected with ${context.read<CoupleProvider>().partnerDisplayName(auth.devFirebaseUid) ?? 'your partner'}';
        }
      });
    } catch (e) {
      setState(() {
        error = _friendlyError(e);
        loading = false;
      });
    }
  }

  String _friendlyError(Object e) {
    final raw = e is ApiException ? e.message : e.toString();
    if (raw.contains('You created the invite')) {
      return 'Yeh code aapka hai — is phone par join mat karo. Partner apne phone par alag account se code dale.';
    }
    if (raw.contains('Invalid code')) {
      return 'Galat code ya couple full hai. Code 8 characters ka hona chahiye.';
    }
    if (raw.contains('Already in a couple')) {
      return 'Aap pehle se couple mein ho.';
    }
    if (raw.contains('Register via')) {
      return 'Pehle account se login karo (Settings → profile save).';
    }
    return raw.replaceFirst('ApiException(', '').replaceAll(')', '');
  }

  bool _isMyInviteCode(CoupleProvider cp, AuthProvider auth) {
    final code = cp.linkCode?.toUpperCase();
    final entered = _code.text.trim().toUpperCase();
    if (code == null || entered.isEmpty || code != entered) return false;
    final one = cp.partners?['one'] as Map<String, dynamic>?;
    return one?['firebase_uid']?.toString() == auth.devFirebaseUid;
  }

  Future<void> _join() async {
    final auth = context.read<AuthProvider>();
    final cp = context.read<CoupleProvider>();
    final entered = _code.text.trim().toUpperCase();
    if (entered.length < 6) {
      setState(() => error = '8-character invite code likho.');
      return;
    }
    if (_isMyInviteCode(cp, auth)) {
      setState(() => error = 'Yeh aapka khud ka code hai. Partner ko doosre phone par login karke yahi code dalna hai.');
      return;
    }
    setState(() {
      error = null;
      success = null;
      joining = true;
    });
    try {
      final api = auth.api;
      final res = await api.post('/api/couple/join', {'code': entered}) as Map<String, dynamic>;
      final couple = res['couple'] as Map<String, dynamic>?;
      final partners = res['partners'] as Map<String, dynamic>?;
      if (!mounted) return;
      context.read<CoupleProvider>().setCouple(couple, p: partners);
      final name = context.read<CoupleProvider>().partnerDisplayName(auth.devFirebaseUid);
      setState(() {
        joining = false;
        success = name != null ? 'Connected with $name!' : 'Partner connected!';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success!),
          backgroundColor: Colors.green.shade700,
        ),
      );
    } catch (e) {
      setState(() {
        joining = false;
        error = _friendlyError(e);
      });
    }
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copied')));
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final auth = context.watch<AuthProvider>();
    final cp = context.watch<CoupleProvider>();
    final couple = cp.couple;
    final linked = cp.isLinked;
    final inviteCode = couple?['link_code']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepCard(
          step: '1',
          title: 'Phone 1 (invite bhejne wala)',
          body: linked
              ? 'Aap linked ho — ab dono map & shared data use kar sakte ho.'
              : 'Neeche code partner ko WhatsApp par bhejo. Is phone par "Join" mat dabao.',
          accent: AppColors.coral,
        ),
        const SizedBox(height: 10),
        _StepCard(
          step: '2',
          title: 'Phone 2 (partner)',
          body: 'Alag email se account banao → Partner tab → code paste → Join partner.',
          accent: AppColors.peach,
        ),
        const SizedBox(height: 16),
        if (success != null || linked)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green.shade700),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    success ?? 'Couple linked — share location & expenses together.',
                    style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.w600, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        if (!linked && inviteCode.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Your invite code', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Material(
            color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      inviteCode,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(letterSpacing: 3),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _copyCode(inviteCode),
                    icon: const Icon(Icons.copy_rounded),
                    tooltip: 'Copy code',
                  ),
                ],
              ),
            ),
          ),
          if (_qrPayload != null) ...[
            const SizedBox(height: 12),
            Center(
              child: QrImageView(
                data: _qrPayload!,
                version: QrVersions.auto,
                size: 160,
                eyeStyle: const QrEyeStyle(color: Color(0xFF2D1B3D)),
                dataModuleStyle: const QrDataModuleStyle(color: Color(0xFFB8A4FF)),
              ),
            ),
          ],
        ],
        if (!linked) ...[
          const SizedBox(height: 20),
          Text('Partner: code yahan dalo', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          TextField(
            controller: _code,
            decoration: const InputDecoration(
              hintText: 'e.g. A1B2C3D4',
              prefixIcon: Icon(Icons.vpn_key_outlined),
            ),
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => joining ? null : _join(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: joining ? null : _join,
            icon: joining
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.link_rounded),
            label: Text(joining ? 'Connecting…' : 'Join partner'),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline, color: Theme.of(context).colorScheme.onErrorContainer, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (auth.email != null) ...[
          const SizedBox(height: 12),
          Text(
            'Logged in as: ${auth.displayName} (${auth.email})',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step, required this.title, required this.body, required this.accent});

  final String step;
  final String title;
  final String body;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        color: accent.withValues(alpha: 0.08),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: accent,
            child: Text(step, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(body, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
