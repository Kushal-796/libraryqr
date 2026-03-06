import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUsersBorrowedBooksScreen extends StatelessWidget {
  final String userId;
  final String userName;

  const AdminUsersBorrowedBooksScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  Future<Map<String, dynamic>?> _fetchBookData(String bookId) async {
    try {
      final bookDoc = await FirebaseFirestore.instance.collection('books').doc(bookId).get();
      return bookDoc.data();
    } catch (e) {
      return null;
    }
  }

  Future<void> _sendAlert(BuildContext context, String bookId) async {
    final TextEditingController _controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Send Notification", style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: "Enter message for student...",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final message = _controller.text.trim();
              if (message.isNotEmpty) {
                await FirebaseFirestore.instance.collection('alerts').add({
                  'userId': userId,
                  'bookId': bookId,
                  'message': message,
                  'timestamp': Timestamp.now(),
                  'isRead': false,
                });
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Alert sent!")));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00253A)),
            child: const Text("Send", style: TextStyle(color: Colors.white)),
          ),
        ],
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
        title: Text(
          "$userName's Catalog",
          style: const TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('lending_requests')
            .where('userId', isEqualTo: userId)
            .where('status', isEqualTo: 'approved')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text("No active borrowings found.", style: TextStyle(color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final requestData = docs[index].data() as Map<String, dynamic>;
              final bookId = requestData['bookId'];
              final isReturned = requestData['isReturned'] == true;
              final isPaid = requestData['isPaid'] == true;
              final penalty = requestData['penaltyAmount'] ?? 0;

              return FutureBuilder<Map<String, dynamic>?>(
                future: _fetchBookData(bookId),
                builder: (context, bookSnap) {
                  if (!bookSnap.hasData) return const SizedBox(height: 100);
                  
                  final book = bookSnap.data!;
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
                      child: Column(
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(book['imageUrl'] ?? '', width: 50, height: 70, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 50, height: 70, color: Colors.grey[100])),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(book['title'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF00253A))),
                                    Text("Status: ${isReturned ? 'Returned' : 'In Possession'}", style: TextStyle(fontSize: 12, color: isReturned ? Colors.green : Colors.orange, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (penalty > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded, size: 14, color: Colors.redAccent),
                                  const SizedBox(width: 4),
                                  Text("Fine: ₹$penalty (${isPaid ? 'Paid' : 'Unpaid'})", style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () => _sendAlert(context, bookId),
                                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                                label: const Text("Ping User", style: TextStyle(fontWeight: FontWeight.bold)),
                                style: TextButton.styleFrom(foregroundColor: const Color(0xFF00253A)),
                              ),
                            ],
                          ),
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
}
