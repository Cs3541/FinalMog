import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthModel {
  static bool _initialized = false;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> _init() async {
    if (_initialized) return;
    await _googleSignIn.initialize();
    _initialized = true;
  }

  Future<User?> signInWithGoogle() async {
    await _init();
    final account = await _googleSignIn.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    final result = await _auth.signInWithCredential(credential);
    return result.user;
  }

  Future<User?> signInAsGuest() async {
    final result = await _auth.signInAnonymously();
    return result.user;
  }

  bool get isGuest => _auth.currentUser?.isAnonymous ?? false;

  Future<void> signOut() async {
    if (!isGuest) {
      await _init();
      await _googleSignIn.signOut();
    }
    await _auth.signOut();
  }
}