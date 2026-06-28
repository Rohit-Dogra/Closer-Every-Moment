import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
  String? error;

  final _expenseAmount = TextEditingController();
  final _budgetInput = TextEditingController();
  final _cat = TextEditingController(text: 'Dining');
  final _salary = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final api = context.read<AuthProvider>().api;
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

  Future<void> _saveBudget() async {
    final api = context.read<AuthProvider>().api;
    await api.put('/api/budget/', {
      'monthly_shared_budget': double.tryParse(_budgetInput.text) ?? budget?['monthly_shared_budget'],
      'savings_goal_name': 'Trip fund',
      'savings_goal_target': 5000,
    });
    await _load();
  }

  Future<void> _addExpense() async {
    final api = context.read<AuthProvider>().api;
    await api.post('/api/budget/expenses', {
      'category': _cat.text.trim(),
      'amount': double.tryParse(_expenseAmount.text) ?? 0,
      'note': 'From app',
      'spent_at': DateTime.now().toIso8601String().split('T').first,
    });
    _expenseAmount.clear();
    await _load();
  }

  Future<void> _salaryPatch() async {
    final api = context.read<AuthProvider>().api;
    await api.patch('/api/auth/salary', {
      'salary_monthly': double.tryParse(_salary.text) ?? 0,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salary updated')));
    }
  }

  Future<void> _aiSummary() async {
    final api = context.read<AuthProvider>().api;
    final res = await api.get('/api/budget/ai-summary') as Map<String, dynamic>;
    setState(() => aiText = res['summary']?.toString());
  }

  @override
  void dispose() {
    _expenseAmount.dispose();
    _budgetInput.dispose();
    _cat.dispose();
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Finance', style: Theme.of(context).textTheme.headlineSmall),
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Monthly shared budget: ${budget?['monthly_shared_budget'] ?? '—'}'),
                Text('Savings: ${budget?['savings_current'] ?? 0} / ${budget?['savings_goal_target'] ?? '—'}'),
                const SizedBox(height: 8),
                TextField(
                  controller: _budgetInput,
                  decoration: const InputDecoration(labelText: 'Monthly shared budget'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: _expenseAmount,
                  decoration: const InputDecoration(labelText: 'Expense amount'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _cat,
                        decoration: const InputDecoration(labelText: 'Category'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: _addExpense, child: const Text('Add expense')),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(onPressed: _saveBudget, child: const Text('Save budget fields')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your salary (each partner)'),
                TextField(
                  controller: _salary,
                  decoration: const InputDecoration(labelText: 'Monthly salary'),
                  keyboardType: TextInputType.number,
                ),
                FilledButton(onPressed: _salaryPatch, child: const Text('Update my salary')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _aiSummary,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Gemini: weekly couple budget summary'),
        ),
        if (aiText != null) ...[
          const SizedBox(height: 12),
          Text(aiText!, style: const TextStyle(height: 1.4)),
        ],
        const Divider(height: 32),
        Text('Recent expenses', style: Theme.of(context).textTheme.titleMedium),
        ...expenses.map(
          (e) => ListTile(
            title: Text('${e['category']} — ${e['amount']}'),
            subtitle: Text('${e['spent_at']}'),
          ),
        ),
      ],
    );
  }
}
