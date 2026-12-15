import 'package:flutter/material.dart';

enum ThemePreset {
  blue('Blue', Color(0xFF246BFD)),
  green('Green', Color(0xFF25855A)),
  purple('Purple', Color(0xFF7654B8));

  const ThemePreset(this.label, this.seedColor);

  final String label;
  final Color seedColor;

  static ThemePreset fromName(String? name) {
    return ThemePreset.values.firstWhere(
      (preset) => preset.name == name,
      orElse: () => ThemePreset.blue,
    );
  }
}

class AppPreferences {
  const AppPreferences({
    this.themePreset = ThemePreset.blue,
    this.textSizePercent = 100,
    this.location = '',
  });

  static const defaults = AppPreferences();
  static const supportedTextSizes = [50, 60, 75, 90, 100];

  final ThemePreset themePreset;
  final int textSizePercent;
  final String location;

  AppPreferences copyWith({
    ThemePreset? themePreset,
    int? textSizePercent,
    String? location,
  }) {
    return AppPreferences(
      themePreset: themePreset ?? this.themePreset,
      textSizePercent: textSizePercent ?? this.textSizePercent,
      location: location ?? this.location,
    );
  }
}
