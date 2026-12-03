import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/controller.dart';

/// Visible sign-out control for Settings, Profile, and More.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key, this.compact = false});

  final bool compact;

  Future<void> _logout(BuildContext context) async {
    await context.read<JaspController>().logout();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (compact) {
      return ListTile(
        leading: Icon(Icons.logout, color: scheme.error),
        title: Text('Log out', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600)),
        subtitle: const Text('Return to PIN sign-in'),
        onTap: () => _logout(context),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            foregroundColor: scheme.error,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: () => _logout(context),
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
      ),
    );
  }
}
