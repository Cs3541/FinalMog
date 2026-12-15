import 'dart:math' as math;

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
  static const List<String> _countries = ['United States', 'Canada'];

  final AppPreferencesPresenter _presenter = AppPreferencesPresenter.instance;
  String? _selectedCountry;
  bool _locationEdited = false;
  bool _savingLocation = false;
  bool _themeColorEdited = false;
  bool _savingThemeColor = false;
  Color _selectedThemeColor = const Color(0xFF246BFD);

  @override
  void initState() {
    super.initState();
    _presenter.loadForUser(FirebaseAuth.instance.currentUser?.uid);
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
    final country = _selectedCountry;
    if (country == null) {
      _showMessage('Choose a country first.');
      return;
    }

    setState(() => _savingLocation = true);
    final next = current.copyWith(
      location: country,
      locationCountry: country,
      locationState: '',
    );
    final userId = FirebaseAuth.instance.currentUser?.uid;
    final error = userId == null
        ? 'Sign in to save settings for your account.'
        : await _presenter.saveForUser(userId, next);

    if (!mounted) return;
    setState(() {
      _savingLocation = false;
      if (error == null) _locationEdited = false;
    });
    _showMessage(error ?? 'Location preference saved.');
  }

  Future<void> _saveThemeColor(AppPreferences current) async {
    setState(() => _savingThemeColor = true);
    final userId = FirebaseAuth.instance.currentUser?.uid;
    final error = userId == null
        ? 'Sign in to save settings for your account.'
        : await _presenter.saveForUser(
            userId,
            current.copyWith(themeSeedColor: _selectedThemeColor),
          );

    if (!mounted) return;
    setState(() {
      _savingThemeColor = false;
      if (error == null) _themeColorEdited = false;
    });
    _showMessage(error ?? 'Theme color saved.');
  }

  Future<void> _openColorPicker(AppPreferences preferences) async {
    final selectedColor = await showDialog<Color>(
      context: context,
      builder: (dialogContext) {
        var draftColor = _selectedThemeColor;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Choose a theme color'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ColorWheelPicker(
                  size: 200,
                  color: draftColor,
                  onChanged: (color) => setDialogState(() {
                    draftColor = color;
                  }),
                ),
                const SizedBox(height: 12),
                CircleAvatar(backgroundColor: draftColor, radius: 14),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, draftColor),
                child: const Text('Apply'),
              ),
            ],
          ),
        );
      },
    );

    if (selectedColor == null || !mounted) return;
    setState(() {
      _selectedThemeColor = selectedColor;
      _themeColorEdited = true;
    });
    await _saveThemeColor(preferences);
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
        if (!_themeColorEdited) {
          _selectedThemeColor = preferences.themeSeedColor;
        }
        if (!_locationEdited) {
          _selectedCountry = preferences.locationCountry.isEmpty
              ? null
              : preferences.locationCountry;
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
                subtitle: 'Choose one color for the app theme.',
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _savingThemeColor
                        ? null
                        : () => _openColorPicker(preferences),
                    icon: CircleAvatar(
                      radius: 10,
                      backgroundColor: _selectedThemeColor,
                    ),
                    label: const Text('Choose color'),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                context,
                title: 'Font',
                subtitle: 'Choose the text style used across the app.',
                child: DropdownButtonFormField<String>(
                  key: ValueKey('font-${preferences.fontFamily}'),
                  initialValue: preferences.fontFamily,
                  decoration: const InputDecoration(
                    labelText: 'Font style',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Default')),
                    DropdownMenuItem(value: 'serif', child: Text('Serif')),
                    DropdownMenuItem(
                      value: 'monospace',
                      child: Text('Monospace'),
                    ),
                  ],
                  onChanged: (fontFamily) {
                    if (fontFamily != null) {
                      _save(preferences.copyWith(fontFamily: fontFamily));
                    }
                  },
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
                subtitle: 'Choose a country for your profile.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      key: ValueKey('country-$_selectedCountry'),
                      initialValue: _selectedCountry,
                      decoration: const InputDecoration(
                        labelText: 'Country',
                        border: OutlineInputBorder(),
                      ),
                      items: _countries.map((country) {
                        return DropdownMenuItem(
                          value: country,
                          child: Text(country),
                        );
                      }).toList(),
                      onChanged: _savingLocation
                          ? null
                          : (country) => setState(() {
                              _selectedCountry = country;
                              _locationEdited = true;
                            }),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: _savingLocation || _selectedCountry == null
                            ? null
                            : () => _saveLocation(preferences),
                        child: _savingLocation
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Save'),
                      ),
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

class ColorWheelPicker extends StatelessWidget {
  const ColorWheelPicker({
    required this.color,
    required this.onChanged,
    this.size = 240,
    super.key,
  });

  final Color color;
  final ValueChanged<Color> onChanged;
  final double size;

  void _updateColor(Offset position, double size) {
    final center = Offset(size / 2, size / 2);
    final offset = position - center;
    final radius = size / 2;
    final distance = math.min(offset.distance, radius).toDouble();
    final hue = (math.atan2(offset.dy, offset.dx) * 180 / math.pi + 360) % 360;
    final saturation = distance / radius;
    onChanged(HSVColor.fromAHSV(1, hue, saturation, 1).toColor());
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _updateColor(details.localPosition, size),
            onPanDown: (details) => _updateColor(details.localPosition, size),
            onPanUpdate: (details) => _updateColor(details.localPosition, size),
            child: CustomPaint(
              painter: _ColorWheelPainter(color),
              size: Size.square(size),
            ),
          );
        },
      ),
    );
  }
}

class _ColorWheelPainter extends CustomPainter {
  const _ColorWheelPainter(this.selectedColor);

  final Color selectedColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final hueColors = List<Color>.generate(
      13,
      (index) =>
          HSVColor.fromAHSV(1, (index * 30 % 360).toDouble(), 1, 1).toColor(),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = SweepGradient(
          colors: hueColors,
          stops: List<double>.generate(13, (index) => index / 12),
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, Colors.white.withValues(alpha: 0)],
          stops: const [0, 1],
        ).createShader(bounds),
    );

    final selected = HSVColor.fromColor(selectedColor);
    final angle = selected.hue * math.pi / 180;
    final markerCenter =
        center +
        Offset(
          math.cos(angle) * selected.saturation * radius,
          math.sin(angle) * selected.saturation * radius,
        );
    canvas.drawCircle(markerCenter, 9, Paint()..color = Colors.white);
    canvas.drawCircle(
      markerCenter,
      7,
      Paint()
        ..color = selectedColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      markerCenter,
      9,
      Paint()
        ..color = Colors.black54
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ColorWheelPainter oldDelegate) =>
      oldDelegate.selectedColor != selectedColor;
}
