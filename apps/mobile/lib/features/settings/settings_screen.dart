import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/defaults.dart';
import '../../data/models.dart';
import '../../ui/logout_button.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _base;

  @override
  void initState() {
    super.initState();
    _base = TextEditingController(text: context.read<JaspController>().settings.apiBaseUrl);
  }

  @override
  void dispose() {
    _base.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Account', style: Theme.of(context).textTheme.titleMedium),
          Text(app.me?.displayName ?? '', style: Theme.of(context).textTheme.titleLarge),
          if ((app.me?.email ?? '').isNotEmpty) Text(app.me!.email),
          const LogoutButton(),
          const SizedBox(height: 24),
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeChoice>(
            segments: const [
              ButtonSegment(value: ThemeChoice.system, label: Text('System')),
              ButtonSegment(value: ThemeChoice.light, label: Text('Light')),
              ButtonSegment(value: ThemeChoice.dark, label: Text('Dark')),
            ],
            selected: {app.settings.theme},
            onSelectionChanged: (set) => app.updateSettings(app.settings.copyWith(theme: set.first)),
          ),
          const SizedBox(height: 24),
          Text('API', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            'Default: https://jasp.roavan.in/v1. Local Nest: http://10.0.2.2:3000/v1 (emulator) or http://<lan-ip>:3000/v1.',
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _base,
            decoration: const InputDecoration(labelText: 'Nest base URL'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: () => app.updateSettings(
              app.settings.copyWith(apiBaseUrl: normalizeApiBaseUrl(_base.text.trim())),
            ),
            child: const Text('Save API URL'),
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Biometric login'),
            subtitle: const Text('Asked on splash when a session is stored. Hardware optional.'),
            value: app.settings.biometricEnabled,
            onChanged: (v) => app.updateSettings(app.settings.copyWith(biometricEnabled: v)),
          ),
          const SizedBox(height: 24),
          Text('About', style: Theme.of(context).textTheme.titleMedium),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('JASP'),
            subtitle: Text('Joint And Shared Payments · INR · Phase 1 users Jayan & Shinoj'),
          ),
        ],
      ),
    );
  }
}
