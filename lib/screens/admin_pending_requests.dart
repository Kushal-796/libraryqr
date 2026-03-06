import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/admin_app_drawer.dart';
import 'admin_available_books_screen.dart';

class AdminPendingRequests extends StatefulWidget {
  const AdminPendingRequests({super.key});

  @override
  State<AdminPendingRequests> createState() => _AdminPendingRequestsState();
}

class _AdminPendingRequestsState extends State<AdminPendingRequests> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, String>> _getBookTitleAndUserName(String bookId, String userId) async {
    String bookTitle = 'Unknown Book';
    String userName = 'Unknown User';
    try {
      final bookSnap = await _firestore.collection('books').doc(bookId).get();
      if (bookSnap.exists) bookTitle = bookSnap.data()?['title'] ?? bookTitle;
      final userSnap = await _firestore.collection('users').doc(userId).get();
      if (userSnap.exists) userName = userSnap.data()?['name'] ?? userName;
    } catch (e) {
      debugPrint('Error: $e');
    }
    return {'bookTitle': bookTitle, 'userName': userName};
  }

  Future<void> _updateRequest(String requestId, String bookId, String status) async {
    final requestRef = _firestore.collection('lending_requests').doc(requestId);
    final bookRef = _firestore.collection('books').doc(bookId);

    try {
      if (status == 'approved') {
        await _firestore.runTransaction((transaction) async {
          final bookSnap = await transaction.get(bookRef);
          final requestSnap = await transaction.get(requestRef);
          final userId = requestSnap.data()?['userId'];

          if (!bookSnap.exists || !requestSnap.exists || userId == null) return;

          final currentCount = bookSnap.get('count') ?? 0;
          final bookTitle = bookSnap.get('title') ?? 'Unknown Book';

          if (currentCount > 0) {
            transaction.update(bookRef, {
              'count': currentCount - 1,
              'isAvailable': (currentCount - 1) > 0,
            });
            transaction.update(requestRef, {
              'status': 'approved',
              'approvedAt': Timestamp.now(),
              'isPaid': false,
              'isReturnRequest': false,
            });
            transaction.set(_firestore.collection('alerts').doc(), {
              'userId': userId,
              'bookId': bookId,
              'isRead': false,
              'timestamp': Timestamp.now(),
              'message': '✅ Your request for "$bookTitle" has been approved!',
            });
          }
        });
      } else {
        final requestSnap = await requestRef.get();
        final userId = requestSnap.data()?['userId'];
        final bookSnap = await bookRef.get();
        final bookTitle = bookSnap.data()?['title'] ?? 'Unknown Book';

        await requestRef.update({'status': 'rejected'});
        
        if (userId != null) {
          final userRef = _firestore.collection('users').doc(userId);
          await userRef.update({'nob': FieldValue.increment(-1)});
          
          await _firestore.collection('alerts').add({
            'userId': userId,
            'bookId': bookId,
            'isRead': false,
            'timestamp': Timestamp.now(),
            'message': '❌ Your request for "$bookTitle" was rejected.',
          });
        }
      }
      _showSnackBar("Request ${status == 'approved' ? 'approved' : 'rejected'}", isSuccess: status == 'approved');
    } catch (e) {
      _showSnackBar("Error: $e");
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
          'Pending Approvals',
          style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('lending_requests')
            .where('status', isEqualTo: 'pending')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
          }

          final requests = snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.rule_folder_rounded, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('No pending requests found', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              final bookId = request['bookId'];
              final userId = request['userId'];

              return FutureBuilder<Map<String, String>>(
                future: _getBookTitleAndUserName(bookId, userId),
                builder: (context, infoSnap) {
                  final bookTitle = infoSnap.data?['bookTitle'] ?? 'Loading...';
                  final userName = infoSnap.data?['userName'] ?? 'Loading...';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), shape: BoxShape.circle),
                                child: const Icon(Icons.history_edu_rounded, color: Colors.orange),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(bookTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF00253A))),
                                    Text("Requested by $userName", style: const TextStyle(fontSize: 13, color: Colors.black54)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () => _updateRequest(request.id, bookId, 'rejected'),
                                icon: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 20),
                                label: const Text("Reject", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton.icon(
                                onPressed: () => _updateRequest(request.id, bookId, 'approved'),
                                icon: const Icon(Icons.check_rounded, size: 20),
                                label: const Text("Approve"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00253A),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 0,
                                ),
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
