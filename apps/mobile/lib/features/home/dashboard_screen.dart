import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1));
    final mine = app.spentInRange(from: monthStart, to: monthEnd);
    final personal = app.spentInRange(from: monthStart, to: monthEnd, kind: ExpenseKind.personal);
    final roavan = app.householdSpentInRange(from: monthStart, to: monthEnd, kind: ExpenseKind.shared);
    final cats = app.categoryBreakdown(from: monthStart, to: monthEnd).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final recent = app.visibleExpenses().take(6).toList();
    final nets = app.nets();
    final over = app.budgets.where((b) {
      final mineBudget = b.kind == ExpenseKind.shared || b.ownerId == app.me?.id;
      return mineBudget && b.month == now.month && b.year == now.year && app.budgetFlag(b).hit80;
    }).toList();
    final unattached = app.receipts.where((r) => r.isUnattached).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${app.me?.displayName ?? 'there'}'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push('/notifications'),
            icon: Badge(
              isLabelVisible: app.unreadNotices > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-home',
        onPressed: () => context.push('/expenses/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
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
                    Text('This month', style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 6),
                    MoneyText(mine, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text('Your personal + your Roavan share', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _SplitCard(
                    label: 'Personal',
                    paise: personal,
                    icon: Icons.lock_outline,
                    onTap: () => context.go('/home/expenses'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SplitCard(
                    label: 'Roavan',
                    paise: roavan,
                    icon: Icons.groups_outlined,
                    onTap: () => context.go('/home/shared'),
                  ),
                ),
              ],
            ),
          ),
          if (over.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.warning_amber_outlined),
                  title: Text(
                    over.any((b) => app.budgetFlag(b).hit100) ? 'Budget over limit' : 'Budget warning',
                  ),
                  subtitle: Text(
                    over
                        .map((b) =>
                            '${b.kind == ExpenseKind.shared ? 'Roavan' : 'Personal'} ${b.isOverall ? 'overall' : app.categoryById(b.categoryId!).name}')
                        .join(' · '),
                  ),
                  onTap: () => context.push('/budgets'),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: _RoavanBalanceCard(nets: nets),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.document_scanner_outlined, size: 18),
                  label: const Text('Scan receipt'),
                  onPressed: () => context.push('/expenses/add', extra: {'scan': true}),
                ),
                ActionChip(
                  avatar: Badge(
                    isLabelVisible: unattached > 0,
                    label: Text('$unattached'),
                    child: const Icon(Icons.inbox_outlined, size: 18),
                  ),
                  label: const Text('Receipts'),
                  onPressed: () => context.push('/receipts'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.directions_car_outlined, size: 18),
                  label: const Text('Mileage'),
                  onPressed: () => context.push('/expenses/add', extra: {'mileage': true}),
                ),
                ActionChip(
                  avatar: const Icon(Icons.repeat, size: 18),
                  label: const Text('Recurring'),
                  onPressed: () => context.push('/recurring'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.summarize_outlined, size: 18),
                  label: const Text('Reports'),
                  onPressed: () => context.push('/reports'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.pie_chart_outline, size: 18),
                  label: const Text('Analytics'),
                  onPressed: () => context.push('/analytics'),
                ),
              ],
            ),
          ),
          ListTile(
            title: const Text('This month by category'),
            trailing: TextButton(onPressed: () => context.push('/analytics'), child: const Text('Charts')),
          ),
          if (cats.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('No spend yet this month.'),
            )
          else
            ...cats.take(5).map((e) {
              final max = cats.first.value == 0 ? 1 : cats.first.value;
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(app.categoryById(e.key).name)),
                        MoneyText(e.value, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(value: (e.value / max).clamp(0, 1)),
                  ],
                ),
              );
            }),
          ListTile(
            title: const Text('Recent'),
            trailing: TextButton(onPressed: () => context.go('/home/expenses'), child: const Text('See all')),
          ),
          if (recent.isEmpty)
            const EmptyState(icon: Icons.receipt_long, title: 'No expenses yet', subtitle: 'Add one, scan a receipt, or log mileage.'),
          ...recent.map(
            (e) => ListTile(
              leading: CircleAvatar(child: Icon(catalogIcon(app.categoryById(e.categoryId).iconName))),
              title: Text(e.title),
              subtitle: Text('${kindLabel(e.kind)} · ${ymd(e.spentAt)}'),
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

class _SplitCard extends StatelessWidget {
  const _SplitCard({required this.label, required this.paise, required this.icon, required this.onTap});

  final String label;
  final int paise;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 4),
              MoneyText(paise, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoavanBalanceCard extends StatelessWidget {
  const _RoavanBalanceCard({required this.nets});

  final Map<String, int> nets;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final outstanding = nets.entries.where((e) => e.value != 0).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Roavan balance', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (outstanding.isEmpty)
              const Text('Settled — nobody owes anyone.')
            else
              ...outstanding.map((e) {
                final name = app.userById(e.key).displayName;
                final owed = e.value > 0;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(owed ? Icons.call_received : Icons.call_made),
                  title: Text(owed ? '$name owes you' : 'You owe $name'),
                  trailing: MoneyText(e.value.abs()),
                );
              }),
            if (outstanding.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Settle Roavan?'),
                        content: const Text('Records the outstanding balance between you two. Personal expenses stay private.'),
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
    );
  }
}
