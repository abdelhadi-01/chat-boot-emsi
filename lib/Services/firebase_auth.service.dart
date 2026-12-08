
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Inscription
  Future<UserCredential> register(
    String email,
    String password,
  ) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Connexion
  Future<UserCredential> login(
    String email,
    String password,
  ) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Déconnexion
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Utilisateur connecté
  User? get currentUser => _auth.currentUser;

  // Gestion de session
  Stream<User?> get authStateChanges =>
      _auth.authStateChanges();

  // Gestion des erreurs Firebase
  static String errorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';

      case 'email-already-in-use':
        return 'This email is already registered.';

      case 'weak-password':
        return 'The password is too weak.';

      case 'invalid-email':
        return 'Invalid email address.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'network-request-failed':
        return 'Check your internet connection.';

      case 'too-many-requests':
        return 'Too many attempts. Try again later.';

      case 'operation-not-allowed':
        return 'Email/password authentication is not enabled.';

      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
