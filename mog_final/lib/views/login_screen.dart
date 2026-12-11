import 'package:flutter/material.dart';
import '../presenters/login_presenter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final LoginPresenter _presenter = LoginPresenter();

  Future<void> _googleLogin() async {
    await _presenter.signInWithGoogle();
    if (mounted) setState(() {});
  }

  Future<void> _guestLogin() async {
    await _presenter.signInAsGuest();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: _googleLogin,
              child: const Text('Sign in with Google'),
            ),
            TextButton(
              onPressed: _guestLogin,
              child: const Text('Continue as Guest'),
            ),
            if (_presenter.error != null) Text(_presenter.error!),
          ],
        ),
      ),
    );
  }
}