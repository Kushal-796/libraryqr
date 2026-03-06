import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class BookDetailScreen extends StatefulWidget {
  final String bookId;
  final String title;
  final String author;
  final bool isAvailable;

  const BookDetailScreen({
    super.key,
    required this.bookId,
    required this.title,
    required this.author,
    required this.isAvailable,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _isLoading = false;
  bool _requestMade = false;
  bool _isInWishlist = false;
  String? _imageUrl;
  String _genre = 'Unknown';
  int _copies = 0;
  int _nob = 0;

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _checkIfRequestAlreadyMade();
    _fetchBookDetails();
    _checkIfInWishlist();
    _fetchUserBookCount();
  }

  Future<void> _fetchBookDetails() async {
    try {
      final doc = await _firestore.collection('books').doc(widget.bookId).get();
      if (doc.exists) {
        final data = doc.data()!;
        if (mounted) {
          setState(() {
            _imageUrl = data['imageUrl'];
            _genre = data['genre'] ?? 'Unknown';
            _copies = data['count'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint("Failed to fetch book details: $e");
    }
  }

  Future<void> _checkIfRequestAlreadyMade() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final query = await _firestore
        .collection('lending_requests')
        .where('userId', isEqualTo: userId)
        .where('bookId', isEqualTo: widget.bookId)
        .where('status', isEqualTo: 'pending')
        .get();

    if (query.docs.isNotEmpty && mounted) {
      setState(() => _requestMade = true);
    }
  }

  Future<void> _fetchUserBookCount() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final doc = await _firestore.collection('users').doc(userId).get();
    if (doc.exists && mounted) {
      setState(() {
        _nob = doc.data()?['nob'] ?? 0;
      });
    }
  }

  Future<void> _checkIfInWishlist() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final userDoc = await _firestore.collection('users').doc(userId).get();
    final wishlist = userDoc.data()?['wishlist'] ?? [];

    if (mounted) {
      setState(() {
        _isInWishlist = (wishlist as List).contains(widget.bookId);
      });
    }
  }

  Future<void> _toggleWishlist() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final userRef = _firestore.collection('users').doc(userId);
    
    setState(() => _isInWishlist = !_isInWishlist);

    try {
      if (_isInWishlist) {
        await userRef.update({'wishlist': FieldValue.arrayUnion([widget.bookId])});
      } else {
        await userRef.update({'wishlist': FieldValue.arrayRemove([widget.bookId])});
      }
    } catch (e) {
      if (mounted) setState(() => _isInWishlist = !_isInWishlist);
      _showSnack("Error updating wishlist");
    }
  }

  Future<void> _sendBorrowRequest() async {
    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final userRef = _firestore.collection('users').doc(user.uid);

      await _firestore.collection('lending_requests').add({
        'userId': user.uid,
        'bookId': widget.bookId,
        'status': 'pending',
        'timestamp': Timestamp.now(),
        'isReturned': false,
        'bookTitle': widget.title,
      });

      await userRef.update({'nob': FieldValue.increment(1)});

      if (mounted) {
        setState(() {
          _requestMade = true;
          _nob += 1;
        });
      }

      _showSnack('📩 Request sent successfully!', isSuccess: true);
    } catch (e) {
      _showSnack('⚠️ Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {bool isSuccess = false}) {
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
    final isBorrowDisabled = _requestMade || !widget.isAvailable || _nob >= 5;

    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF8),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 450,
            pinned: true,
            backgroundColor: const Color(0xFF00253A),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: Icon(_isInWishlist ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: Colors.pinkAccent),
                onPressed: _toggleWishlist,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  _imageUrl != null
                      ? Image.network(_imageUrl!, fit: BoxFit.cover)
                      : Container(color: Colors.grey[300], child: const Icon(Icons.book, size: 100, color: Colors.white)),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withAlpha(178),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFF3FAF8),
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF00253A)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "by ${widget.author}",
                              style: TextStyle(fontSize: 18, color: Colors.black.withAlpha(153), fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: widget.isAvailable ? Colors.green.withAlpha(25) : Colors.red.withAlpha(25),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          widget.isAvailable ? "Available" : "Borrowed",
                          style: TextStyle(
                            color: widget.isAvailable ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(Icons.category_rounded, "Genre", _genre),
                      _buildInfoItem(Icons.copy_rounded, "Copies", "$_copies"),
                      _buildInfoItem(Icons.qr_code_2_rounded, "ID", widget.bookId.substring(0, 5).toUpperCase()),
                    ],
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    "Description",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF00253A)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "This is a placeholder for the book description. In a real application, this would contain a summary of the book's content, its historical context, or critical reviews.",
                    style: TextStyle(fontSize: 15, color: Colors.black.withAlpha(178), height: 1.5),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: _isLoading
            ? const Center(heightFactor: 1, child: CircularProgressIndicator(color: Color(0xFF00253A)))
            : Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isBorrowDisabled ? null : _sendBorrowRequest,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00253A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                        disabledBackgroundColor: Colors.grey[300],
                      ),
                      child: Text(
                        _requestMade ? "Request Pending" : (_nob >= 5 ? "Borrow Limit Reached" : "Borrow This Book"),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [
            BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 10)
          ]),
          child: Icon(icon, color: const Color(0xFF00253A)),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF00253A))),
      ],
    );
  }
}
