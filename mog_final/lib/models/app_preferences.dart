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
    this.themeSeedColor = const Color(0xFF246BFD),
    this.fontFamily = '',
    this.textSizePercent = 100,
    this.location = '',
    this.locationCountry = '',
    this.locationState = '',
  });

  static const defaults = AppPreferences();
  static const supportedTextSizes = [50, 60, 75, 90, 100];

  final ThemePreset themePreset;
  final Color themeSeedColor;
  final String fontFamily;
  final int textSizePercent;
  final String location;
  final String locationCountry;
  final String locationState;

  AppPreferences copyWith({
    ThemePreset? themePreset,
    Color? themeSeedColor,
    String? fontFamily,
    int? textSizePercent,
    String? location,
    String? locationCountry,
    String? locationState,
  }) {
    return AppPreferences(
      themePreset: themePreset ?? this.themePreset,
      themeSeedColor: themeSeedColor ?? this.themeSeedColor,
      fontFamily: fontFamily ?? this.fontFamily,
      textSizePercent: textSizePercent ?? this.textSizePercent,
      location: location ?? this.location,
      locationCountry: locationCountry ?? this.locationCountry,
      locationState: locationState ?? this.locationState,
    );
  }
}
