
import 'package:flutter/material.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import '../client.dart';

class SignInScreen extends StatefulWidget {
  final Widget child;

  const SignInScreen({
    super.key,
    required this.child,
  });

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool _isSignedIn = false;

  @override
  void initState() {
    super.initState();
    _isSignedIn = client.auth.isAuthenticated;
    client.auth.authInfoListenable.addListener(_updateSignedInState);
  }

  @override
  void dispose() {
    client.auth.authInfoListenable.removeListener(_updateSignedInState);
    super.dispose();
  }

  void _updateSignedInState() {
    if (!mounted) return;
    setState(() {
      _isSignedIn = client.auth.isAuthenticated;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isSignedIn) return widget.child;

    final authTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF087E72),
        brightness: Brightness.light,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: Colors.white,

      textTheme: Theme.of(context).textTheme.apply(
        bodyColor: const Color(0xFF172B2A),
        displayColor: const Color(0xFF172B2A),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF4F8F7),
        hintStyle: const TextStyle(
          color: Color(0xFF80918E),
        ),
        labelStyle: const TextStyle(
          color: Color(0xFF172B2A),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFD5E2DF),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF087E72),
            width: 2,
          ),
        ),
      ),

      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xFF087E72),
        selectionColor: Color(0xFFB2DFDB),
        selectionHandleColor: Color(0xFF087E72),
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F6),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.07),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Theme(
                  data: authTheme,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: Icon(
                          Icons.shield_rounded,
                          size: 54,
                          color: Color(0xFF087E72),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Center(
                        child: Text(
                          'PhishGuard',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF087E72),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Stay alert. Stay protected.',
                          style: TextStyle(
                            color: Color(0xFF607572),
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'Welcome!',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF172B2A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Sign in or create an account using your email.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF607572),
                        ),
                      ),
                      const SizedBox(height: 24),
                      EmailOtpSignInWidget(
                        client: client,
                        allowPasswordSignIn: true,
                        otpVerificationCodeConfig:
                            VerificationCodeConfig(
                          length: 6,
                          keyboardType: TextInputType.number,
                          allowedCharactersPattern: RegExp(r'[0-9]'),
                          resendCountdownDuration:
                              const Duration(seconds: 45),
                        ),
                        onAuthenticated: _updateSignedInState,
                        onError: (error) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Authentication error: $error'),
                              backgroundColor: Colors.red.shade700,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      const Center(
                        child: Text(
                          'Your safety starts with PhishGuard.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF80918E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

