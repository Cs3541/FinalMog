import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'models/app_preferences.dart';
import 'presenters/app_preferences_presenter.dart';
import 'main_navigation.dart';
import 'views/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppPreferencesPresenter _preferences = AppPreferencesPresenter.instance;
  late final Stream<User?> _authChanges;
  late final StreamSubscription<User?> _authSubscription;

  @override
  void initState() {
    super.initState();
    _authChanges = FirebaseAuth.instance.authStateChanges();
    _authSubscription = _authChanges.listen((user) {
      unawaited(_preferences.loadForUser(user?.uid));
    });
  }

  @override
  void dispose() {
    unawaited(_authSubscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppPreferences>(
      valueListenable: _preferences.preferences,
      builder: (context, preferences, _) {
        return MaterialApp(
          title: 'MOG',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: preferences.themeSeedColor,
            ),
            fontFamily: preferences.fontFamily.isEmpty
                ? null
                : preferences.fontFamily,
            useMaterial3: true,
          ),
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(
                  preferences.textSizePercent / 100,
                ),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: StreamBuilder<User?>(
            stream: _authChanges,
            builder: (context, snapshot) {
              if (snapshot.data == null) return const LoginScreen();
              return const MainNavigation();
            },
          ),
        );
      },
    );
  }
}
