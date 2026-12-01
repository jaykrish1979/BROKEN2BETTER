import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final trip = app.tripById(tripId);
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.error_outline, title: 'Trip not found'),
      );
    }
    final items = app.visibleExpenses(ExpenseFilters(tripId: trip.id));
    final total = items.fold<int>(0, (s, e) => s + e.amountPaise);
    return Scaffold(
      appBar: AppBar(title: Text(trip.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/expenses/add', extra: {'kind': 'shared', 'tripId': trip.id}),
        icon: const Icon(Icons.add),
        label: const Text('Add to trip'),
      ),
      body: ListView(
        children: [
          ListTile(title: const Text('Place'), subtitle: Text(trip.place ?? '—')),
          ListTile(
            title: const Text('Dates'),
            subtitle: Text('${ymd(trip.startsOn)}${trip.endsOn == null ? '' : ' → ${ymd(trip.endsOn!)}'}'),
          ),
          ListTile(title: const Text('Total'), subtitle: Text(formatPaise(total))),
          const ListTile(title: Text('Members')),
          ...trip.memberIds.map((id) => ListTile(leading: const Icon(Icons.person_outline), title: Text(app.userById(id).displayName))),
          const Divider(),
          const ListTile(title: Text('Expenses')),
          if (items.isEmpty) const EmptyState(icon: Icons.receipt_long, title: 'No trip expenses'),
          ...items.map(
            (e) => ListTile(
              title: Text(e.title),
              subtitle: Text(ymd(e.spentAt)),
              trailing: MoneyText(e.amountPaise),
              onTap: () => context.push('/expenses/${e.id}'),
            ),
          ),
        ],
      ),
    );
  }
}
