import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

/// Roavan tab: shared expenses only, who paid, who owes whom.
/// Personal lines never appear here. Those still sit on Expenses.
class RoavanScreen extends StatelessWidget {
  const RoavanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final items = app.roavanExpenses;
    final paid = app.roavanPaidTotals();
    final shares = app.roavanShareTotals();
    final nets = app.nets();
    final total = items.fold<int>(0, (s, e) => s + e.amountPaise);
    final partners = app.users;

    return Scaffold(
      appBar: AppBar(title: const Text('Roavan')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-roavan',
        onPressed: () => context.push('/expenses/add', extra: {'kind': 'shared'}),
        icon: const Icon(Icons.add),
        label: const Text('Add Roavan'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<JaspController>().refreshFromRemote(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 96),
          children: [
          ModeBanner(remote: app.usingRemote),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Roavan total', style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 6),
                    MoneyText(total, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${items.length} shared ${items.length == 1 ? 'expense' : 'expenses'} · personal stays private',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How much each paid', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final u in partners)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.payments_outlined),
                        title: Text(u.displayName),
                        subtitle: Text('Share ${formatPaise(shares[u.id] ?? 0)}'),
                        trailing: MoneyText(paid[u.id] ?? 0),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Who owes whom', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (nets.values.every((v) => v == 0) || nets.isEmpty)
                      const Text('Settled — nobody owes anyone.')
                    else
                      ...nets.entries.where((e) => e.value != 0).map((e) {
                        final name = app.userById(e.key).displayName;
                        final owed = e.value > 0;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(owed ? Icons.call_received : Icons.call_made),
                          title: Text(owed ? '$name owes you' : 'You owe $name'),
                          trailing: MoneyText(e.value.abs()),
                        );
                      }),
                    if (nets.values.any((v) => v != 0))
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonal(
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Settle Roavan?'),
                                content: const Text(
                                  'Records the outstanding balance. Personal expenses stay private.',
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Settle up')),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await app.settleUp();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Roavan settlement recorded')),
                                );
                              }
                            }
                          },
                          child: const Text('Settle up'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const ListTile(
            title: Text('Roavan expenses'),
            subtitle: Text('Also listed on Expenses. This tab is the shared summary.'),
          ),
          if (items.isEmpty)
            const EmptyState(
              icon: Icons.groups_outlined,
              title: 'No Roavan expenses',
              subtitle: 'Mark an expense as Roavan when both of you share it.',
            )
          else
            ...items.map(
              (e) => ListTile(
                leading: CircleAvatar(child: Icon(catalogIcon(app.categoryById(e.categoryId).iconName))),
                title: Text(e.title),
                subtitle: Text(
                  '${app.categoryById(e.categoryId).name} · paid by ${app.userById(e.paidByUserId).displayName} · ${ymd(e.spentAt)}',
                ),
                trailing: MoneyText(e.amountPaise),
                onTap: () => context.push('/expenses/${e.id}'),
              ),
            ),
        ],
        ),
      ),
    );
  }
}
