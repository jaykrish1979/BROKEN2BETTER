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
    final todayStart = DateTime(now.year, now.month, now.day);
    final monthStart = DateTime(now.year, now.month, 1);
    final yearStart = DateTime(now.year, 1, 1);
    final today = app.spentInRange(from: todayStart, to: now);
    final month = app.spentInRange(from: monthStart, to: now);
    final year = app.spentInRange(from: yearStart, to: now);
    final overall = app.budgets.cast<Budget?>().firstWhere(
          (b) => b!.isOverall && b.month == now.month && b.year == now.year && b.ownerId == app.me?.id,
          orElse: () => null,
        );
    final recent = app.visibleExpenses().take(5).toList();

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
        onPressed: () => context.push('/expenses/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          ModeBanner(remote: app.usingRemote),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _SummaryCard(label: 'Today', paise: today),
                const SizedBox(width: 8),
                _SummaryCard(label: 'This month', paise: month),
                const SizedBox(width: 8),
                _SummaryCard(label: 'This year', paise: year),
              ],
            ),
          ),
          if (overall != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _BudgetCard(budget: overall, flag: app.budgetFlag(overall)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
                  avatar: const Icon(Icons.handshake_outlined, size: 18),
                  label: const Text('Settlements'),
                  onPressed: () => context.push('/settlements'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.pie_chart_outline, size: 18),
                  label: const Text('Analytics'),
                  onPressed: () => context.push('/analytics'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.savings_outlined, size: 18),
                  label: const Text('Budgets'),
                  onPressed: () => context.push('/budgets'),
                ),
              ],
            ),
          ),
          ListTile(
            title: const Text('Recent'),
            trailing: TextButton(onPressed: () => context.go('/home/expenses'), child: const Text('See all')),
          ),
          if (recent.isEmpty)
            const EmptyState(icon: Icons.receipt_long, title: 'No expenses yet', subtitle: 'Add one or scan a receipt.'),
          ...recent.map(
            (e) => ListTile(
              leading: CircleAvatar(child: Icon(catalogIcon(app.categoryById(e.categoryId).iconName))),
              title: Text(e.title),
              subtitle: Text('${kindLabel(e.kind)} · ${ymd(e.spentAt)}'),
              trailing: MoneyText(app.visibleExpenses().contains(e) ? e.amountPaise : e.amountPaise),
              onTap: () => context.push('/expenses/${e.id}'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.paise});

  final String label;
  final int paise;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              MoneyText(paise, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.budget, required this.flag});

  final Budget budget;
  final BudgetFlag flag;

  @override
  Widget build(BuildContext context) {
    final ratio = flag.ratio.clamp(0, 1).toDouble();
    final status = flag.hit100
        ? '100% — cap reached'
        : flag.hit80
            ? '80% — slow down'
            : 'On track';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Monthly budget', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: ratio),
            const SizedBox(height: 8),
            Text('${formatPaise(flag.spent)} of ${formatPaise(budget.limitPaise)} · $status'),
          ],
        ),
      ),
    );
  }
}
