import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../widgets/admin_app_drawer.dart';
import 'package:libraryqr/screens/admin_available_books_screen.dart';

class AdminManageBooksScreen extends StatefulWidget {
  const AdminManageBooksScreen({super.key});

  @override
  State<AdminManageBooksScreen> createState() => _AdminManageBooksScreenState();
}

class _AdminManageBooksScreenState extends State<AdminManageBooksScreen> {
  final List<String> genres = const [
    'Technology', 'Story Books', 'Comics', 'Fiction', 'Sci-Fi',
    'Science', 'Mathematics', 'Literature', 'Spiritual',
    'General Knowledge', 'Biography'
  ];

  Future<String> _fetchBookDescription(String title, String author) async {
    final url = Uri.parse(
        'https://www.googleapis.com/books/v1/volumes?q=intitle:"$title"+inauthor:"$author"&maxResults=1');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['totalItems'] > 0 && data['items'][0]['volumeInfo'] != null) {
          return data['items'][0]['volumeInfo']['description'] ?? 'No description available.';
        }
      }
      return 'No description found.';
    } catch (e) {
      return 'Error fetching description: $e';
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF00253A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _addBookDialog(BuildContext context) async {
    final bookIdController = TextEditingController();
    final titleController = TextEditingController();
    final authorController = TextEditingController();
    final countController = TextEditingController();
    final descriptionController = TextEditingController();
    String? selectedGenre;
    XFile? pickedImage;
    bool isFetching = false;
    bool isUploading = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          title: const Text("New Catalog Entry", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00253A))),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDialogField(bookIdController, "Unique Book ID", Icons.qr_code_rounded),
                  _buildDialogField(titleController, "Book Title", Icons.title_rounded),
                  _buildDialogField(authorController, "Author Name", Icons.person_outline_rounded),
                  _buildDialogField(countController, "Initial Stock Count", Icons.inventory_2_outlined, isNumber: true),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: "Select Genre",
                      prefixIcon: const Icon(Icons.category_outlined, color: Color(0xFF00253A)),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                    value: selectedGenre,
                    onChanged: (value) => setState(() => selectedGenre = value),
                    items: genres.map((genre) => DropdownMenuItem(value: genre, child: Text(genre))).toList(),
                  ),
                  const SizedBox(height: 12),
                  _buildDialogField(descriptionController, "Book Description", Icons.description_outlined, maxLines: 5),
                  const SizedBox(height: 12),
                  
                  if (isFetching)
                    const LinearProgressIndicator(color: Color(0xFF00253A))
                  else
                    TextButton.icon(
                      onPressed: () async {
                        if (titleController.text.isEmpty || authorController.text.isEmpty) {
                          _showSnackBar("Title and Author required for fetching", isError: true);
                          return;
                        }
                        setState(() => isFetching = true);
                        final desc = await _fetchBookDescription(titleController.text, authorController.text);
                        descriptionController.text = desc;
                        setState(() => isFetching = false);
                      },
                      icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                      label: const Text("Auto-fetch Description"),
                      style: TextButton.styleFrom(foregroundColor: Colors.blueAccent),
                    ),
                  
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
                      if (picked != null) setState(() => pickedImage = picked);
                    },
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.grey[300]!, width: 1),
                      ),
                      child: pickedImage == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_rounded, size: 40, color: Colors.grey),
                              Text("Upload Cover Photo", style: TextStyle(color: Colors.grey, fontSize: 12)),
                            ],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.file(File(pickedImage!.path), fit: BoxFit.cover),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              onPressed: isUploading ? null : () async {
                if (bookIdController.text.isEmpty || titleController.text.isEmpty || pickedImage == null) {
                  _showSnackBar("Please fill all mandatory fields and upload photo", isError: true);
                  return;
                }
                setState(() => isUploading = true);
                try {
                  final ref = FirebaseStorage.instance.ref().child('book_covers/${bookIdController.text}.jpg');
                  await ref.putFile(File(pickedImage!.path));
                  final imageUrl = await ref.getDownloadURL();

                  await FirebaseFirestore.instance.collection('books').doc(bookIdController.text).set({
                    'bookId': bookIdController.text,
                    'title': titleController.text,
                    'author': authorController.text,
                    'count': int.tryParse(countController.text) ?? 1,
                    'genre': selectedGenre ?? 'General',
                    'isAvailable': true,
                    'imageUrl': imageUrl,
                    'description': descriptionController.text,
                  });

                  if (context.mounted) {
                    Navigator.pop(context);
                    _showSnackBar("📚 New book cataloged successfully!");
                  }
                } catch (e) {
                  _showSnackBar("Error: $e", isError: true);
                } finally {
                  setState(() => isUploading = false);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00253A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: isUploading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text("Save Book", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogField(TextEditingController controller, String label, IconData icon, {bool isNumber = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF00253A), size: 20),
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF8),
      drawer: const AdminAppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_open_rounded, color: Color(0xFF00253A), size: 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          'Catalog Management',
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildAdminActionCard(
              context,
              "Add New Title",
              "Enter a new book into the library catalog with details and cover art.",
              Icons.add_to_photos_rounded,
              Colors.green,
              () => _addBookDialog(context),
            ),
            const SizedBox(height: 20),
            _buildAdminActionCard(
              context,
              "Remove Title",
              "Permanently remove a book and its records from the system.",
              Icons.delete_forever_rounded,
              Colors.redAccent,
              () => _showIdInputDialog(context, "Delete Book", "Remove", (id) async {
                final doc = await FirebaseFirestore.instance.collection('books').doc(id).get();
                if (doc.exists) {
                  await doc.reference.delete();
                  _showSnackBar("🗑️ Book removed from catalog");
                } else {
                  _showSnackBar("Book not found", isError: true);
                }
              }),
            ),
            const SizedBox(height: 20),
            _buildAdminActionCard(
              context,
              "Update Existing Stock",
              "Quickly add more copies of a book already in your inventory.",
              Icons.library_add_rounded,
              Colors.blueAccent,
              () => _showIdInputDialog(context, "Update Stock", "Add", (id) async {
                final bookRef = FirebaseFirestore.instance.collection('books').doc(id);
                final bookDoc = await bookRef.get();
                if (bookDoc.exists) {
                  await bookRef.update({'count': FieldValue.increment(1), 'isAvailable': true});
                  _showSnackBar("📦 Stock updated for $id");
                } else {
                  _showSnackBar("Book not found", isError: true);
                }
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminActionCard(BuildContext context, String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 8))
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF00253A))),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.4)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Future<void> _showIdInputDialog(BuildContext context, String title, String action, Function(String) onConfirm) async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: "Enter Book ID",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                onConfirm(controller.text.trim());
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00253A)),
            child: Text(action, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
