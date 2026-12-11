import 'package:firebase_auth/firebase_auth.dart';

class AuthModel {
  static Future<User?> signInWithGoogle() async {
    final result = await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider());
    return result.user;
  }

  static Future<User?> signInAsGuest() async {
    final result = await FirebaseAuth.instance.signInAnonymously();
    return result.user;
  }
}