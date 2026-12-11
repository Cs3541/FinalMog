import 'package:google_sign_in/google_sign_in.dart';

import '../models/auth_model.dart';

class LoginPresenter {
  final AuthModel _authModel;
  bool isLoading = false;
  String? errorMessage;

  LoginPresenter(this._authModel);

  Future<void> signInWithGoogle() async {
    isLoading = true;
    errorMessage = null;
    try {
      await _authModel.signInWithGoogle();
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        errorMessage = 'Google sign-in failed: ${e.description ?? e.code.name}';
      }
    } catch (e) {
      errorMessage = 'Sign-in failed: $e';
    }
    isLoading = false;
  }

  Future<void> signInAsGuest() async {
    isLoading = true;
    errorMessage = null;
    try {
      await _authModel.signInAsGuest();
    } catch (e) {
      errorMessage = 'Guest sign-in failed: $e';
    }
    isLoading = false;
  }

  Future<void> signOut() async {
    await _authModel.signOut();
  }
}