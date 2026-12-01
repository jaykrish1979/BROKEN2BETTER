import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class ExpenseListScreen extends StatefulWidget {
  const ExpenseListScreen({super.key, this.sharedOnly = false});

  final bool sharedOnly;

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  ExpenseFilters filters = const ExpenseFilters();
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.sharedOnly) {
      filters = const ExpenseFilters(sharedOnly: true);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final items = app.visibleExpenses(filters.copyWith(query: _search.text));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.sharedOnly ? 'Shared expenses' : 'Expenses'),
        actions: [
          if (!widget.sharedOnly)
            IconButton(
              tooltip: 'Settlements',
              onPressed: () => context.push('/settlements'),
              icon: const Icon(Icons.handshake_outlined),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/expenses/add', extra: widget.sharedOnly ? {'kind': 'shared'} : null),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search title, merchant, notes',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                if (!widget.sharedOnly) ...[
                  FilterChip(
                    label: const Text('Personal'),
                    selected: filters.kind == ExpenseKind.personal,
                    onSelected: (on) => setState(() {
                      filters = on
                          ? filters.copyWith(kind: ExpenseKind.personal)
                          : filters.copyWith(clearKind: true);
                    }),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Shared'),
                    selected: filters.kind == ExpenseKind.shared,
                    onSelected: (on) => setState(() {
                      filters = on
                          ? filters.copyWith(kind: ExpenseKind.shared)
                          : filters.copyWith(clearKind: true);
                    }),
                  ),
                  const SizedBox(width: 8),
                ],
                ...Necessity.values.map(
                  (n) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(necessityLabel(n)),
                      selected: filters.necessity == n,
                      onSelected: (on) => setState(() {
                        filters = on ? filters.copyWith(necessity: n) : filters.copyWith(clearNecessity: true);
                      }),
                    ),
                  ),
                ),
                ...app.categories.take(6).map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          avatar: Icon(catalogIcon(c.iconName), size: 16),
                          label: Text(c.name),
                          selected: filters.categoryId == c.id,
                          onSelected: (on) => setState(() {
                            filters = on
                                ? filters.copyWith(categoryId: c.id)
                                : filters.copyWith(clearCategory: true);
                          }),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(icon: Icons.search_off, title: 'Nothing matches')
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final e = items[i];
                      return ListTile(
                        leading: CircleAvatar(child: Icon(catalogIcon(app.categoryById(e.categoryId).iconName))),
                        title: Text(e.title),
                        subtitle: Text(
                          '${app.categoryById(e.categoryId).name} · ${kindLabel(e.kind)} · ${necessityLabel(e.necessity)} · ${ymd(e.spentAt)}',
                        ),
                        trailing: MoneyText(e.amountPaise),
                        onTap: () => context.push('/expenses/${e.id}'),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
