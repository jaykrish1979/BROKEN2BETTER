import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class ExpenseDetailsScreen extends StatelessWidget {
  const ExpenseDetailsScreen({super.key, required this.expenseId});

  final String expenseId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final e = app.expenseById(expenseId);
    if (e == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.error_outline, title: 'Expense not found'),
      );
    }
    final trip = e.tripId == null ? null : app.tripById(e.tripId!);
    return Scaffold(
      appBar: AppBar(
        title: Text(e.title),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: () => context.push('/expenses/add', extra: {'expenseId': e.id}),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete expense?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                await app.deleteExpense(e.id);
                if (context.mounted) context.pop();
              }
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MoneyText(e.amountPaise, style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(label: Text(kindLabel(e.kind))),
                      NecessityChip(e.necessity),
                      Chip(label: Text(app.categoryById(e.categoryId).name)),
                      Chip(label: Text(app.paymentById(e.paymentMethodId).name)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (e.distanceKm != null)
            ListTile(
              title: const Text('Mileage'),
              subtitle: Text(
                '${e.distanceKm} km × ₹${((e.ratePaisePerKm ?? 0) / 100).toStringAsFixed(2)}',
              ),
            ),
          ListTile(title: const Text('Merchant'), subtitle: Text(e.merchant ?? '—')),
          ListTile(title: const Text('Date'), subtitle: Text(ymd(e.spentAt))),
          ListTile(title: const Text('Paid by'), subtitle: Text(app.userById(e.paidByUserId).displayName)),
          if (trip != null)
            ListTile(
              title: const Text('Trip'),
              subtitle: Text(trip.name),
              onTap: () => context.push('/trips/${trip.id}'),
            ),
          if (e.notes != null && e.notes!.isNotEmpty) ListTile(title: const Text('Notes'), subtitle: Text(e.notes!)),
          if (e.kind == ExpenseKind.shared) ...[
            ListTile(title: Text('Split · ${splitLabel(e.splitMethod)}')),
            ...e.participants.map(
              (p) => ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(app.userById(p.userId).displayName),
                trailing: Text(formatPaise(p.sharePaise)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
