import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:libraryqr/widgets/app_drawer.dart';
import 'package:libraryqr/screens/user_home_screen.dart';

class BorrowedBooksScreen extends StatefulWidget {
  const BorrowedBooksScreen({Key? key}) : super(key: key);

  @override
  State<BorrowedBooksScreen> createState() => _BorrowedBooksScreenState();
}

class _BorrowedBooksScreenState extends State<BorrowedBooksScreen> {
  final user = FirebaseAuth.instance.currentUser;

  Future<void> _sendReturnRequest(String lendingRequestId, String bookId) async {
    try {
      final userId = user?.uid;
      if (userId == null) throw Exception("User not logged in");

      // Check for unpaid penalties for this specific book
      final penaltySnapshot = await FirebaseFirestore.instance
          .collection('penalties')
          .where('userId', isEqualTo: userId)
          .where('bookId', isEqualTo: bookId)
          .where('isPaid', isEqualTo: false)
          .limit(1)
          .get();

      String? penaltyId;
      if (penaltySnapshot.docs.isNotEmpty) {
        penaltyId = penaltySnapshot.docs.first.id;
      }

      await FirebaseFirestore.instance.collection('lending_requests').doc(lendingRequestId).update({
        'isReturnRequest': true,
        'returnRequestStatus': 'pending',
        'returnTimestamp': Timestamp.now(),
        if (penaltyId != null) 'penaltyId': penaltyId,
      });

      _showSnackBar('Return request sent successfully!', isSuccess: true);
    } catch (e) {
      _showSnackBar('Error: $e');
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

  int _getSortPriority(Map<String, dynamic> data) {
    final isReturnRequested = data['isReturnRequest'] == true;
    final isRejected = data['returnRequestStatus'] == 'rejected';
    if (!isReturnRequested) return 0;
    if (isReturnRequested && !isRejected) return 1;
    if (isRejected) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF8),
      drawer: AppDrawer(onToggleTheme: () {}),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF00253A)),
          onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const UserHomeScreen())),
        ),
        title: const Text(
          "Borrowed Books",
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('lending_requests')
            .where('userId', isEqualTo: user?.uid)
            .where('status', isEqualTo: 'approved')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
          }

          final requests = snapshot.data?.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['isReturned'] != true;
          }).toList() ?? [];

          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.library_books_rounded, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text("No active borrowings found", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          requests.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            return _getSortPriority(aData).compareTo(_getSortPriority(bData));
          });

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final data = requests[index].data() as Map<String, dynamic>;
              return _buildBorrowedItem(requests[index].id, data);
            },
          );
        },
      ),
    );
  }

  Widget _buildBorrowedItem(String requestId, Map<String, dynamic> data) {
    final bookId = data['bookId'];
    final isReturnRequested = data['isReturnRequest'] == true;
    final returnStatus = data['returnRequestStatus'];
    final canRequestReturn = !isReturnRequested || returnStatus == 'rejected';

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('books').doc(bookId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) return const SizedBox.shrink();

        final bookData = snapshot.data!.data() as Map<String, dynamic>;
        final title = bookData['title'] ?? 'Untitled';
        final author = bookData['author'] ?? 'Unknown';
        final imageUrl = bookData['imageUrl'] as String?;

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(imageUrl, width: 70, height: 100, fit: BoxFit.cover)
                      : Container(width: 70, height: 100, color: Colors.grey[200], child: const Icon(Icons.book, color: Colors.grey)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF00253A))),
                      const SizedBox(height: 4),
                      Text("by $author", style: const TextStyle(fontSize: 14, color: Colors.black54)),
                      const SizedBox(height: 12),
                      _buildStatusChip(isReturnRequested, returnStatus),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (canRequestReturn)
                  IconButton(
                    onPressed: () => _sendReturnRequest(requestId, bookId),
                    icon: const Icon(Icons.keyboard_return_rounded, color: Color(0xFF00253A)),
                    tooltip: "Return Book",
                  )
                else
                  const Icon(Icons.hourglass_empty_rounded, color: Colors.orangeAccent),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(bool isRequested, String? status) {
    Color color = Colors.blueAccent;
    String label = "Borrowed";

    if (isRequested) {
      if (status == 'pending') {
        color = Colors.orangeAccent;
        label = "Return Pending";
      } else if (status == 'rejected') {
        color = Colors.redAccent;
        label = "Return Rejected";
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }
}
