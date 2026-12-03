import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class SettlementsScreen extends StatelessWidget {
  const SettlementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final nets = app.nets();
    return Scaffold(
      appBar: AppBar(title: const Text('Roavan settlements')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-settlements',
        onPressed: () => _record(context),
        icon: const Icon(Icons.add),
        label: const Text('Record'),
      ),
      body: ListView(
        children: [
          if (nets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: FilledButton(
                onPressed: () async {
                  await app.settleUp();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Roavan settlement recorded')),
                    );
                  }
                },
                child: const Text('Settle up'),
              ),
            ),
          const ListTile(title: Text('Outstanding')),
          if (nets.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('All settled.'),
            ),
          ...nets.entries.map((e) {
            final name = app.userById(e.key).displayName;
            final owed = e.value >= 0;
            return ListTile(
              leading: Icon(owed ? Icons.call_received : Icons.call_made),
              title: Text(owed ? '$name owes you' : 'You owe $name'),
              trailing: MoneyText(e.value.abs()),
            );
          }),
          const Divider(),
          const ListTile(title: Text('History')),
          if (app.settlements.isEmpty)
            const EmptyState(icon: Icons.handshake_outlined, title: 'No settlements yet'),
          ...app.settlements.reversed.map(
            (s) => ListTile(
              title: Text(
                '${app.userById(s.fromUserId).displayName} → ${app.userById(s.toUserId).displayName}',
              ),
              subtitle: Text('${ymd(s.settledAt)}${s.note == null ? '' : ' · ${s.note}'}'),
              trailing: MoneyText(s.amountPaise),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _record(BuildContext context) async {
    final app = context.read<JaspController>();
    final me = app.me!;
    final others = app.users.where((u) => u.id != me.id).toList();
    if (others.isEmpty) return;
    var from = me.id;
    var to = others.first.id;
    final amount = TextEditingController();
    final note = TextEditingController();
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
                  DropdownButtonFormField<String>(
                    value: from,
                    decoration: const InputDecoration(labelText: 'From'),
                    items: [
                      for (final u in app.users) DropdownMenuItem(value: u.id, child: Text(u.displayName)),
                    ],
                    onChanged: (v) => setLocal(() => from = v ?? from),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: to,
                    decoration: const InputDecoration(labelText: 'To'),
                    items: [
                      for (final u in app.users) DropdownMenuItem(value: u.id, child: Text(u.displayName)),
                    ],
                    onChanged: (v) => setLocal(() => to = v ?? to),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Amount INR'),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: note, decoration: const InputDecoration(labelText: 'Note')),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Save settlement'),
                  ),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
        );
      },
    );
    if (ok != true) return;
    await app.saveSettlement(
      Settlement(
        id: app.newId(),
        fromUserId: from,
        toUserId: to,
        amountPaise: parseRupeesToPaise(amount.text),
        settledAt: DateTime.now(),
        note: note.text.trim().isEmpty ? null : note.text.trim(),
      ),
    );
  }
}
