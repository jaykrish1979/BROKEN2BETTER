import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _bioError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _go());
  }

  Future<void> _go() async {
    final app = context.read<JaspController>();
    if (app.booting) return;
    if (app.awaitingBiometric) return;
    if (!mounted) return;
    context.go(app.isLoggedIn ? '/home' : '/login');
  }

  Future<void> _bio() async {
    final ok = await context.read<JaspController>().unlockBiometric();
    if (!mounted) return;
    if (ok) {
      context.go('/home');
    } else {
      setState(() => _bioError = 'Biometric not available — use password, or tap continue as stub.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    if (!app.booting && !app.awaitingBiometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _go());
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_balance_wallet, size: 72, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text('JASP', style: Theme.of(context).textTheme.displaySmall),
              const Text('Joint And Shared Payments'),
              const SizedBox(height: 32),
              if (app.booting) const CircularProgressIndicator(),
              if (app.awaitingBiometric) ...[
                const Text('Unlock with biometrics (local stub if no hardware).'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _bio,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Unlock'),
                ),
                TextButton(
                  onPressed: () {
                    context.read<JaspController>().skipBiometricToLogin();
                    context.go('/login');
                  },
                  child: const Text('Use password'),
                ),
                if (_bioError != null) Text(_bioError!, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
