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
  final _password = TextEditingController();
  bool _obscurePin = true;
  bool _obscurePassword = true;
  bool _emailSignIn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final last = context.read<JaspController>().lastEmail ?? '';
    if (_email.text.isEmpty && last.isNotEmpty) _email.text = last;
  }

  @override
  void dispose() {
    _pin.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submitPin() async {
    if (!_form.currentState!.validate()) return;
    try {
      await context.read<JaspController>().login(pin: _pin.text.trim());
      if (mounted) context.go('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _submitEmail() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email and password are required for live sign-in')),
      );
      return;
    }
    try {
      await context.read<JaspController>().login(email: email, password: password);
      if (mounted) context.go('/home');
    } catch (e) {
      if (!mounted) return;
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
            Center(
              child: Image.asset('assets/icon/jasp.png', width: 88, height: 88),
            ),
            const SizedBox(height: 16),
            Text('Sign in', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            const Text(
              'Enter your PIN. Nothing is emailed. Personal expenses stay private; Roavan is shared.',
            ),
            const SizedBox(height: 24),
            Form(
              key: _form,
              child: TextFormField(
                controller: _pin,
                obscureText: _obscurePin,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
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
                validator: (v) => _emailSignIn || isValidPin(v ?? '') ? null : 'PIN must be 4–8 digits',
                onFieldSubmitted: (_) => _submitPin(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: busy ? null : _submitPin,
              child: busy && !_emailSignIn
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Continue'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push('/register'),
              child: const Text('Create account'),
            ),
            TextButton(
              onPressed: () => setState(() => _emailSignIn = !_emailSignIn),
              child: Text(_emailSignIn ? 'Hide email sign-in' : 'Sign in with email (live)'),
            ),
            if (_emailSignIn) ...[
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: _obscurePassword,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                  ),
                ),
                onSubmitted: (_) => _submitEmail(),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: busy ? null : _submitEmail,
                child: busy && _emailSignIn
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Sign in with email'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
