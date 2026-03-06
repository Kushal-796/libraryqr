import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/admin_app_drawer.dart';

class AdminPenaltyScreen extends StatelessWidget {
  const AdminPenaltyScreen({super.key});

  Future<void> markAsPaid(String docId) async {
    try {
      await FirebaseFirestore.instance.collection('lending_requests').doc(docId).update({
        'isPaid': true,
      });
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  Future<Map<String, String>> getBookAndUserInfo(String bookId, String userId) async {
    final bookSnapshot = await FirebaseFirestore.instance.collection('books').doc(bookId).get();
    final userSnapshot = await FirebaseFirestore.instance.collection('users').doc(userId).get();

    return {
      'bookTitle': bookSnapshot.data()?['title'] ?? 'Unknown Title',
      'userName': userSnapshot.data()?['name'] ?? 'Unknown User',
    };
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
          'Fine Collections',
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('lending_requests')
            .where('penaltyAmount', isGreaterThan: 0)
            .where('isPaid', isEqualTo: false)
            .orderBy('penaltyAmount', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.check_circle_outline_rounded, size: 80, color: Colors.green),
                  ),
                  const SizedBox(height: 16),
                  const Text('No outstanding penalties', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final bookId = data['bookId'] ?? '';
              final userId = data['userId'] ?? '';
              final penaltyAmount = data['penaltyAmount'] ?? 0;
              final isReturnRequest = data['isReturnRequest'] == true;

              return FutureBuilder<Map<String, String>>(
                future: getBookAndUserInfo(bookId, userId),
                builder: (context, infoSnap) {
                  final bookTitle = infoSnap.data?['bookTitle'] ?? 'Loading...';
                  final userName = infoSnap.data?['userName'] ?? 'Loading...';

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
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), shape: BoxShape.circle),
                            child: const Icon(Icons.money_off_rounded, color: Colors.redAccent),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(bookTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF00253A))),
                                Text("Student: $userName", style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                const SizedBox(height: 4),
                                Text("₹$penaltyAmount Due", style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, fontSize: 16)),
                              ],
                            ),
                          ),
                          if (isReturnRequest)
                            ElevatedButton(
                              onPressed: () => _confirmPayment(context, doc.id),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              child: const Text("Clear", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            )
                          else
                            const Icon(Icons.hourglass_top_rounded, color: Colors.orangeAccent, size: 20),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _confirmPayment(BuildContext context, String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Confirm Payment"),
        content: const Text("Are you sure you want to mark this fine as paid manually?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Confirm", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await markAsPaid(docId);
    }
  }
}
