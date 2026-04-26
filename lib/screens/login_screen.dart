import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController    = TextEditingController();
  final passwordController = TextEditingController();
  bool _showPassword       = false;

  Future<void> _login() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      _snack('Please fill all fields');
      return;
    }

    final auth  = context.read<AuthProvider>();
    final error = await auth.signIn(
      emailController.text.trim(),
      passwordController.text.trim(),
    );

    if (!mounted) return;

    if (error != null) {
      _snack(error);
      return;
    }

    // Read role directly from Firestore to avoid timing issues
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) { _snack('Login failed'); return; }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    final role  = doc.data()?['role'] as String? ?? 'buyer';
    final route = role == 'farmer' ? '/farmer-dash' : '/buyer-dash';
    Navigator.pushReplacementNamed(context, route);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF2E7D32),
      body: Column(
        children: [
          // ── Green header ─────────────────────────────────────────
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 32, 0, 28),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.energy_savings_leaf_rounded,
                          color: Colors.white, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'MarketMate',
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your local farmers marketplace',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

          // ── White card ───────────────────────────────────────────
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color:        Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Welcome Back',
                      style: TextStyle(
                          fontSize:   24,
                          fontWeight: FontWeight.bold,
                          color:      Color(0xFF1B1B1B)),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Sign in to continue to MarketMate',
                      style: TextStyle(fontSize: 13, color: Color(0xFF757575)),
                    ),
                    const SizedBox(height: 28),

                    // Email
                    const Text('Email Address',
                        style: TextStyle(
                            fontSize:   13,
                            fontWeight: FontWeight.w500,
                            color:      Color(0xFF1B1B1B))),
                    const SizedBox(height: 8),
                    _InputField(
                      controller:   emailController,
                      hint:         'your@email.com',
                      icon:         Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),

                    // Password
                    const Text('Password',
                        style: TextStyle(
                            fontSize:   13,
                            fontWeight: FontWeight.w500,
                            color:      Color(0xFF1B1B1B))),
                    const SizedBox(height: 8),
                    _InputField(
                      controller: passwordController,
                      hint:       'Enter your password',
                      icon:       Icons.lock_outline_rounded,
                      obscure:    !_showPassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size:  18,
                          color: Colors.grey,
                        ),
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                      ),
                    ),

                    // Forgot password
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {},
                        style: TextButton.styleFrom(
                          padding:         EdgeInsets.zero,
                          minimumSize:     Size.zero,
                          tapTargetSize:   MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                              fontSize:   13,
                              color:      Color(0xFF2E7D32),
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Sign In button
                    SizedBox(
                      width:  double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: auth.isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          elevation:       0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: auth.isLoading
                            ? const SizedBox(
                                width:  20,
                                height: 20,
                                child:  CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Text('Sign In',
                                style: TextStyle(
                                    fontSize:   15,
                                    fontWeight: FontWeight.w600)),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Sign up link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Don't have an account? ",
                            style: TextStyle(
                                fontSize: 13, color: Color(0xFF757575))),
                        GestureDetector(
                          onTap: () =>
                              Navigator.pushNamed(context, '/role'),
                          child: const Text(
                            'Sign Up',
                            style: TextStyle(
                                fontSize:   13,
                                fontWeight: FontWeight.bold,
                                color:      Color(0xFF2E7D32)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Reusable input field ──────────────────────────────────────────────────────

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String        hint;
  final IconData      icon;
  final bool          obscure;
  final TextInputType keyboardType;
  final Widget?       suffixIcon;

  const _InputField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure      = false,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller:   controller,
      obscureText:  obscure,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1B1B1B)),
      decoration: InputDecoration(
        hintText:   hint,
        hintStyle:  const TextStyle(fontSize: 14, color: Color(0xFFAAAAAA)),
        prefixIcon: Icon(icon, size: 18, color: Colors.grey),
        suffixIcon: suffixIcon,
        filled:     true,
        fillColor:  Colors.white,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: Color(0xFFDDDDDD))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: Color(0xFFDDDDDD))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(
                color: Color(0xFF2E7D32), width: 1.5)),
      ),
    );
  }
}