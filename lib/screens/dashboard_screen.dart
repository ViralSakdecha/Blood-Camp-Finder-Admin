// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/screens/users_screen.dart';
import 'package:blood_bank_admin/screens/bloodbanks_screen.dart';
import 'package:blood_bank_admin/screens/feedbacks_screen.dart';
import 'package:blood_bank_admin/screens/analytics_screen.dart';
import 'package:blood_bank_admin/screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  void _logout() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false); // Clear the login flag

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
            (Route<dynamic> route) => false,
      );
    }
  }

  // --- NEW: FUNCTION TO HANDLE BACK PRESS AND SHOW DIALOG ---
  Future<bool> _onWillPop() async {
    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit App?'),
        content: const Text('Are you sure you want to exit?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false), // Stay in app
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true), // Exit app
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    // If the dialog is dismissed by tapping outside, `shouldPop` will be null.
    // `?? false` ensures we default to not exiting the app.
    return shouldPop ?? false;
  }


  @override
  Widget build(BuildContext context) {
    // --- NEW: WRAP SCAFFOLD WITH WILLPOPSCOPE ---
    // This widget intercepts the back button press.
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildQuickStats(),
              const SizedBox(height: 24),
              _buildActionGrid(context),
            ].animate(interval: 100.ms).fade(duration: 400.ms).slideY(begin: 0.3, curve: Curves.easeOut),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'WELCOME BACK,',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey.shade500),
            ),
            Text(
              'Admin',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.red),
          onPressed: _logout,
          tooltip: 'Logout',
        ),
      ],
    );
  }

  Widget _buildQuickStats() {
    return FutureBuilder<Map<String, int>>(
      future: _getStats(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: LinearProgressIndicator());
        }
        final stats = snapshot.data!;
        return GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.6,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _statCard('Total Users', stats['users'].toString(), const Color(0xFFE3F2FD), const Color(0xFF1E88E5)),
            _statCard('Total Banks', stats['banks'].toString(), const Color(0xFFE8F5E9), const Color(0xFF43A047)),
            _statCard('Feedbacks', stats['feedbacks'].toString(), const Color(0xFFFFF3E0), const Color(0xFFFB8C00)),
            _statCard('Needs', 'O+', const Color(0xFFFCE4EC), const Color(0xFFE53935)), // Example
          ],
        );
      },
    );
  }

  Widget _buildActionGrid(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'QUICK ACTIONS',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey.shade500),
        ),
        const SizedBox(height: 16),
        _buildDashboardItem(context, icon: Icons.people_outline, label: 'Manage Users', onTap: () => _navigateTo(context, const UsersScreen())),
        _buildDashboardItem(context, icon: Icons.local_hospital_outlined, label: 'Manage Blood Banks', onTap: () => _navigateTo(context, const BloodBanksScreen())),
        _buildDashboardItem(context, icon: Icons.feedback_outlined, label: 'View Feedbacks', onTap: () => _navigateTo(context, const FeedbacksScreen())),
        _buildDashboardItem(context, icon: Icons.analytics_outlined, label: 'View Analytics', onTap: () => _navigateTo(context, const AnalyticsScreen())),
      ],
    );
  }

  Future<Map<String, int>> _getStats() async {
    final users = await _firestoreService.getUsers().first;
    final banks = await _firestoreService.getBloodBanks().first;
    final feedbacks = await _firestoreService.getFeedbacks().first;
    return {'users': users.length, 'banks': banks.length, 'feedbacks': feedbacks.length};
  }

  Widget _statCard(String title, String value, Color backgroundColor, Color textColor) {
    return Card(
      color: backgroundColor,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: TextStyle(fontSize: 15, color: textColor.withOpacity(0.8)),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardItem(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap}) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: Theme.of(context).primaryColor),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}