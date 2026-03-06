import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  String? _email;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (mounted) {
        setState(() {
          _email = user.email;
          _nameController.text = doc.data()?['name'] ?? '';
        });
      }
    }
  }

  Future<void> _updateName() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'name': _nameController.text.trim(),
        });
        _showSnackBar('✅ Profile name updated', isSuccess: true);
      }
    } catch (e) {
      _showSnackBar('❌ Update failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changePassword() async {
    if (_currentPasswordController.text.isEmpty || _newPasswordController.text.isEmpty) {
      _showSnackBar('Please fill in both password fields');
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    final cred = EmailAuthProvider.credential(
      email: _email!,
      password: _currentPasswordController.text,
    );

    try {
      await user!.reauthenticateWithCredential(cred);
      await user.updatePassword(_newPasswordController.text);
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _showSnackBar('🔐 Password changed successfully', isSuccess: true);
    } catch (e) {
      _showSnackBar('❌ Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String msg, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isSuccess ? const Color(0xFF00253A) : Colors.redAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF00253A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle("General Info"),
              const SizedBox(height: 15),
              _buildTextField(_nameController, "Full Name", Icons.person_outline_rounded),
              const SizedBox(height: 20),
              _isLoading 
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)))
                : _buildActionButton("Save Changes", _updateName),
              
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Divider(),
              ),
              
              _buildSectionTitle("Security"),
              const SizedBox(height: 15),
              _buildTextField(_currentPasswordController, "Current Password", Icons.lock_outline_rounded, isObscure: true),
              const SizedBox(height: 15),
              _buildTextField(_newPasswordController, "New Password", Icons.lock_reset_rounded, isObscure: true),
              const SizedBox(height: 20),
              _isLoading 
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)))
                : _buildActionButton("Update Password", _changePassword, color: Colors.blueAccent),
              
              const SizedBox(height: 40),
              Center(
                child: TextButton(
                  onPressed: () async {
                    if (_email != null) {
                      await FirebaseAuth.instance.sendPasswordResetEmail(email: _email!);
                      _showSnackBar('📩 Password reset email sent', isSuccess: true);
                    }
                  },
                  child: const Text(
                    "Forgot password? Reset via email",
                    style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF00253A)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isObscure = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isObscure,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF00253A)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
        validator: (value) => value == null || value.isEmpty ? 'Cannot be empty' : null,
      ),
    );
  }

  Widget _buildActionButton(String label, VoidCallback onTap, {Color color = const Color(0xFF00253A)}) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }
}
