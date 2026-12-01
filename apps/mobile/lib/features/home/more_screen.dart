import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('Budgets'),
            onTap: () => context.push('/budgets'),
          ),
          ListTile(
            leading: const Icon(Icons.pie_chart_outline),
            title: const Text('Analytics'),
            onTap: () => context.push('/analytics'),
          ),
          ListTile(
            leading: const Icon(Icons.handshake_outlined),
            title: const Text('Settlements'),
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
        ],
      ),
    );
  }
}
