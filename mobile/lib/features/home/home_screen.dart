import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/app_state.dart';
import '../../providers/auth_provider.dart';
import '../../providers/couple_provider.dart';
import '../movies/watch_together_screen.dart';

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

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (auth.isGuest)
              Card(
                color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
                child: const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Guest mode'),
                  subtitle: Text('Sign up as a couple to sync expenses, chat & memories.'),
                ),
              ),
            Text(
              'Hey $name 👋',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: StatChip(label: 'Today', value: _todaySpend(), icon: Icons.today_outlined)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatChip(
                      label: 'Open bills',
                      value: '${_openCount()}',
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Quick actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _QuickChip(
                    icon: Icons.add_card,
                    label: 'Add expense',
                    onTap: () => context.read<AppState>().setTab(2),
                  ),
                  _QuickChip(icon: Icons.alarm, label: 'Reminder', onTap: () {}),
                  _QuickChip(
                    icon: Icons.auto_awesome,
                    label: 'AI insight',
                    onTap: () => context.read<AppState>().setTab(4),
                  ),
                  _QuickChip(
                    icon: Icons.movie_outlined,
                    label: 'Movie night',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('Watch together')),
                          body: const WatchTogetherScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Recent activity', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (expenses.isEmpty)
                const PremiumCard(
                  child: Text('No expenses yet — add one from Finance tab.'),
                )
              else
                ...expenses.take(5).map((e) {
                  final m = e as Map<String, dynamic>;
                  return PremiumCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                        child: Icon(Icons.payments_outlined, color: Theme.of(context).colorScheme.primary),
                      ),
                      title: Text('${m['category'] ?? 'Expense'}'),
                      subtitle: Text('${m['note'] ?? ''}'),
                      trailing: Text(
                        '\$${m['amount']}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  );
                }),
            ],
          ],
        ),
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
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Monthly budget', style: TextStyle(color: Colors.white70)),
          Text(
            monthly != null ? '\$$monthly' : '—',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: 0.45,
            backgroundColor: Colors.white24,
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 8),
          Text(
            savings != null ? 'Savings: \$$savings' : 'Savings progress',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
