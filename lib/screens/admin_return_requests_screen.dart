import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:libraryqr/widgets/admin_app_drawer.dart';

class AdminReturnRequestsScreen extends StatelessWidget {
  const AdminReturnRequestsScreen({super.key});

  Future<Map<String, dynamic>> _fetchDetails(String userId, String bookId, Map<String, dynamic> requestData) async {
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
    final bookDoc = await FirebaseFirestore.instance.collection('books').doc(bookId).get();

    final isPaid = requestData['isPaid'] == true;
    final amount = (requestData['penaltyAmount'] ?? 0).toDouble();
    bool canApprove = isPaid || amount == 0;

    return {
      'userName': userDoc.data()?['name'] ?? 'Unknown',
      'bookTitle': bookDoc.data()?['title'] ?? 'Unknown',
      'canApprove': canApprove,
    };
  }

  Future<void> _processReturn(BuildContext context, String requestId, String bookId, bool approve) async {
    final firestore = FirebaseFirestore.instance;
    try {
      if (approve) {
        await firestore.runTransaction((txn) async {
          final bookRef = firestore.collection('books').doc(bookId);
          final requestRef = firestore.collection('lending_requests').doc(requestId);
          
          final bookSnap = await txn.get(bookRef);
          final requestSnap = await txn.get(requestRef);
          final userId = requestSnap.get('userId');
          final userRef = firestore.collection('users').doc(userId);
          
          txn.update(bookRef, {'count': FieldValue.increment(1), 'isAvailable': true});
          txn.update(requestRef, {
            'isReturned': true,
            'isReturnRequest': false,
            'returnRequestStatus': 'approved',
            'processedAt': Timestamp.now(),
          });
          txn.update(userRef, {'nob': FieldValue.increment(-1)});

          transactionSet(txn, firestore.collection('alerts').doc(), {
            'userId': userId,
            'message': '✅ Your return for "${bookSnap.get('title')}" has been processed.',
            'timestamp': Timestamp.now(),
            'isRead': false,
          });
        });
      } else {
        await firestore.collection('lending_requests').doc(requestId).update({
          'isReturnRequest': false,
          'returnRequestStatus': 'rejected',
        });
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(approve ? "Return Processed" : "Return Rejected")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // Helper for transaction sets if needed, but txn.set is fine
  void transactionSet(Transaction txn, DocumentReference ref, Map<String, dynamic> data) {
    txn.set(ref, data);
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
        title: const Text('Return Desk', style: TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900)),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('lending_requests')
            .where('isReturnRequest', isEqualTo: true)
            .where('returnRequestStatus', isEqualTo: 'pending')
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
                  Icon(Icons.assignment_turned_in_rounded, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('No return requests pending', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final doc = requests[index];
              final data = doc.data() as Map<String, dynamic>;
              
              return FutureBuilder<Map<String, dynamic>>(
                future: _fetchDetails(data['userId'], data['bookId'], data),
                builder: (context, detailsSnap) {
                  if (!detailsSnap.hasData) return const SizedBox(height: 100);
                  
                  final details = detailsSnap.data!;
                  final canApprove = details['canApprove'];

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
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle),
                                child: const Icon(Icons.assignment_return_rounded, color: Colors.blueAccent),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(details['bookTitle'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF00253A))),
                                    Text("From: ${details['userName']}", style: const TextStyle(fontSize: 13, color: Colors.black54)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (!canApprove)
                                const Expanded(
                                  child: Row(
                                    children: [
                                      Icon(Icons.error_outline_rounded, size: 14, color: Colors.redAccent),
                                      SizedBox(width: 4),
                                      Text("Unpaid fine", style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              TextButton(
                                onPressed: () => _processReturn(context, doc.id, data['bookId'], false),
                                child: const Text("Reject", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: canApprove ? () => _processReturn(context, doc.id, data['bookId'], true) : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00253A),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text("Confirm Return"),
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
