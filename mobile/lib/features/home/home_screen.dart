import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../movies/watch_together_screen.dart';
import '../../core/widgets/ambient_background.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? budget;
  List<dynamic> expenses = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (auth.isGuest || !auth.canSyncCoupleData) {
      setState(() => loading = false);
      return;
    }
    try {
      final api = auth.api;
      final b = await api.get('/api/budget/') as Map<String, dynamic>;
      final e = await api.get('/api/budget/expenses') as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        budget = b['budget'] as Map<String, dynamic>?;
        expenses = (e['expenses'] as List<dynamic>?) ?? [];
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cp = context.watch<CoupleProvider>();
    final name = auth.displayName.isNotEmpty ? auth.displayName : 'there';
    final padding = R.pagePadding(context);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: padding,
        children: [
          if (auth.isGuest)
            PremiumCard(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Guest mode', style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Sign up as a couple to sync expenses, chat & memories.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Text(
            'Hey $name 👋',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            cp.couple == null && auth.isCoupleMember
                ? 'Invite your partner from the Partner tab.'
                : 'Your couple dashboard',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                ),
          ),
          const SizedBox(height: 20),
          if (loading)
            const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
          else ...[
            _HeroBudgetCard(budget: budget),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                return Row(
                  children: [
                    Expanded(
                      child: StatChip(label: 'Today', value: _todaySpend(), icon: Icons.today_outlined),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatChip(
                        label: 'Open bills',
                        value: '${_openCount()}',
                        icon: Icons.receipt_long_outlined,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Quick actions'),
            LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                final cols = w < 340 ? 2 : 2;
                return GridView.count(
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: w < 340 ? 2.4 : 2.8,
                  children: [
                    _QuickAction(
                      icon: Icons.add_card,
                      label: 'Add expense',
                      onTap: () => context.read<AppState>().setTab(2),
                    ),
                    _QuickAction(icon: Icons.alarm, label: 'Reminder', onTap: () {}),
                    _QuickAction(
                      icon: Icons.auto_awesome,
                      label: 'AI insight',
                      onTap: () => context.read<AppState>().setTab(4),
                    ),
                    _QuickAction(
                      icon: Icons.movie_outlined,
                      label: 'Movie night',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Watch together')),
                            body: const AmbientBackground(child: WatchTogetherScreen()),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Recent activity'),
            if (expenses.isEmpty)
              const PremiumCard(
                child: Text('No expenses yet — add one from Finance tab.'),
              )
            else
              ...expenses.take(5).map((e) {
                final m = e as Map<String, dynamic>;
                return PremiumCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                        child: Icon(Icons.payments_outlined, color: Theme.of(context).colorScheme.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${m['category'] ?? 'Expense'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            if ('${m['note'] ?? ''}'.isNotEmpty)
                              Text(
                                '${m['note']}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '\$${m['amount']}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  String _todaySpend() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    double sum = 0;
    for (final e in expenses) {
      final m = e as Map<String, dynamic>;
      if ('${m['spent_at']}'.startsWith(today)) {
        sum += (m['amount'] as num?)?.toDouble() ?? 0;
      }
    }
    return '\$${sum.toStringAsFixed(0)}';
  }

  int _openCount() => expenses.length.clamp(0, 99);
}

class _HeroBudgetCard extends StatelessWidget {
  const _HeroBudgetCard({this.budget});
  final Map<String, dynamic>? budget;

  @override
  Widget build(BuildContext context) {
    final monthly = budget?['monthly_shared_budget'];
    final savings = budget?['savings_current'];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: AppTheme.accentGradient,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Monthly budget', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              monthly != null ? '\$$monthly' : '—',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: 0.45,
              minHeight: 8,
              backgroundColor: Colors.white24,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            savings != null ? 'Savings: \$$savings' : 'Savings progress',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: AppTheme.glassCard(context),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
