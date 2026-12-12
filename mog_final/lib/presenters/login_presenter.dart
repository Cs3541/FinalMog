import 'package:firebase_auth/firebase_auth.dart';
import '../models/auth_model.dart';

class LoginPresenter {
  User? user;
  String? error;

  Future<void> signInWithGoogle() async {
    error = null;
    try {
      user = await AuthModel.signInWithGoogle();
    } catch (e) {
      error = 'Google sign-in failed: $e';
    }
  }

  Future<void> signInAsGuest() async {
    error = null;
    try {
      user = await AuthModel.signInAsGuest();
    } catch (e) {
      error = 'Guest sign-in failed';
    }
  }
}