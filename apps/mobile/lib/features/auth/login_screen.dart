import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import 'auth_rules.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _pin = TextEditingController();
  final _email = TextEditingController();
  bool _showGmail = false;
  bool _obscurePin = true;
  bool _loadedLastEmail = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedLastEmail) return;
    _loadedLastEmail = true;
    final last = context.read<JaspController>().lastEmail ?? '';
    _email.text = last;
    _showGmail = last.isNotEmpty;
  }

  @override
  void dispose() {
    _pin.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    try {
      await context.read<JaspController>().login(
            pin: _pin.text.trim(),
            email: _showGmail ? _email.text.trim() : null,
          );
      if (mounted) context.go('/home');
    } catch (e) {
      if (!mounted) return;
      if (gmailRequiredError(e)) {
        setState(() => _showGmail = true);
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<JaspController>().busy;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            Text('Sign in', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            const Text(
              'Use the PIN you chose at registration. Enter Gmail only if two members share the same PIN.',
            ),
            const SizedBox(height: 24),
            Form(
              key: _form,
              child: Column(
                children: [
                  TextFormField(
                    controller: _pin,
                    obscureText: _obscurePin,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    decoration: InputDecoration(
                      labelText: 'PIN',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscurePin = !_obscurePin),
                        icon: Icon(_obscurePin ? Icons.visibility : Icons.visibility_off),
                      ),
                    ),
                    validator: (v) => isValidPin(v ?? '') ? null : 'PIN must be 4–8 digits',
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  if (_showGmail) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Gmail'),
                      validator: (v) {
                        if (!_showGmail) return null;
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'Enter Gmail to continue';
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _showGmail = !_showGmail),
                child: Text(_showGmail ? 'Hide Gmail' : 'Need Gmail?'),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: busy ? null : _submit,
              child: busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Continue'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push('/register'),
              child: const Text('Create account'),
            ),
          ],
        ),
      ),
    );
  }
}
