import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_preferences.dart';
import '../presenters/app_preferences_presenter.dart';

/// Settings controls that can be added to the existing Settings screen.
/// Sign-out remains owned by that screen.
class PersonalizationSettingsPanel extends StatefulWidget {
  const PersonalizationSettingsPanel({super.key});

  @override
  State<PersonalizationSettingsPanel> createState() =>
      _PersonalizationSettingsPanelState();
}

class _PersonalizationSettingsPanelState
    extends State<PersonalizationSettingsPanel> {
  final AppPreferencesPresenter _presenter = AppPreferencesPresenter.instance;
  final TextEditingController _locationController = TextEditingController();
  bool _locationEdited = false;
  bool _savingLocation = false;

  @override
  void initState() {
    super.initState();
    _presenter.loadForUser(FirebaseAuth.instance.currentUser?.uid);
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _save(AppPreferences next) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      _showMessage('Sign in to save settings for your account.');
      return;
    }

    final error = await _presenter.saveForUser(userId, next);
    if (error != null) _showMessage(error);
  }

  Future<void> _saveLocation(AppPreferences current) async {
    setState(() => _savingLocation = true);
    final next = current.copyWith(location: _locationController.text.trim());
    final userId = FirebaseAuth.instance.currentUser?.uid;
    final error = userId == null
        ? 'Sign in to save settings for your account.'
        : await _presenter.saveForUser(userId, next);

    if (!mounted) return;
    setState(() {
      _savingLocation = false;
      if (error == null) _locationEdited = false;
    });
    _showMessage(error ?? 'Location saved on this device.');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppPreferences>(
      valueListenable: _presenter.preferences,
      builder: (context, preferences, _) {
        if (!_locationEdited &&
            _locationController.text != preferences.location) {
          _locationController.text = preferences.location;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Personalize your app',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 20),
              _sectionCard(
                context,
                title: 'Color scheme',
                subtitle: 'Changes apply throughout the app.',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ThemePreset.values.map((preset) {
                    return ChoiceChip(
                      label: Text(preset.label),
                      avatar: CircleAvatar(backgroundColor: preset.seedColor),
                      selected: preferences.themePreset == preset,
                      onSelected: (_) =>
                          _save(preferences.copyWith(themePreset: preset)),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                context,
                title: 'Text size',
                subtitle: 'Choose a size for text across the app.',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppPreferences.supportedTextSizes.map((size) {
                    return ChoiceChip(
                      label: Text('$size%'),
                      selected: preferences.textSizePercent == size,
                      onSelected: (_) =>
                          _save(preferences.copyWith(textSizePercent: size)),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                context,
                title: 'Location',
                subtitle: 'Choose a city or region manually.',
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _locationController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'For example, Duluth, MN',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _locationEdited = true,
                        onSubmitted: (_) => _saveLocation(preferences),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _savingLocation
                          ? null
                          : () => _saveLocation(preferences),
                      child: _savingLocation
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Settings are saved on this device for your signed-in account.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
