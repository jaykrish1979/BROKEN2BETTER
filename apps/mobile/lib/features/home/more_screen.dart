import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../ui/logout_button.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final inbox = app.receipts.where((r) => r.isUnattached).length;
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Profile'),
            subtitle: Text(app.me?.email ?? ''),
            onTap: () => context.push('/profile'),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () => context.push('/settings'),
          ),
          const LogoutButton(compact: true),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('Budgets'),
            subtitle: const Text('Personal private · Roavan shared'),
            onTap: () => context.push('/budgets'),
          ),
          ListTile(
            leading: const Icon(Icons.pie_chart_outline),
            title: const Text('Analytics'),
            onTap: () => context.push('/analytics'),
          ),
          ListTile(
            leading: const Icon(Icons.summarize_outlined),
            title: const Text('Monthly reports'),
            subtitle: const Text('Closeable period summaries'),
            onTap: () => context.push('/reports'),
          ),
          ListTile(
            leading: Badge(
              isLabelVisible: inbox > 0,
              label: Text('$inbox'),
              child: const Icon(Icons.inbox_outlined),
            ),
            title: const Text('Receipts inbox'),
            onTap: () => context.push('/receipts'),
          ),
          ListTile(
            leading: const Icon(Icons.repeat),
            title: const Text('Recurring'),
            subtitle: const Text('Rent, internet, and the rest'),
            onTap: () => context.push('/recurring'),
          ),
          ListTile(
            leading: const Icon(Icons.handshake_outlined),
            title: const Text('Settlements'),
            subtitle: const Text('Roavan who-owes-whom'),
            onTap: () => context.push('/settlements'),
          ),
          ListTile(
            leading: Badge(
              isLabelVisible: app.unreadNotices > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
            title: const Text('Notifications'),
            onTap: () => context.push('/notifications'),
          ),
        ],
      ),
    );
  }
}
