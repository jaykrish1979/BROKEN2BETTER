import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Trips')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _create(context),
        child: const Icon(Icons.add),
      ),
      body: app.trips.isEmpty
          ? const EmptyState(icon: Icons.luggage_outlined, title: 'No trips yet')
          : ListView.builder(
              itemCount: app.trips.length,
              itemBuilder: (context, i) {
                final t = app.trips[i];
                final spent = app
                    .visibleExpenses(ExpenseFilters(tripId: t.id))
                    .fold<int>(0, (s, e) => s + e.amountPaise);
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.luggage_outlined)),
                  title: Text(t.name),
                  subtitle: Text('${t.place ?? '—'} · ${ymd(t.startsOn)}'),
                  trailing: MoneyText(spent),
                  onTap: () => context.push('/trips/${t.id}'),
                );
              },
            ),
    );
  }

  Future<void> _create(BuildContext context) async {
    final app = context.read<JaspController>();
    final name = TextEditingController();
    final place = TextEditingController();
    final selected = {for (final u in app.users) u.id: true};
    var start = DateTime.now();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom, left: 16, right: 16, top: 16),
          child: StatefulBuilder(
            builder: (ctx, setLocal) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: name, decoration: const InputDecoration(labelText: 'Trip name')),
                    const SizedBox(height: 8),
                    TextField(controller: place, decoration: const InputDecoration(labelText: 'Place')),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Starts ${ymd(start)}'),
                      onTap: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: start,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (d != null) setLocal(() => start = d);
                      },
                    ),
                    ...app.users.map(
                      (u) => CheckboxListTile(
                        value: selected[u.id],
                        title: Text(u.displayName),
                        onChanged: (v) => setLocal(() => selected[u.id] = v ?? false),
                      ),
                    ),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create trip')),
                    const SizedBox(height: 16),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await app.saveTrip(
      Trip(
        id: app.newId(),
        name: name.text.trim(),
        place: place.text.trim().isEmpty ? null : place.text.trim(),
        startsOn: start,
        memberIds: selected.entries.where((e) => e.value).map((e) => e.key).toList(),
        ownerId: app.me!.id,
      ),
    );
  }
}
