import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/controller.dart';
import '../../../data/models.dart';
import '../../../data/money.dart';
import '../../../ui/widgets.dart';
import 'receipt_prefill.dart';

class ReceiptsInboxScreen extends StatelessWidget {
  const ReceiptsInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final open = app.receipts.where((r) => r.isUnattached).toList();
    final attached = app.receipts.where((r) => !r.isUnattached).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Receipts inbox')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-receipts',
        onPressed: () => _scan(context),
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('Scan'),
      ),
      body: ListView(
        children: [
          const ListTile(
            title: Text('Unattached'),
            subtitle: Text('Scan first, turn into an expense when you are ready. Review OCR before save.'),
          ),
          if (open.isEmpty)
            const EmptyState(icon: Icons.inbox_outlined, title: 'Inbox is clear', subtitle: 'Scan a receipt or UPI screenshot.'),
          ...open.map((r) => ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(r.merchant ?? r.filename),
                subtitle: Text(ymd(r.createdAt)),
                trailing: r.amountPaise == null ? null : MoneyText(r.amountPaise!),
                onTap: () => context.push('/expenses/add', extra: {
                  'receiptId': r.id,
                  'merchant': r.merchant,
                  'amountPaise': r.amountPaise,
                }),
              )),
          const Divider(),
          const ListTile(title: Text('Attached')),
          if (attached.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Nothing attached yet.'),
            ),
          ...attached.map((r) => ListTile(
                leading: const Icon(Icons.link),
                title: Text(r.merchant ?? r.filename),
                subtitle: Text(r.expenseId == null ? '' : 'Expense ${r.expenseId}'),
                onTap: r.expenseId == null ? null : () => context.push('/expenses/${r.expenseId}'),
              )),
        ],
      ),
    );
  }

  Future<void> _scan(BuildContext context) async {
    final app = context.read<JaspController>();
    final prefill = await context.push<ExpensePrefill>('/receipts/scan');
    if (prefill == null) return;
    final amount = prefill.amountInr == null ? null : parseRupeesToPaise(prefill.amountInr!);
    await app.saveReceipt(
      ReceiptInboxItem(
        id: prefill.attachmentId ?? app.newId(),
        filename: 'scan.jpg',
        createdAt: DateTime.now(),
        merchant: prefill.merchant,
        amountPaise: amount,
      ),
    );
  }
}
