import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({Key? key}) : super(key: key);

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final String? userId = FirebaseAuth.instance.currentUser?.uid;
  final Set<String> selectedIds = {};
  bool isSelectionMode = false;

  Stream<QuerySnapshot> _getAlertsStream() {
    return FirebaseFirestore.instance
        .collection('alerts')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  void _toggleSelection(String docId) {
    setState(() {
      if (selectedIds.contains(docId)) {
        selectedIds.remove(docId);
        if (selectedIds.isEmpty) isSelectionMode = false;
      } else {
        selectedIds.add(docId);
        isSelectionMode = true;
      }
    });
  }

  void _selectAll(List<QueryDocumentSnapshot> alerts) {
    setState(() {
      selectedIds.addAll(alerts.map((doc) => doc.id));
      isSelectionMode = true;
    });
  }

  Future<void> _deleteSelected() async {
    final batch = FirebaseFirestore.instance.batch();
    for (final id in selectedIds) {
      final ref = FirebaseFirestore.instance.collection('alerts').doc(id);
      batch.delete(ref);
    }
    await batch.commit();
    setState(() {
      selectedIds.clear();
      isSelectionMode = false;
    });
    _showSnackBar("Deleted selected alerts");
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: const Color(0xFF00253A),
      ),
    );
  }

  Future<void> _markAsRead(DocumentSnapshot doc) async {
    if (doc.exists && doc['isRead'] == false) {
      await doc.reference.update({'isRead': true});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            isSelectionMode ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
            color: const Color(0xFF00253A),
          ),
          onPressed: () {
            if (isSelectionMode) {
              setState(() {
                selectedIds.clear();
                isSelectionMode = false;
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          isSelectionMode ? "${selectedIds.length} Selected" : "Notifications",
          style: const TextStyle(color: Color(0xFF00253A), fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
        actions: isSelectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.select_all_rounded, color: Color(0xFF00253A)),
                  onPressed: () {
                    FirebaseFirestore.instance
                        .collection('alerts')
                        .where('userId', isEqualTo: userId)
                        .get()
                        .then((snapshot) => _selectAll(snapshot.docs));
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                  onPressed: _deleteSelected,
                ),
              ]
            : [],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getAlertsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
          }

          final alerts = snapshot.data?.docs ?? [];

          if (alerts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none_rounded, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('No notifications yet', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            physics: const BouncingScrollPhysics(),
            itemCount: alerts.length,
            itemBuilder: (context, index) {
              final alert = alerts[index];
              final docId = alert.id;
              final data = alert.data() as Map<String, dynamic>;
              final message = data['message'] ?? '';
              final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
              final formattedDate = timestamp != null
                  ? DateFormat('MMM d, h:mm a').format(timestamp)
                  : 'Just now';
              final isRead = data['isRead'] == true;
              final isSelected = selectedIds.contains(docId);

              if (!isRead && !isSelectionMode) {
                _markAsRead(alert);
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onLongPress: () => _toggleSelection(docId),
                  onTap: () {
                    if (isSelectionMode) {
                      _toggleSelection(docId);
                    }
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.indigo.withOpacity(0.05) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF00253A) : (isRead ? Colors.transparent : Colors.blueAccent.withOpacity(0.3)),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isRead ? Colors.grey[100] : Colors.blueAccent.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isRead ? Icons.notifications_none_rounded : Icons.notifications_active_rounded,
                            color: isRead ? Colors.grey : Colors.blueAccent,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message,
                                style: TextStyle(
                                  fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                                  fontSize: 15,
                                  color: const Color(0xFF00253A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formattedDate,
                                style: const TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        if (isSelectionMode)
                          Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: isSelected ? const Color(0xFF00253A) : Colors.grey[300],
                          )
                        else if (!isRead)
                          const CircleAvatar(radius: 4, backgroundColor: Colors.blueAccent),
                      ],
                    ),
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
