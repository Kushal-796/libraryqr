import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:libraryqr/screens/user_explore_screen.dart';

import '../screens/book_list_screen.dart';
import '../screens/borrowed_books_screen.dart';
import '../screens/history_screen.dart';
import '../screens/qr_scanner_screen.dart';
import '../screens/penalty_screen.dart';
import '../screens/user_home_screen.dart';
import '../screens/user_profile.dart';
import '../screens/user_wishlist_screen.dart';

class AppDrawer extends StatelessWidget {
  final VoidCallback onToggleTheme;
  const AppDrawer({super.key, required this.onToggleTheme});

  Future<Map<String, dynamic>> getUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return {'name': 'User', 'email': ''};
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    return {
      'name': doc.data()?['name'] ?? 'Reader',
      'email': user.email ?? '',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFF3FAF8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topRight: Radius.circular(30), bottomRight: Radius.circular(30)),
      ),
      child: Column(
        children: [
          // Elegant Drawer Header
          FutureBuilder<Map<String, dynamic>>(
            future: getUserData(),
            builder: (context, snapshot) {
              final data = snapshot.data ?? {'name': 'Reader', 'email': ''};
              return Container(
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
                decoration: const BoxDecoration(
                  color: Color(0xFF00253A),
                  borderRadius: BorderRadius.only(bottomRight: Radius.circular(30)),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserProfileScreen())),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const CircleAvatar(
                          radius: 30,
                          backgroundColor: Color(0xFFF3FAF8),
                          child: Icon(Icons.person_rounded, size: 35, color: Color(0xFF00253A)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['name'],
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            data['email'],
                            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7), fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          
          const SizedBox(height: 20),
          
          // Menu Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildMenuItem(context, Icons.home_rounded, 'Home', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const UserHomeScreen()))),
                _buildMenuItem(context, Icons.explore_rounded, 'Explore', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const UserExploreScreen()))),
                _buildMenuItem(context, Icons.book_rounded, 'All Books', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BookListScreen()))),
                _buildMenuItem(context, Icons.qr_code_scanner_rounded, 'Scan QR', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const QRScannerScreen()))),
                _buildMenuItem(context, Icons.bookmark_rounded, 'My Borrowings', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BorrowedBooksScreen()))),
                _buildMenuItem(context, Icons.favorite_rounded, 'Wishlist', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const UserWishlistScreen()))),
                _buildMenuItem(context, Icons.history_rounded, 'History', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HistoryScreen(onToggleTheme: onToggleTheme)))),
                _buildMenuItem(context, Icons.payments_rounded, 'Penalties', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PenaltyScreen()))),
              ],
            ),
          ),

          const Divider(indent: 24, endIndent: 24),
          
          // Logout
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            child: ListTile(
              onTap: () => _showLogoutDialog(context),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.logout_rounded, color: Colors.redAccent),
              ),
              title: const Text('Sign Out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: const Color(0xFF00253A), size: 24),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF00253A), fontSize: 15)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        hoverColor: const Color(0xFF00253A).withOpacity(0.05),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Sign Out", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Ready to leave Gen-Lib?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Not yet", style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Yes, Log Out", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    }
  }
}
