import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _goToRegister(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenWelcome', true); // mark as visited
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
      (route) => false, // Remove all previous routes
    );
  }

  Future<void> _goToLogin(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenWelcome', true);
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false, // Remove all previous routes
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF105123), Color(0xBF80f0ff)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                const Spacer(),
                const Text(
                  "Welcome to Study Mate",
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),

                // ✅ Lottie Animation
                Lottie.asset('assets/animations/Welcome.json', height: 400),

                const Spacer(),

                // ✅ Get Started button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _goToRegister(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xBF6B9274),
                      foregroundColor: const Color(0xFF052A0E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      "Get Started",
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ✅ Login text button
                TextButton(
                  onPressed: () => _goToLogin(context),
                  child: const Text(
                    "Already have an account? Log in",
                    style: TextStyle(color: Color(0xFF052A0E)),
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
