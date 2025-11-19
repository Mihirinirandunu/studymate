import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lottie/lottie.dart';
import 'package:studyapp_frontend/screens/subject_screen.dart';
import 'package:studyapp_frontend/services/api_service.dart';
import 'package:studyapp_frontend/services/storage_service.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    print('🔴 DEBUG: LoginScreen initialized');
    ApiService.testConnection(); // Test connection on start
    _tryBiometricLogin();
  }

  Future<void> _tryBiometricLogin() async {
    // Check if user even enabled biometrics
    if (StorageService.isBiometricEnabled()) {
      bool canCheckBiometrics = await _localAuth.canCheckBiometrics;
      if (canCheckBiometrics) {
        try {
          bool didAuthenticate = await _localAuth.authenticate(
            localizedReason: 'Please authenticate to log in',
            options: const AuthenticationOptions(
              biometricOnly: true, // Use Face ID/Fingerprint
            ),
          );
          if (didAuthenticate && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Biometric auth not fully linked in demo'),
              ),
            );
            // In a real app, you'd call _login() here with saved credentials.
          }
        } catch (e) {
          print('🔴 DEBUG: Biometric error: $e');
        }
      }
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      print('🔴 DEBUG: Starting login for: ${_emailController.text}');

      final result = await ApiService.loginUser(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
      print('🔴 DEBUG: Login API response: $result');

      if (!mounted) return;

      if (result['token'] != null) {
        // Save the token
        await StorageService.saveToken(result['token']);
        print('🔴 DEBUG: Token saved successfully');

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Login successful'),
            backgroundColor: Colors.green,
          ),
        );
        _goToHomeScreen();
      } else {
        print('🔴 DEBUG: No token in response');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${result['message'] ?? 'Login failed'}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('🔴 DEBUG: Login error: $e');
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

  void _goToHomeScreen() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const SubjectsScreen()),
      (route) => false,
    );
  }

  void _goToRegister() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Using the same gradient
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xBF33A6AA), Color(0xBF80F0FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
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
                      "Welcome Back",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 32),

                    Lottie.asset(
                      'assets/animations/Thumbsup .json',
                      height: 250,
                      repeat: true,
                      animate: true,
                    ),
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
                      validator: (v) =>
                          v!.isEmpty ? "Please enter your password" : null,
                      style: const TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 32),

                    // Login Button
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _login,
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
                                "Log In",
                                style: TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                    const SizedBox(height: 12),

                    // Register Text Button
                    TextButton(
                      onPressed: _goToRegister,
                      child: const Text(
                        "Don't have an account? Register",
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

  // (Helper method from Register Screen)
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
