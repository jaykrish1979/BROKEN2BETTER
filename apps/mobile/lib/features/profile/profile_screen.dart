import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final me = app.me;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          const SizedBox(height: 16),
          CircleAvatar(
            radius: 36,
            child: Text(me?.displayName.substring(0, 1) ?? '?'),
          ),
          const SizedBox(height: 12),
          Text(me?.displayName ?? '', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          Text(me?.email ?? '', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Center(
            child: Chip(label: Text(app.usingRemote ? 'JWT session' : 'Local demo session')),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Biometric unlock'),
            subtitle: const Text('Local flag. Uses device biometrics when present; otherwise a stub confirm.'),
            value: app.settings.biometricEnabled,
            onChanged: (v) => app.updateSettings(app.settings.copyWith(biometricEnabled: v)),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () => context.push('/settings'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () async {
              await app.logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}
