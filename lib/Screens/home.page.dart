import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../Services/hybrid_auth.service.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  // ==============================
  // THEME
  // ==============================

  static const Color primary = Color(0xFF103D32);
  static const Color accent = Color(0xFF16805D);
  static const Color background = Color(0xFFF5F7F6);
  static const Color textDark = Color(0xFF172B24);
  static const Color textMuted = Color(0xFF75837D);
  static const Color borderColor = Color(0xFFE1E8E4);
  static const Color lightGreen = Color(0xFFE5F1EB);

  // ==============================
  // DOUBLE DECONNEXION
  // ==============================

  Future<void> _logout(BuildContext context) async {
    try {
      await HybridAuthService().logout();
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==============================
  // NAVIGATION CHATBOT
  // ==============================

  void _openChat(BuildContext context) {
    Navigator.pushNamed(context, '/ai-chat');
  }

  // ==============================
  // DRAWER ITEM
  // ==============================

  Widget _drawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool selected = false,
    bool danger = false,
  }) {
    final color = danger ? Colors.red : primary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: selected ? lightGreen : Colors.transparent,
        leading: Icon(icon, color: color),
        title: Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  // ==============================
  // PROFILE
  // ==============================

  void _showProfile(BuildContext context, String username, String email) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Your profile',
            style: TextStyle(color: primary, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 35,
                backgroundColor: lightGreen,
                child: Icon(Icons.person_outline, color: primary, size: 35),
              ),
              const SizedBox(height: 16),
              Text(
                username,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(email, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              const Text(
                'Firebase & Supabase',
                style: TextStyle(color: accent),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Close', style: TextStyle(color: primary)),
            ),
          ],
        );
      },
    );
  }

  // ==============================
  // DRAWER
  // ==============================

  Widget _buildDrawer(BuildContext context, String username, String email) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [primary, accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person_outline, color: primary, size: 32),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFA7DCC3),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'WORKSPACE',
                  style: TextStyle(
                    color: textMuted,
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _drawerItem(
                    icon: Icons.dashboard_outlined,
                    title: 'Dashboard',
                    selected: true,
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),

                  _drawerItem(
                    icon: Icons.smart_toy_outlined,
                    title: 'AI Assistant',
                    onTap: () {
                      Navigator.pop(context);
                      _openChat(context);
                    },
                  ),

                  _drawerItem(
                    icon: Icons.person_outline,
                    title: 'Profile',
                    onTap: () {
                      Navigator.pop(context);

                      _showProfile(context, username, email);
                    },
                  ),

                  _drawerItem(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    onTap: () {
                      Navigator.pop(context);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No additional settings available.'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const Divider(color: borderColor),

            _drawerItem(
              icon: Icons.logout_rounded,
              title: 'Logout',
              danger: true,
              onTap: () {
                Navigator.pop(context);
                _logout(context);
              },
            ),

            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'OTT Assistant · Version 1.0',
                style: TextStyle(color: textMuted, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================
  // WELCOME CARD
  // ==============================

  Widget _welcomeCard(String username) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primary, accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.15),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR INTELLIGENT WORKSPACE',
            style: TextStyle(
              color: Color(0xFFA7DCC3),
              fontSize: 11,
              letterSpacing: 1.8,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Welcome, $username!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Explore your documents, ask questions '
            'and discover intelligent answers.',
            style: TextStyle(
              color: Color(0xFFD5E8DF),
              fontSize: 15,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // AI ASSISTANT CARD
  // ==============================

  Widget _assistantCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.smart_toy_outlined,
              size: 34,
              color: accent,
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'AI Assistant',
            style: TextStyle(
              color: textDark,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Your intelligent assistant powered by '
            'FastAPI, Ollama and document retrieval.',
            style: TextStyle(color: textMuted, fontSize: 14, height: 1.6),
          ),

          const SizedBox(height: 22),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _technologyChip('FastAPI'),
              _technologyChip('Ollama'),
              _technologyChip('RAG'),
            ],
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _openChat(context),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text(
                'Start a conversation',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _technologyChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: lightGreen,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: accent,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ==============================
  // AUTHENTICATION STATUS
  // ==============================

  Widget _statusCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required bool connected,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),

          const SizedBox(height: 12),

          Text(
            title,
            style: const TextStyle(
              color: textDark,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Icon(
                connected ? Icons.check_circle : Icons.error_outline,
                color: connected ? accent : Colors.red,
                size: 16,
              ),

              const SizedBox(width: 6),

              Expanded(
                child: Text(
                  connected ? 'Connected' : 'Disconnected',
                  style: TextStyle(
                    color: connected ? accent : Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==============================
  // MAIN INTERFACE
  // ==============================

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final supabaseSession = sb.Supabase.instance.client.auth.currentSession;

    final email = user?.email ?? 'No email';

    final username = user?.displayName ?? email.split('@').first;

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 76,
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.white, size: 25),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'OTT Assistant',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () {
              _showProfile(context, username, email);
            },
            icon: const Icon(Icons.account_circle_outlined, size: 28),
          ),
          const SizedBox(width: 12),
        ],
      ),

      drawer: _buildDrawer(context, username, email),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 950),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _welcomeCard(username),

                const SizedBox(height: 28),

                const Text(
                  'Your workspace',
                  style: TextStyle(
                    color: textDark,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 14),

                _assistantCard(context),

                const SizedBox(height: 28),

                const Text(
                  'Authentication status',
                  style: TextStyle(
                    color: textDark,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _statusCard(
                        title: 'Firebase',
                        icon: Icons.local_fire_department,
                        iconColor: Colors.orange,
                        connected: user != null,
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: _statusCard(
                        title: 'Supabase',
                        icon: Icons.bolt_rounded,
                        iconColor: accent,
                        connected:
                            supabaseSession != null &&
                            !supabaseSession.isExpired,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                const Center(
                  child: Text(
                    'OTT Assistant · Firebase · Supabase',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: textMuted, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
