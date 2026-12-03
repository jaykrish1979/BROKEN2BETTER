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
      filters = const ExpenseFilters(sharedOnly: true, kind: ExpenseKind.shared);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: filters.from != null && filters.to != null
          ? DateTimeRange(start: filters.from!, end: filters.to!)
          : DateTimeRange(start: DateTime(now.year, now.month, 1), end: now),
    );
    if (picked == null) return;
    setState(() {
      filters = filters.copyWith(from: picked.start, to: picked.end);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final items = app.visibleExpenses(filters.copyWith(query: _search.text));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.sharedOnly ? 'Roavan' : 'Expenses'),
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
        heroTag: 'fab-expenses',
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
                    label: const Text('Roavan'),
                    selected: filters.kind == ExpenseKind.shared,
                    onSelected: (on) => setState(() {
                      filters = on
                          ? filters.copyWith(kind: ExpenseKind.shared)
                          : filters.copyWith(clearKind: true);
                    }),
                  ),
                  const SizedBox(width: 8),
                ],
                FilterChip(
                  label: Text(
                    filters.from == null
                        ? 'Date range'
                        : '${ymd(filters.from!)} → ${ymd(filters.to ?? filters.from!)}',
                  ),
                  selected: filters.from != null,
                  onSelected: (_) => _pickRange(),
                  onDeleted: filters.from == null
                      ? null
                      : () => setState(() => filters = filters.copyWith(clearFrom: true, clearTo: true)),
                ),
                const SizedBox(width: 8),
                ...app.paymentMethods.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(catalogIcon(p.iconName), size: 16),
                      label: Text(p.name),
                      selected: filters.paymentMethodId == p.id,
                      onSelected: (on) => setState(() {
                        filters = on
                            ? filters.copyWith(paymentMethodId: p.id)
                            : filters.copyWith(clearPayment: true);
                      }),
                    ),
                  ),
                ),
                ...app.categories.take(8).map(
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
            child: RefreshIndicator(
              onRefresh: () => context.read<JaspController>().refreshFromRemote(),
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 80),
                        EmptyState(icon: Icons.search_off, title: 'Nothing matches'),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final e = items[i];
                        return ListTile(
                          leading: CircleAvatar(child: Icon(catalogIcon(app.categoryById(e.categoryId).iconName))),
                          title: Text(e.title),
                          subtitle: Text(
                            '${app.categoryById(e.categoryId).name} · ${kindLabel(e.kind)} · ${app.paymentById(e.paymentMethodId).name} · ${ymd(e.spentAt)}',
                          ),
                          trailing: MoneyText(e.amountPaise),
                          onTap: () => context.push('/expenses/${e.id}'),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
