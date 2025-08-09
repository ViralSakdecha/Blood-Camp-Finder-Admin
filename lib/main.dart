// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:blood_bank_admin/firebase_options.dart';
import 'package:blood_bank_admin/screens/dashboard_screen.dart';
import 'package:blood_bank_admin/screens/login_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- Color Palette ---
const Color pPrimaryColor = Color(0xFF4A90E2);
const Color pSecondaryColor = Color(0xFF50E3C2);
const Color pBackgroundColor = Color(0xFFF4F6F8);
const Color pCardColor = Color(0xFFFFFFFF);
const Color pTextColor = Color(0xFF4A4A4A);
const Color pErrorColor = Color(0xFFD0021B);

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Check login status
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blood Bank Admin',
      theme: _buildTheme(context),
      // If logged in, go to Dashboard, otherwise go to Login
      home: isLoggedIn ? const DashboardScreen() : const LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }

  ThemeData _buildTheme(BuildContext context) {
    // ... (Your theme code remains the same)
    final baseTheme = ThemeData.light();
    return baseTheme.copyWith(
      primaryColor: pPrimaryColor,
      scaffoldBackgroundColor: pBackgroundColor,
      cardColor: pCardColor,
      textTheme: GoogleFonts.interTextTheme(baseTheme.textTheme).apply(
        bodyColor: pTextColor,
        displayColor: pTextColor,
      ),
      colorScheme: const ColorScheme.light(
        primary: pPrimaryColor,
        secondary: pSecondaryColor,
        error: pErrorColor,
        background: pBackgroundColor,
        onPrimary: Colors.white,
        onSecondary: pTextColor,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: pBackgroundColor,
        foregroundColor: pTextColor,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w600, color: pTextColor),
      ),
      cardTheme: CardThemeData(
        elevation: 0.5,
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: pPrimaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
          elevation: 2,
          shadowColor: pPrimaryColor.withOpacity(0.4),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: pPrimaryColor, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}
