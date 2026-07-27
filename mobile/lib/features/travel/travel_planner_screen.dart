import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/responsive.dart';
import '../../core/widgets/premium_card.dart';
import '../../providers/auth_provider.dart';

class TravelPlannerScreen extends StatefulWidget {
  const TravelPlannerScreen({super.key});

  @override
  State<TravelPlannerScreen> createState() => _TravelPlannerScreenState();
}

class _TravelPlannerScreenState extends State<TravelPlannerScreen> {
  final _city = TextEditingController(text: 'Paris');
  final _start = TextEditingController(text: '2026-07-01');
  final _end = TextEditingController(text: '2026-07-07');
  final _budget = TextEditingController(text: '3500');
  final _origin = TextEditingController(text: 'NYC');
  final _dest = TextEditingController(text: 'CDG');
  Map<String, dynamic>? result;
  bool loading = false;

  Future<void> _plan() async {
    setState(() {
      loading = true;
      result = null;
    });
    try {
      final api = context.read<AuthProvider>().api;
      final res = await api.post('/api/travel/plan', {
        'city': _city.text.trim(),
        'start_date': _start.text.trim(),
        'end_date': _end.text.trim(),
        'budget': double.tryParse(_budget.text) ?? 0,
        'origin_airport': _origin.text.trim().toUpperCase(),
        'dest_airport': _dest.text.trim().toUpperCase(),
      }) as Map<String, dynamic>;
      setState(() {
        result = res;
        loading = false;
      });
    } catch (e) {
      setState(() {
        result = {'error': e.toString()};
        loading = false;
      });
    }
  }

  @override
  void dispose() {
    _city.dispose();
    _start.dispose();
    _end.dispose();
    _budget.dispose();
    _origin.dispose();
    _dest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = R.pagePadding(context);
    return ListView(
      padding: padding,
      children: [
        Text('AI travel planner', style: Theme.of(context).textTheme.headlineSmall),
        Text(
          'Places, flights, weather & AI itinerary on your server.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        PremiumCard(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              TextField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
              const SizedBox(height: 8),
              TextField(controller: _start, decoration: const InputDecoration(labelText: 'Start date')),
              const SizedBox(height: 8),
              TextField(controller: _end, decoration: const InputDecoration(labelText: 'End date')),
              const SizedBox(height: 8),
              TextField(controller: _budget, decoration: const InputDecoration(labelText: 'Budget'), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              TextField(controller: _origin, decoration: const InputDecoration(labelText: 'Origin airport IATA')),
              const SizedBox(height: 8),
              TextField(controller: _dest, decoration: const InputDecoration(labelText: 'Destination airport IATA')),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: loading ? null : _plan,
          icon: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.flight_takeoff),
          label: const Text('Build itinerary & save trip'),
        ),
        if (result != null) ...[
          const SizedBox(height: 16),
          PremiumCard(
            child: SelectableText(
              result!['itinerary_markdown']?.toString() ?? result!['error']?.toString() ?? '',
              style: const TextStyle(height: 1.45),
            ),
          ),
        ],
      ],
    );
  }
}
