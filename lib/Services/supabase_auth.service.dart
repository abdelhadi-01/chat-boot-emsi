
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthService {
  final _auth = Supabase.instance.client.auth;

  // Inscription
  Future<AuthResponse> register(
    String email,
    String password,
  ) async {
    return await _auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  // Connexion
  Future<AuthResponse> login(
    String email,
    String password,
  ) async {
    return await _auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Déconnexion
  Future<void> logout() async {
    await _auth.signOut();
  }

  User? get currentUser => _auth.currentUser;

  Session? get currentSession => _auth.currentSession;

  Stream<AuthState> get authStateChanges =>
      _auth.onAuthStateChange;
}
