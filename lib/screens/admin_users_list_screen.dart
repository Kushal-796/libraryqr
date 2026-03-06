import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:libraryqr/screens/admin_users_borrowed_books_screen.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../widgets/admin_app_drawer.dart';

class AdminUsersListScreen extends StatefulWidget {
  const AdminUsersListScreen({super.key});

  @override
  State<AdminUsersListScreen> createState() => _AdminUsersListScreenState();
}

class _AdminUsersListScreenState extends State<AdminUsersListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Future<Map<String, dynamic>?> _fetchUserData(String userId) async {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      return userDoc.data();
    } catch (e) {
      return null;
    }
  }

  Future<void> _generateReport() async {
    final pdf = pw.Document();
    final lendingSnapshot = await FirebaseFirestore.instance
        .collection('lending_requests')
        .where('status', isEqualTo: 'approved')
        .orderBy('timestamp', descending: true)
        .get();

    final List<List<String>> rows = [];
    int serial = 1;

    for (final doc in lendingSnapshot.docs) {
      final data = doc.data();
      final userId = data['userId'];
      final bookId = data['bookId'];
      final timestamp = (data['timestamp'] as Timestamp).toDate();
      final formattedDate = "${timestamp.day}/${timestamp.month}/${timestamp.year}";

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      final bookDoc = await FirebaseFirestore.instance.collection('books').doc(bookId).get();

      final userName = userDoc.data()?['name'] ?? 'Unknown';
      final bookTitle = bookDoc.data()?['title'] ?? 'Unknown';
      final amount = (data['penaltyAmount'] ?? 0).toDouble();
      final isPaid = data['isPaid'] == true;

      rows.add([
        serial.toString(),
        userName,
        bookTitle,
        formattedDate,
        "₹${amount.toStringAsFixed(0)} (${isPaid ? 'Paid' : 'Unpaid'})",
      ]);
      serial++;
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(level: 0, child: pw.Text("Gen-Lib Transaction Report", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold))),
          pw.SizedBox(height: 20),
          pw.Table.fromTextArray(
            headers: ['#', 'Student', 'Book', 'Date', 'Penalty Status'],
            data: rows,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey900),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
          'User Directory',
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: "Search students by name...",
                  prefixIcon: Icon(Icons.search_rounded, color: Color(0xFF00253A)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 15),
                ),
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase().trim()),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
                }

                final users = snapshot.data?.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final email = (data['email'] ?? '').toString().toLowerCase();
                  return name.contains(_searchQuery) || email.contains(_searchQuery);
                }).toList() ?? [];

                if (users.isEmpty) {
                  return const Center(child: Text("No users found", style: TextStyle(color: Colors.grey)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  physics: const BouncingScrollPhysics(),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final data = users[index].data() as Map<String, dynamic>;
                    final name = data['name'] ?? 'Anonymous';
                    final email = data['email'] ?? 'No email';
                    final nob = data['nob'] ?? 0;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
                        ],
                      ),
                      child: ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdminUsersBorrowedBooksScreen(userId: users[index].id, userName: name),
                            ),
                          );
                        },
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          radius: 25,
                          backgroundColor: const Color(0xFF00253A).withOpacity(0.1),
                          child: const Icon(Icons.person_rounded, color: Color(0xFF00253A)),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF00253A))),
                        subtitle: Text(email, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: nob > 0 ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "$nob Active",
                            style: TextStyle(
                              color: nob > 0 ? Colors.orange : Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _generateReport,
        backgroundColor: const Color(0xFF00253A),
        icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.white),
        label: const Text("Export Report", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
