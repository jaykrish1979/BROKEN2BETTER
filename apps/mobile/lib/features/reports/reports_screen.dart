import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late int year;
  late int month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    year = now.year;
    month = now.month;
  }

  void _shift(int delta) {
    final d = DateTime(year, month + delta, 1);
    setState(() {
      year = d.year;
      month = d.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly reports'),
        actions: [
          IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
          Center(child: Text('$month/$year')),
          IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'A closeable period summary — not an employee report. Personal stays private. Roavan is visible to both of you.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          _Section(kind: ExpenseKind.personal, year: year, month: month),
          const SizedBox(height: 16),
          _Section(kind: ExpenseKind.shared, year: year, month: month),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.kind, required this.year, required this.month});

  final ExpenseKind kind;
  final int year;
  final int month;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final closed = app.closedReport(year: year, month: month, kind: kind);
    final snap = closed?.snapshot ?? app.liveMonthSnapshot(year: year, month: month, kind: kind);
    final total = ((num.tryParse('${snap['totalInr']}') ?? 0) * 100).round();
    final count = snap['count'] as int? ?? 0;
    final cats = ((snap['byCategory'] as List?) ?? const []).cast<dynamic>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(kindLabel(kind), style: Theme.of(context).textTheme.titleMedium),
                ),
                Chip(label: Text(closed == null ? 'Open' : 'Closed')),
              ],
            ),
            const SizedBox(height: 8),
            MoneyText(total, style: Theme.of(context).textTheme.headlineSmall),
            Text('$count lines'),
            const SizedBox(height: 8),
            ...cats.take(6).map((raw) {
              final row = Map<String, dynamic>.from(raw as Map);
              final paise = ((num.tryParse('${row['amountInr']}') ?? 0) * 100).round();
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(app.categoryById(row['key'] as String).name),
                trailing: Text(formatPaise(paise)),
              );
            }),
            if (closed != null)
              Text(
                'Closed ${closed.closedAt == null ? '' : ymd(closed.closedAt!)}',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              FilledButton.tonal(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('Close ${kindLabel(kind)} $month/$year?'),
                      content: const Text('Freezes this summary. New expenses will still show on Home, but this report stays as-is.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Close month')),
                      ],
                    ),
                  );
                  if (ok == true) await app.closeMonth(year: year, month: month, kind: kind);
                },
                child: const Text('Close this month'),
              ),
          ],
        ),
      ),
    );
  }
}
