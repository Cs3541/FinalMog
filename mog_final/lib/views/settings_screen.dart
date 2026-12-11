import 'package:flutter/material.dart';
import '../presenters/settings_presenter.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton(
        onPressed: SettingsPresenter().signOut,
        child: const Text('Sign out'),
      ),
    );
  }
}