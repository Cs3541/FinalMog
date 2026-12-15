import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_preferences.dart';

class AppPreferencesPresenter {
  AppPreferencesPresenter._();

  static final AppPreferencesPresenter instance = AppPreferencesPresenter._();

  final ValueNotifier<AppPreferences> preferences =
      ValueNotifier<AppPreferences>(AppPreferences.defaults);

  String? _loadedUserId;
  int _loadGeneration = 0;

  Future<void> loadForUser(String? userId) async {
    if (_loadedUserId == userId) return;
    _loadedUserId = userId;
    final generation = ++_loadGeneration;

    if (userId == null) {
      preferences.value = AppPreferences.defaults;
      return;
    }

    // Reset while a different account's settings are being loaded.
    preferences.value = AppPreferences.defaults;
    try {
      final storage = await SharedPreferences.getInstance();
      final savedThemePreset = ThemePreset.fromName(
        storage.getString(_key(userId, 'theme')),
      );
      final loaded = AppPreferences(
        themePreset: savedThemePreset,
        themeSeedColor: Color(
          storage.getInt(_key(userId, 'themeSeedColor')) ??
              savedThemePreset.seedColor.toARGB32(),
        ),
        fontFamily: storage.getString(_key(userId, 'fontFamily')) ?? '',
        textSizePercent: _readTextSize(
          storage.getInt(_key(userId, 'textSize')),
        ),
        location: storage.getString(_key(userId, 'location')) ?? '',
        locationCountry:
            storage.getString(_key(userId, 'locationCountry')) ?? '',
        locationState: storage.getString(_key(userId, 'locationState')) ?? '',
      );

      if (generation == _loadGeneration && _loadedUserId == userId) {
        preferences.value = loaded;
      }
    } catch (_) {
      if (generation == _loadGeneration && _loadedUserId == userId) {
        _loadedUserId = null;
        preferences.value = AppPreferences.defaults;
      }
    }
  }

  Future<String?> saveForUser(String userId, AppPreferences next) async {
    final previous = preferences.value;
    preferences.value = next;

    try {
      final storage = await SharedPreferences.getInstance();
      final themeSaved = await storage.setString(
        _key(userId, 'theme'),
        next.themePreset.name,
      );
      final textSizeSaved = await storage.setInt(
        _key(userId, 'textSize'),
        next.textSizePercent,
      );
      final themeSeedColorSaved = await storage.setInt(
        _key(userId, 'themeSeedColor'),
        next.themeSeedColor.toARGB32(),
      );
      final fontFamilySaved = await storage.setString(
        _key(userId, 'fontFamily'),
        next.fontFamily,
      );
      final locationSaved = await storage.setString(
        _key(userId, 'location'),
        next.location,
      );
      final locationCountrySaved = await storage.setString(
        _key(userId, 'locationCountry'),
        next.locationCountry,
      );
      final locationStateSaved = await storage.setString(
        _key(userId, 'locationState'),
        next.locationState,
      );
      if (!themeSaved ||
          !textSizeSaved ||
          !themeSeedColorSaved ||
          !fontFamilySaved ||
          !locationSaved ||
          !locationCountrySaved ||
          !locationStateSaved) {
        throw StateError('Local preferences could not be written.');
      }
      _loadedUserId = userId;
      return null;
    } catch (_) {
      preferences.value = previous;
      return 'Could not save your settings on this device.';
    }
  }

  String _key(String userId, String setting) => 'mog.settings.$userId.$setting';

  int _readTextSize(int? value) {
    return AppPreferences.supportedTextSizes.contains(value) ? value! : 100;
  }
}
