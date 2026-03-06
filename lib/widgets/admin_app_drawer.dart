import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:libraryqr/screens/admin_available_books_screen.dart';
import 'package:libraryqr/screens/admin_pending_requests.dart';
import 'package:libraryqr/screens/admin_processed_requests.dart';
import 'package:libraryqr/screens/admin_return_requests_screen.dart';
import 'package:libraryqr/screens/admin_users_list_screen.dart';
import 'package:libraryqr/screens/admin_penalty_screen.dart';
import 'package:libraryqr/screens/admin_manage_books.dart';

class AdminAppDrawer extends StatelessWidget {
  const AdminAppDrawer({super.key});

  void _navigateToScreen(BuildContext context, Widget screen) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? 'admin@genlib.com';

    return Drawer(
      backgroundColor: const Color(0xFFF3FAF8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topRight: Radius.circular(30), bottomRight: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
            decoration: const BoxDecoration(
              color: Color(0xFF00253A),
              borderRadius: BorderRadius.only(bottomRight: Radius.circular(30)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.admin_panel_settings_rounded, size: 30, color: Color(0xFF00253A)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Administrator',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      Text(
                        email,
                        style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7), fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildMenuItem(context, Icons.dashboard_rounded, 'Inventory', const AdminAvailableBooksScreen()),
                _buildMenuItem(context, Icons.pending_actions_rounded, 'Pending Requests', const AdminPendingRequests()),
                _buildMenuItem(context, Icons.task_alt_rounded, 'Processed Requests', const AdminProcessedRequests()),
                _buildMenuItem(context, Icons.keyboard_return_rounded, 'Return Requests', const AdminReturnRequestsScreen()),
                _buildMenuItem(context, Icons.people_alt_rounded, 'User Management', const AdminUsersListScreen()),
                _buildMenuItem(context, Icons.monetization_on_rounded, 'Penalty Tracker', const AdminPenaltyScreen()),
                _buildMenuItem(context, Icons.library_add_rounded, 'Manage Books', const AdminManageBooksScreen()),
              ],
            ),
          ),
          const Divider(indent: 24, endIndent: 24),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            child: ListTile(
              onTap: () => _showLogoutDialog(context),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.logout_rounded, color: Colors.redAccent),
              ),
              title: const Text('Admin Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(BuildContext context, IconData icon, String label, Widget screen) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => _navigateToScreen(context, screen),
        leading: Icon(icon, color: const Color(0xFF00253A), size: 24),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF00253A), fontSize: 15)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Admin Logout", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Exit the administration panel?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Log Out", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }
}
