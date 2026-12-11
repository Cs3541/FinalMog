import 'package:flutter/material.dart';

import '../models/auth_model.dart';
import '../presenters/login_presenter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final LoginPresenter _presenter = LoginPresenter(AuthModel());

  Future<void> _signIn() async {
    setState(() => _presenter.isLoading = true);
    await _presenter.signInWithGoogle();
    if (mounted) setState(() {});
  }

  Future<void> _signInAsGuest() async {
    setState(() => _presenter.isLoading = true);
    await _presenter.signInAsGuest();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MOG',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),
                if (_presenter.isLoading)
                  const CircularProgressIndicator()
                else ...[
                  ElevatedButton.icon(
                    onPressed: _signIn,
                    icon: const Icon(Icons.login),
                    label: const Text('Sign in with Google'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _signInAsGuest,
                    child: const Text('Continue as Guest'),
                  ),
                ],
                if (_presenter.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _presenter.errorMessage!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}