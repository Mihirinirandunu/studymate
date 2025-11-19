import 'package:flutter/material.dart';
import 'package:studyapp_frontend/services/api_service.dart';
import 'package:studyapp_frontend/services/storage_service.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Your exact logic and controllers from your sample code
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final result = await ApiService.registerUser(
        _nameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      if (!mounted) return;

      if (result['message'] == 'User registered successfully') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Registered successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _showBiometricDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${result['message'] ?? 'Registration failed'}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ An unexpected error occurred: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showBiometricDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Enable Biometric Login?"),
        content: const Text(
          "Would you like to use Face ID or Fingerprint for faster login?",
        ),
        actions: [
          TextButton(
            onPressed: () {
              StorageService.setBiometricEnabled(false);
              Navigator.pop(context); // 1. Close the dialog
              _goToLogin(); // 2. Navigate to login
            },
            child: const Text("No"),
          ),
          TextButton(
            onPressed: () {
              StorageService.setBiometricEnabled(true);
              Navigator.pop(context); // 1. Close the dialog
              _goToLogin(); // 2. Navigate to login
            },
            child: const Text("Yes"),
          ),
        ],
      ),
    );
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Using the same gradient as your WelcomeScreen
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF105123), Color(0xBF80f0ff)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent, // Make scaffold see-through
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Create Account",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Name Field
                    TextFormField(
                      controller: _nameController,
                      decoration: _buildInputDecoration(
                        "Full Name",
                        Icons.person_outline,
                      ),
                      validator: (v) =>
                          v!.isEmpty ? "Please enter your name" : null,
                      style: const TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 16),

                    // Email Field
                    TextFormField(
                      controller: _emailController,
                      decoration: _buildInputDecoration(
                        "Email",
                        Icons.mail_outline,
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => v!.isEmpty || !v.contains('@')
                          ? "Please enter a valid email"
                          : null,
                      style: const TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_isPasswordVisible,
                      decoration: _buildInputDecoration(
                        "Password",
                        Icons.lock_outline,
                        isPassword: true,
                      ),
                      validator: (v) => v!.length < 6
                          ? "Password must be at least 6 characters"
                          : null,
                      style: const TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 32),

                    // Register Button
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _register,
                              // Style copied from your WelcomeScreen
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xBF6B9274),
                                foregroundColor: const Color(0xFF052A0E),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              child: const Text(
                                "Register",
                                style: TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                    const SizedBox(height: 12),

                    // Login Text Button
                    TextButton(
                      onPressed: _goToLogin,
                      child: const Text(
                        "Already have an account? Log in",
                        // Style copied from your WelcomeScreen
                        style: TextStyle(color: Color(0xFF052A0E)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper method to build consistent InputDecorations
  InputDecoration _buildInputDecoration(
    String label,
    IconData prefixIcon, {
    bool isPassword = false,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF052A0E)),
      filled: true,
      fillColor: Colors.white.withOpacity(0.9),
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF052A0E)),
      suffixIcon: isPassword
          ? IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                color: const Color(0xFF052A0E),
              ),
              onPressed: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
            )
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: const BorderSide(color: Color(0xFF052A0E), width: 2),
      ),
    );
  }
}
