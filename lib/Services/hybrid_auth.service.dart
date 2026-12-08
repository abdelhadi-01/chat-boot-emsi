
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'firebase_auth.service.dart';
import 'supabase_auth.service.dart';

class HybridAuthService {
  final FirebaseAuthService _firebase =
      FirebaseAuthService();

  final SupabaseAuthService _supabase =
      SupabaseAuthService();

  // Vérification des deux sessions
  bool get isAuthenticated {
    final firebaseUser = _firebase.currentUser;
    final supabaseSession = _supabase.currentSession;

    return firebaseUser != null &&
        supabaseSession != null &&
        !supabaseSession.isExpired &&
        firebaseUser.email != null &&
        firebaseUser.email!.trim().toLowerCase() ==
            supabaseSession.user.email?.trim().toLowerCase();
  }

  // Inscription Firebase + Supabase
  Future<void> register(
    String email,
    String password,
  ) async {
    User? createdFirebaseUser;

    try {
      final result = await _firebase.register(
        email,
        password,
      );

      createdFirebaseUser = result.user;

      final supabaseResult = await _supabase.register(
        email,
        password,
      );

      if (supabaseResult.session == null) {
        throw Exception(
          'Supabase session unavailable. Check email confirmation.',
        );
      }

      if (!isAuthenticated) {
        throw Exception('Sessions do not match.');
      }
    } catch (e) {
      // Annuler le nouveau compte Firebase
      // si la double inscription échoue.
      if (createdFirebaseUser != null) {
        try {
          await createdFirebaseUser.delete();
        } catch (_) {
          // Une vérification manuelle peut être nécessaire.
        }
      }

      await _clearSessions();

      rethrow;
    }
  }

  // Connexion Firebase + Supabase
  Future<void> login(
    String email,
    String password,
  ) async {
    try {
      await _firebase.login(email, password);

      await _supabase.login(email, password);

      if (!isAuthenticated) {
        throw Exception('Dual authentication failed.');
      }
    } catch (e) {
      await _clearSessions();
      rethrow;
    }
  }

  // Déconnexion des deux services
  Future<void> logout() async {
    await Future.wait<void>([
      _firebase.logout(),
      _supabase.logout(),
    ]);
  }

  // Nettoyage en cas d'échec partiel
  Future<void> _clearSessions() async {
    try {
      await _firebase.logout();
    } catch (_) {}

    try {
      await _supabase.logout();
    } catch (_) {}
  }

  String? get email => _firebase.currentUser?.email;

  // Gestion des erreurs
  static String errorMessage(Object e) {
    if (e is FirebaseAuthException) {
      return 'Firebase: ${FirebaseAuthService.errorMessage(e)}';
    }

    if (e is sb.AuthException) {
      return 'Supabase: ${e.message}';
    }

    return e.toString();
  }
}
