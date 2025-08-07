// lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/screens/dashboard_screen.dart';

// Enum to manage the current state of the login screen
enum LoginState { idle, loading, success, failure }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firestoreService = FirestoreService();

  LoginState _currentState = LoginState.idle;
  String _gifPath = 'assets/gif/sniff.gif';
  String _captionText = '';

  void _login() async {
    // Hide keyboard
    FocusScope.of(context).unfocus();
    setState(() {
      _currentState = LoginState.loading;
      _gifPath = 'assets/gif/sniff.gif';
      _captionText = 'checking for a bitch...';
    });

    // Simulate checking credentials
    await Future.delayed(const Duration(milliseconds: 1500));

    final success = await _firestoreService.loginAdmin(
      _emailController.text.trim(),
      _passwordController.text.trim(),
    );

    if (mounted) {
      if (success) {
        // --- SUCCESS PATH ---
        setState(() {
          _currentState = LoginState.success;
          _gifPath = 'assets/gif/yes.gif';
          _captionText = 'welcome biradhar';
        });
        // Wait for GIF to play, then navigate
        await Future.delayed(const Duration(seconds: 3));
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const DashboardScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      } else {
        // --- FAILURE PATH ---
        setState(() {
          _currentState = LoginState.failure;
          _gifPath = 'assets/gif/nono.gif';
          _captionText = 'naaa ladle';
        });
        // Wait for GIF to play
        await Future.delayed(const Duration(seconds: 3));
        // Show error message and reset to idle state
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('na ladle aise na hota login'),
              backgroundColor: Colors.redAccent,
            ),
          );
          setState(() {
            _currentState = LoginState.idle;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // --- The Login Form (Bottom Layer) ---
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bloodtype, size: 80, color: Theme.of(context).primaryColor),
                  const SizedBox(height: 20),
                  Text(
                    'Admin Portal',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 40),
                  _buildTextField(
                    controller: _emailController,
                    label: 'Email',
                    icon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _passwordController,
                    label: 'Password',
                    icon: Icons.lock_outline,
                    isPassword: true,
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _currentState == LoginState.idle ? _login : null,
                      child: const Text('Login'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // --- The GIF Overlay (Top Layer) ---
          if (_currentState != LoginState.idle)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.6),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          spreadRadius: 5,
                          blurRadius: 15,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          _gifPath,
                          key: ValueKey<String>(_gifPath), // Ensures GIF restarts on change
                          width: 250, // Increased size
                          height: 250, // Increased size
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _captionText,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ).animate().fade(duration: 300.ms),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Theme.of(context).primaryColor.withOpacity(0.6)),
        labelStyle: TextStyle(color: Colors.grey.shade600),
      ),
    );
  }
}
