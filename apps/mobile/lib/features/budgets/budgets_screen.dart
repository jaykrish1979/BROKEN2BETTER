import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final now = DateTime.now();
    final mine = app.budgets.where((b) {
      if (b.month != now.month || b.year != now.year) return false;
      if (b.kind == ExpenseKind.shared) return true;
      return b.ownerId == app.me?.id;
    }).toList();
    return Scaffold(
      appBar: AppBar(title: Text('Budgets · ${now.month}/${now.year}')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-budgets',
        onPressed: () => _edit(context),
        child: const Icon(Icons.add),
      ),
      body: mine.isEmpty
          ? const EmptyState(
              icon: Icons.savings_outlined,
              title: 'No budgets this month',
              subtitle: 'Set an overall cap and optional per-category caps. 80% and 100% flags show in-app.',
            )
          : ListView(
              children: [
                for (final b in mine)
                  _BudgetTile(budget: b, flag: app.budgetFlag(b)),
              ],
            ),
    );
  }

  Future<void> _edit(BuildContext context, {Budget? existing}) async {
    final app = context.read<JaspController>();
    final now = DateTime.now();
    String? categoryId = existing?.categoryId;
    var kind = existing?.kind ?? ExpenseKind.personal;
    final amount = TextEditingController(
      text: existing == null ? '' : (existing.limitPaise / 100).toStringAsFixed(0),
    );
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom, left: 16, right: 16, top: 16),
          child: StatefulBuilder(
            builder: (ctx, setLocal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<ExpenseKind>(
                    segments: const [
                      ButtonSegment(value: ExpenseKind.personal, label: Text('Personal')),
                      ButtonSegment(value: ExpenseKind.shared, label: Text('Roavan')),
                    ],
                    selected: {kind},
                    onSelectionChanged: (set) => setLocal(() => kind = set.first),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    value: categoryId,
                    decoration: const InputDecoration(labelText: 'Scope'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Overall')),
                      for (final c in app.categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setLocal(() => categoryId = v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Monthly limit INR'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save budget')),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
        );
      },
    );
    if (ok != true) return;
    await app.saveBudget(
      Budget(
        id: existing?.id ?? app.newId(),
        categoryId: categoryId,
        month: now.month,
        year: now.year,
        limitPaise: parseRupeesToPaise(amount.text),
        ownerId: app.me!.id,
        kind: kind,
      ),
    );
  }
}

class _BudgetTile extends StatelessWidget {
  const _BudgetTile({required this.budget, required this.flag});

  final Budget budget;
  final BudgetFlag flag;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final name =
        '${budget.kind == ExpenseKind.shared ? 'Roavan' : 'Personal'} · ${budget.isOverall ? 'Overall' : app.categoryById(budget.categoryId!).name}';
    final status = flag.hit100
        ? '100%'
        : flag.hit80
            ? '80%'
            : '${(flag.ratio * 100).clamp(0, 999).toStringAsFixed(0)}%';
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(name, style: Theme.of(context).textTheme.titleMedium)),
                Chip(label: Text(status)),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: flag.ratio.clamp(0, 1).toDouble()),
            const SizedBox(height: 8),
            Text('${formatPaise(flag.spent)} of ${formatPaise(budget.limitPaise)}'),
          ],
        ),
      ),
    );
  }
}
