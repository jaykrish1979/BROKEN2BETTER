import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: app.notices.isEmpty
          ? const EmptyState(icon: Icons.notifications_none, title: 'No notifications')
          : ListView.builder(
              itemCount: app.notices.length,
              itemBuilder: (context, i) {
                final n = app.notices.reversed.toList()[i];
                return ListTile(
                  leading: Icon(
                    n.kind.startsWith('budget') ? Icons.savings_outlined : Icons.info_outline,
                    color: n.read ? null : Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(n.title, style: n.read ? null : const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${n.body}\n${ymd(n.createdAt)}'),
                  isThreeLine: true,
                  onTap: () async {
                    await app.markNoticeRead(n.id);
                    if (n.expenseId != null && context.mounted) {
                      context.push('/expenses/${n.expenseId}');
                    }
                  },
                );
              },
            ),
    );
  }
}
