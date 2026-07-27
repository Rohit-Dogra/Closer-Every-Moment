import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/auth_provider.dart';

class FinanceDashboardScreen extends StatefulWidget {
  const FinanceDashboardScreen({super.key});

  @override
  State<FinanceDashboardScreen> createState() => _FinanceDashboardScreenState();
}

class _FinanceDashboardScreenState extends State<FinanceDashboardScreen> {
  Map<String, dynamic>? budget;
  List<dynamic> expenses = [];
  String? aiText;
  bool loading = true;
  bool saving = false;
  String? error;

  final _expenseAmount = TextEditingController();
  final _budgetInput = TextEditingController();
  final _cat = TextEditingController(text: 'Dining');
  final _note = TextEditingController();
  final _salary = TextEditingController();
  String _payStatus = 'open';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (auth.isGuest) {
      setState(() {
        loading = false;
        error = 'Sign in as a couple to save expenses.';
      });
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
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
    } catch (e) {
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  void _toast(String msg, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: err ? Colors.red.shade700 : null),
    );
  }

  Future<void> _saveBudget() async {
    setState(() => saving = true);
    try {
      await context.read<AuthProvider>().api.put('/api/budget/', {
        'monthly_shared_budget': double.tryParse(_budgetInput.text) ?? budget?['monthly_shared_budget'] ?? 0,
        'savings_goal_name': budget?['savings_goal_name'] ?? 'Together fund',
        'savings_goal_target': budget?['savings_goal_target'] ?? 5000,
      });
      _toast('Budget saved');
      await _load();
    } catch (e) {
      _toast(e.toString(), err: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _addExpense() async {
    final amount = double.tryParse(_expenseAmount.text);
    if (amount == null || amount <= 0) {
      _toast('Enter a valid amount', err: true);
      return;
    }
    setState(() => saving = true);
    try {
      final statusTag = _payStatus.toUpperCase();
      await context.read<AuthProvider>().api.post('/api/budget/expenses', {
        'category': _cat.text.trim().isEmpty ? 'General' : _cat.text.trim(),
        'amount': amount,
        'note': '[$statusTag] ${_note.text.trim()}',
        'spent_at': DateTime.now().toIso8601String().split('T').first,
      });
      _expenseAmount.clear();
      _note.clear();
      _toast('Expense recorded');
      await _load();
    } catch (e) {
      _toast(e.toString(), err: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _aiSummary() async {
    try {
      final res = await context.read<AuthProvider>().api.get('/api/budget/ai-summary') as Map<String, dynamic>;
      setState(() => aiText = res['summary']?.toString());
    } catch (e) {
      _toast(e.toString(), err: true);
    }
  }

  @override
  void dispose() {
    _expenseAmount.dispose();
    _budgetInput.dispose();
    _cat.dispose();
    _note.dispose();
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final padding = R.pagePadding(context);
    final compact = R.compact(context);

    return ListView(
      padding: padding,
      children: [
        Text('Shared wallet', style: Theme.of(context).textTheme.headlineSmall),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 12),
        PremiumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Monthly budget: \$${budget?['monthly_shared_budget'] ?? '0'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text('Savings: \$${budget?['savings_current'] ?? 0}'),
              const SizedBox(height: 12),
              TextField(
                controller: _budgetInput,
                decoration: const InputDecoration(labelText: 'Update monthly budget'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: saving ? null : _saveBudget,
                child: const Text('Save budget'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PremiumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add expense', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              TextField(
                controller: _expenseAmount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              const SizedBox(height: 8),
              TextField(controller: _cat, decoration: const InputDecoration(labelText: 'Category')),
              const SizedBox(height: 8),
              TextField(controller: _note, decoration: const InputDecoration(labelText: 'Note')),
              const SizedBox(height: 8),
              if (compact)
                DropdownButtonFormField<String>(
                  value: _payStatus,
                  decoration: const InputDecoration(labelText: 'Bill status'),
                  items: const [
                    DropdownMenuItem(value: 'open', child: Text('Open')),
                    DropdownMenuItem(value: 'hold', child: Text('Hold')),
                    DropdownMenuItem(value: 'closed', child: Text('Closed')),
                  ],
                  onChanged: (v) => setState(() => _payStatus = v ?? 'open'),
                )
              else
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'open', label: Text('Open')),
                    ButtonSegment(value: 'hold', label: Text('Hold')),
                    ButtonSegment(value: 'closed', label: Text('Closed')),
                  ],
                  selected: {_payStatus},
                  onSelectionChanged: (s) => setState(() => _payStatus = s.first),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: saving ? null : _addExpense,
                child: saving
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save expense'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _aiSummary,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('AI couple budget insight'),
        ),
        if (aiText != null) ...[
          const SizedBox(height: 12),
          PremiumCard(child: Text(aiText!, style: const TextStyle(height: 1.45))),
        ],
        const SizedBox(height: 16),
        Text('Recent', style: Theme.of(context).textTheme.titleMedium),
        ...expenses.map((e) {
          final m = e as Map<String, dynamic>;
          return PremiumCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${m['category']} — \$${m['amount']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if ('${m['note'] ?? ''}'.isNotEmpty)
                  Text('${m['note']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                Text('${m['spent_at']}', style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          );
        }),
      ],
    );
  }
}
