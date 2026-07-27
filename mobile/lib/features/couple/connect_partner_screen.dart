import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';

class ConnectPartnerScreen extends StatefulWidget {
  const ConnectPartnerScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ConnectPartnerScreen> createState() => _ConnectPartnerScreenState();
}

class _ConnectPartnerScreenState extends State<ConnectPartnerScreen> {
  final _code = TextEditingController();
  String? _qrPayload;
  bool loading = false;
  String? error;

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
      final api = context.read<AuthProvider>().api;
      final res = await api.post('/api/couple/create') as Map<String, dynamic>;
      final couple = res['couple'] as Map<String, dynamic>?;
      final partners = res['partners'] as Map<String, dynamic>?;
      if (!mounted) return;
      context.read<CoupleProvider>().setCouple(couple, p: partners);
      setState(() {
        _qrPayload = res['qr_payload'] as String?;
        loading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> _join() async {
    setState(() => error = null);
    try {
      final api = context.read<AuthProvider>().api;
      await api.post('/api/couple/join', {'code': _code.text.trim()});
      await _loadCouple();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Connected!')));
    } catch (e) {
      setState(() => error = e.toString());
    }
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
    final couple = context.watch<CoupleProvider>().couple;
    final partners = context.watch<CoupleProvider>().partners;
    final p2 = partners?['two'];

    return SingleChildScrollView(
      padding: EdgeInsets.all(widget.embedded ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        if (!widget.embedded)
          Text('Connect Partner', style: Theme.of(context).textTheme.headlineSmall),
        if (!widget.embedded) const SizedBox(height: 12),
        if (couple == null)
          const Text('Create your couple space to get a link code.')
        else if (p2 != null)
          Card(
            child: ListTile(
              title: const Text('You are linked'),
              subtitle: Text('Couple #${couple['id']}'),
            ),
          )
        else ...[
          const Text('Share this code or QR with your partner.'),
          const SizedBox(height: 16),
          if (_qrPayload != null)
            Center(
              child: QrImageView(
                data: _qrPayload!,
                version: QrVersions.auto,
                size: 200,
                eyeStyle: const QrEyeStyle(color: Color(0xFF2D1B3D)),
                dataModuleStyle: const QrDataModuleStyle(color: Color(0xFFB8A4FF)),
              ),
            ),
          const SizedBox(height: 12),
          SelectableText(
            couple['link_code']?.toString() ?? '',
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
        const Divider(height: 40),
        Text('Join with code', style: Theme.of(context).textTheme.titleMedium),
        TextField(
          controller: _code,
          decoration: const InputDecoration(hintText: '8-character code'),
          textCapitalization: TextCapitalization.characters,
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _join, child: const Text('Join partner')),
        const SizedBox(height: 24),
        Text('Scan QR', style: Theme.of(context).textTheme.titleMedium),
        SizedBox(
          height: 220,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: MobileScanner(
              onDetect: (capture) {
                final raw = capture.barcodes.first.rawValue;
                if (raw == null) return;
                try {
                  final map = jsonDecode(raw) as Map<String, dynamic>;
                  final c = map['code']?.toString();
                  if (c != null) setState(() => _code.text = c);
                } catch (_) {
                  setState(() => _code.text = raw);
                }
              },
            ),
          ),
        ),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      ],
      ),
    );
  }
}
