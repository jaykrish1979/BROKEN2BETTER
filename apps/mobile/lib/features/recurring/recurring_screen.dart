import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-recurring',
        onPressed: () => _edit(context),
        child: const Icon(Icons.add),
      ),
      body: app.recurring.isEmpty
          ? const EmptyState(
              icon: Icons.repeat,
              title: 'No templates',
              subtitle: 'Rent, internet, and other repeats. Personal stays private; Roavan is shared.',
            )
          : ListView(
              children: [
                for (final r in app.recurring)
                  ListTile(
                    leading: CircleAvatar(child: Icon(catalogIcon(app.categoryById(r.categoryId).iconName))),
                    title: Text(r.title),
                    subtitle: Text(
                      '${kindLabel(r.kind)} · ${r.interval.name} · next ${ymd(r.nextRunOn)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MoneyText(r.amountPaise),
                        IconButton(
                          tooltip: 'Generate now',
                          onPressed: () async {
                            await app.generateRecurring(r);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Added ${r.title}')),
                              );
                            }
                          },
                          icon: const Icon(Icons.play_arrow),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final app = context.read<JaspController>();
    final title = TextEditingController();
    final amount = TextEditingController();
    var kind = ExpenseKind.personal;
    var interval = RecurringInterval.monthly;
    var categoryId = app.categories.any((c) => c.id == 'cat-rent') ? 'cat-rent' : app.categories.first.id;
    var paymentId = app.paymentMethods.first.id;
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
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'Title (rent, Jio Fiber, …)')),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Amount INR'),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ExpenseKind>(
                    segments: const [
                      ButtonSegment(value: ExpenseKind.personal, label: Text('Personal')),
                      ButtonSegment(value: ExpenseKind.shared, label: Text('Roavan')),
                    ],
                    selected: {kind},
                    onSelectionChanged: (set) => setLocal(() => kind = set.first),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<RecurringInterval>(
                    value: interval,
                    decoration: const InputDecoration(labelText: 'Interval'),
                    items: [
                      for (final i in RecurringInterval.values)
                        DropdownMenuItem(value: i, child: Text(i.name)),
                    ],
                    onChanged: (v) => setLocal(() => interval = v ?? interval),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: categoryId,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      for (final c in app.categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setLocal(() => categoryId = v ?? categoryId),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: paymentId,
                    decoration: const InputDecoration(labelText: 'Payment method'),
                    items: [
                      for (final c in app.paymentMethods) DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setLocal(() => paymentId = v ?? paymentId),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save template')),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
        );
      },
    );
    if (ok != true) return;
    await app.saveRecurring(
      RecurringTemplate(
        id: app.newId(),
        title: title.text.trim().isEmpty ? 'Recurring' : title.text.trim(),
        amountPaise: parseRupeesToPaise(amount.text),
        kind: kind,
        interval: interval,
        nextRunOn: DateTime.now(),
        ownerId: app.me!.id,
        paidByUserId: app.me!.id,
        categoryId: categoryId,
        paymentMethodId: paymentId,
      ),
    );
  }
}
