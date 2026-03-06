import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:libraryqr/screens/user_home_screen.dart';
import 'package:libraryqr/widgets/app_drawer.dart';

class HistoryScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const HistoryScreen({super.key, required this.onToggleTheme});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<Map<String, dynamic>>> _fetchReturnedBooks() async {
    final user = _auth.currentUser;
    if (user == null) return [];

    final lendingSnapshot = await _firestore
        .collection('lending_requests')
        .where('userId', isEqualTo: user.uid)
        .where('isReturned', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .get();

    List<Map<String, dynamic>> history = [];

    for (var doc in lendingSnapshot.docs) {
      final lendingData = doc.data();
      final bookId = lendingData['bookId'];

      final bookDoc = await _firestore.collection('books').doc(bookId).get();
      final bookData = bookDoc.data();

      if (bookData != null) {
        history.add({
          'title': bookData['title'],
          'author': bookData['author'],
          'imageUrl': bookData['imageUrl'],
          'timestamp': lendingData['timestamp'],
        });
      }
    }

    return history;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF8),
      drawer: AppDrawer(onToggleTheme: widget.onToggleTheme),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF00253A)),
          onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const UserHomeScreen())),
        ),
        title: const Text(
          'Reading History',
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchReturnedBooks(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
          }

          final history = snapshot.data ?? [];

          if (history.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_rounded, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('No reading history found', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            itemCount: history.length,
            itemBuilder: (context, index) {
              final item = history[index];
              final date = (item['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
              final formattedDate = DateFormat('MMM d, yyyy').format(date);
              final imageUrl = item['imageUrl'] as String?;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: imageUrl != null && imageUrl.isNotEmpty
                            ? Image.network(imageUrl, width: 50, height: 70, fit: BoxFit.cover)
                            : Container(width: 50, height: 70, color: Colors.grey[100], child: const Icon(Icons.book, color: Colors.grey, size: 20)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item['title'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF00253A))),
                            const SizedBox(height: 2),
                            Text(item['author'] ?? 'Unknown', style: const TextStyle(fontSize: 13, color: Colors.black54)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text("Returned $formattedDate", style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                        child: const Text("DONE", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 10)),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
