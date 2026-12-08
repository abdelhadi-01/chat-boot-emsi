import 'package:flutter/material.dart';

import '../Services/hybrid_auth.service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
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

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final HybridAuthService _authService = HybridAuthService();

  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;
  bool _isLoading = false;

  // ==============================
  // VALIDATION
  // ==============================

  String? _emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }

    return null;
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }

    if (value.length < 6) {
      return 'Password must contain at least 6 characters';
    }

    return null;
  }

  String? _confirmPasswordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }

    return null;
  }

  // ==============================
  // FIREBASE + SUPABASE REGISTER
  // ==============================

  Future<void> _register() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      await _authService.register(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Account created in Firebase and Supabase!'),
          backgroundColor: accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(HybridAuthService.errorMessage(e)),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ==============================
  // INPUT DECORATION
  // ==============================

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textMuted, fontSize: 14),
      prefixIcon: Icon(icon, color: accent, size: 21),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: accent, width: 1.6),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: textDark,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    );
  }

  // ==============================
  // HEADER
  // ==============================

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [primary, accent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.15),
                blurRadius: 25,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.person_add_alt_1_outlined,
            color: Colors.white,
            size: 40,
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'OTT ASSISTANT',
          style: TextStyle(
            color: accent,
            fontSize: 12,
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 12),

        const Text(
          'Create your account',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: textDark,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          'Join your intelligent workspace.',
          textAlign: TextAlign.center,
          style: TextStyle(color: textMuted, fontSize: 14),
        ),
      ],
    );
  }

  // ==============================
  // REGISTER FORM
  // ==============================

  Widget _buildForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),

      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _label('Email address'),

              const SizedBox(height: 9),

              TextFormField(
                controller: _emailController,
                enabled: !_isLoading,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                cursorColor: accent,
                validator: _emailValidator,
                decoration: _inputDecoration(
                  hint: 'Enter your email',
                  icon: Icons.mail_outline,
                ),
              ),

              const SizedBox(height: 20),

              _label('Password'),

              const SizedBox(height: 9),

              TextFormField(
                controller: _passwordController,
                enabled: !_isLoading,
                obscureText: !_passwordVisible,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                cursorColor: accent,
                validator: _passwordValidator,
                decoration: _inputDecoration(
                  hint: 'Create a password',
                  icon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    tooltip: 'Show or hide password',
                    onPressed: _isLoading
                        ? null
                        : () {
                            setState(() {
                              _passwordVisible = !_passwordVisible;
                            });
                          },
                    icon: Icon(
                      _passwordVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: textMuted,
                      size: 20,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Minimum 6 characters. Use a strong, unique password.',
                style: TextStyle(color: textMuted, fontSize: 11, height: 1.5),
              ),

              const SizedBox(height: 20),

              _label('Confirm password'),

              const SizedBox(height: 9),

              TextFormField(
                controller: _confirmPasswordController,
                enabled: !_isLoading,
                obscureText: !_confirmPasswordVisible,
                cursorColor: accent,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _register(),
                validator: _confirmPasswordValidator,
                decoration: _inputDecoration(
                  hint: 'Confirm your password',
                  icon: Icons.verified_user_outlined,
                  suffixIcon: IconButton(
                    tooltip: 'Show or hide password',
                    onPressed: _isLoading
                        ? null
                        : () {
                            setState(() {
                              _confirmPasswordVisible =
                                  !_confirmPasswordVisible;
                            });
                          },
                    icon: Icon(
                      _confirmPasswordVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: textMuted,
                      size: 20,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Information authentification
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_outlined, color: accent, size: 23),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your account will be registered '
                        'in both Firebase and Supabase.',
                        style: TextStyle(
                          color: primary,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: _isLoading ? null : _register,
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: lightGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 23,
                          height: 23,
                          child: CircularProgressIndicator(
                            color: primary,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Create account',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 10),
                            Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 22),

              const Divider(color: borderColor),

              const SizedBox(height: 14),

              const Text(
                'Already have an account?',
                textAlign: TextAlign.center,
                style: TextStyle(color: textMuted, fontSize: 13),
              ),

              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/login',
                          (route) => false,
                        );
                      },
                child: const Text(
                  'Sign in',
                  style: TextStyle(color: accent, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================
  // FOOTER
  // ==============================

  Widget _buildFooter() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.local_fire_department, color: Colors.orange, size: 20),
        SizedBox(width: 5),
        Text(
          'Firebase',
          style: TextStyle(
            color: textDark,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        SizedBox(width: 20),
        Icon(Icons.bolt_rounded, color: accent, size: 20),
        SizedBox(width: 5),
        Text(
          'Supabase',
          style: TextStyle(
            color: textDark,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ==============================
  // MAIN INTERFACE
  // ==============================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: primary,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back to login',
          onPressed: _isLoading
              ? null
              : () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (route) => false,
                  );
                },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight > 24
                      ? constraints.maxHeight - 24
                      : 0,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildHeader(),

                        const SizedBox(height: 26),

                        _buildForm(),

                        const SizedBox(height: 24),

                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
