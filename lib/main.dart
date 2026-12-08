
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'firebase_options.dart';

import 'Screens/login.page.dart';
import 'Screens/register.page.dart';
import 'Screens/home.page.dart';
import 'Screens/ai_chat.page.dart';

import 'Services/hybrid_auth.service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialisation Supabase
  await sb.Supabase.initialize(
    url: 'https://qsxoxttrvzcoxkexnylv.supabase.co',
    publishableKey: 'sb_publishable_4CBV_Y2gYlsVnqQnXTHuSQ_0rEpjUOB',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'OTT - AI Chat',

      home: const AuthGate(),

      routes: {
        '/login': (context) => const AuthGate(),
        '/register': (context) => const RegisterPage(),
        '/home': (context) => const AuthGate(),
        '/ai-chat': (context) => const AuthGate(
          authenticatedPage: AIChatPage(),
        ),
      },
    );
  }
}

class AuthGate extends StatefulWidget {
  final Widget authenticatedPage;

  const AuthGate({
    super.key,
    this.authenticatedPage = const HomePage(),
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final HybridAuthService _auth = HybridAuthService();

  StreamSubscription<User?>? _firebaseSubscription;

  StreamSubscription<sb.AuthState>?
      _supabaseSubscription;

  bool _firebaseReady = false;
  bool _sessionError = false;

  @override
  void initState() {
    super.initState();

    _firebaseSubscription =
        FirebaseAuth.instance.authStateChanges().listen(
      (user) {
        if (mounted) {
          setState(() {
            _firebaseReady = true;
          });
        }
      },
      onError: (Object error) {
        if (mounted) {
          setState(() {
            _sessionError = true;
          });
        }
      },
    );

    _supabaseSubscription =
        sb.Supabase.instance.client.auth
            .onAuthStateChange.listen(
      (event) {
        if (mounted) {
          setState(() {
            _sessionError = false;
          });
        }
      },
      onError: (Object error) {
        if (mounted) {
          setState(() {
            _sessionError = true;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _firebaseSubscription?.cancel();
    _supabaseSubscription?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_firebaseReady && !_sessionError) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Colors.purple,
          ),
        ),
      );
    }

    if (!_sessionError && _auth.isAuthenticated) {
      return widget.authenticatedPage;
    }

    return const LoginPage();
  }
}
