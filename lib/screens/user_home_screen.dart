import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:libraryqr/screens/chatbot_screen.dart';
import 'package:libraryqr/screens/user_explore_screen.dart';

import '../widgets/app_drawer.dart';
import 'book_detail_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? userName;

  late Stream<QuerySnapshot> genreStream;
  late Stream<QuerySnapshot> popularBooksStream;
  late Stream<QuerySnapshot> availableBooksStream;

  @override
  void initState() {
    super.initState();
    _fetchUserName();
    genreStream = FirebaseFirestore.instance.collection('books').snapshots();
    popularBooksStream = FirebaseFirestore.instance
        .collection('books')
        .where('isAvailable', isEqualTo: true)
        .limit(5)
        .snapshots();
    availableBooksStream = FirebaseFirestore.instance
        .collection('books')
        .where('isAvailable', isEqualTo: true)
        .limit(10)
        .snapshots();
  }

  Future<void> _fetchUserName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (mounted) {
        setState(() {
          userName = doc.data()?['name'] ?? 'User';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF3FAF8),
      drawer: AppDrawer(onToggleTheme: () {}),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_open_rounded, color: Color(0xFF00253A), size: 28),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text(
          "Gen-Lib",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 24,
            color: Color(0xFF00253A),
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('alerts')
                .where('userId', isEqualTo: userId)
                .where('isRead', isEqualTo: false)
                .snapshots(),
            builder: (context, snapshot) {
              final hasUnread = snapshot.hasData && snapshot.data!.docs.isNotEmpty;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF00253A), size: 28),
                      onPressed: () => Navigator.pushNamed(context, '/alerts'),
                    ),
                    if (hasUnread)
                      Positioned(
                        right: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _fetchUserName();
            setState(() {});
          },
          color: const Color(0xFF00253A),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Text(
                  'Hello, ${userName ?? 'Reader'}! 👋',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF00253A),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "What are we reading today?",
                  style: TextStyle(fontSize: 16, color: Colors.black54, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 25),
                
                // Search Bar Placeholder
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserExploreScreen())),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 10, offset: const Offset(0, 4))
                      ],
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.search_rounded, color: Colors.grey),
                        SizedBox(width: 12),
                        Text("Search for titles, authors, genres...", style: TextStyle(color: Colors.grey, fontSize: 14)),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 30),
                _buildSectionHeader('Popular Now', () {}),
                const SizedBox(height: 16),
                _buildPopularBooks(),
                
                const SizedBox(height: 30),
                _buildSectionHeader('Categories', () {}),
                const SizedBox(height: 16),
                _buildGenreCategories(),
                
                const SizedBox(height: 30),
                _buildSectionHeader('Recently Added', () => Navigator.pushNamed(context, '/bookList')),
                const SizedBox(height: 16),
                _buildAvailableBooks(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ChatbotScreen()));
        },
        backgroundColor: const Color(0xFF00253A),
        icon: const Icon(Icons.support_agent_rounded, color: Colors.white),
        label: const Text("Ask AI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF00253A)),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: const Text('See All', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildPopularBooks() {
    return SizedBox(
      height: 280,
      child: StreamBuilder<QuerySnapshot>(
        stream: popularBooksStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
          }
          final books = snapshot.data?.docs ?? [];
          return ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: books.length,
            itemBuilder: (context, index) {
              final data = books[index].data() as Map<String, dynamic>;
              return _buildBookCard(books[index].id, data);
            },
          );
        },
      ),
    );
  }

  Widget _buildBookCard(String id, Map<String, dynamic> data) {
    final title = data['title'] ?? 'Untitled';
    final author = data['author'] ?? 'Unknown';
    final isAvailable = data['isAvailable'] ?? false;
    final imageUrl = data['imageUrl'] as String?;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookDetailScreen(
              bookId: id,
              title: title,
              author: author,
              isAvailable: isAvailable,
            ),
          ),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 20, bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 10, offset: const Offset(0, 5))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: imageUrl != null
                    ? Image.network(imageUrl, fit: BoxFit.cover, width: double.infinity)
                    : Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.book_rounded, size: 50, color: Colors.grey),
                      ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF00253A)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      author,
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenreCategories() {
    return SizedBox(
      height: 50,
      child: StreamBuilder<QuerySnapshot>(
        stream: genreStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return Container();
          final genresSet = <String>{};
          for (var doc in snapshot.data!.docs) {
            final genre = (doc.data() as Map<String, dynamic>)['genre'];
            if (genre != null && genre.toString().trim().isNotEmpty) genresSet.add(genre.toString());
          }
          final genres = genresSet.toList();
          return ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: genres.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilterChip(
                  label: Text(genres[index]),
                  onSelected: (bool selected) {
                    Navigator.pushNamed(context, '/genreBooks', arguments: genres[index]);
                  },
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFF00253A),
                  labelStyle: const TextStyle(
                    color: Color(0xFF00253A),
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                    side: const BorderSide(color: Color(0xFF00253A), width: 1),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAvailableBooks() {
    return StreamBuilder<QuerySnapshot>(
      stream: availableBooksStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF00253A)));
        }
        final books = snapshot.data!.docs;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: books.length,
          itemBuilder: (context, index) {
            final data = books[index].data() as Map<String, dynamic>;
            return _buildHorizontalBookTile(books[index].id, data);
          },
        );
      },
    );
  }

  Widget _buildHorizontalBookTile(String id, Map<String, dynamic> data) {
    final title = data['title'] ?? 'Untitled';
    final author = data['author'] ?? 'Unknown';
    final imageUrl = data['imageUrl'] as String?;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookDetailScreen(
              bookId: id,
              title: title,
              author: author,
              isAvailable: data['isAvailable'] ?? false,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 4))
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl != null
                  ? Image.network(imageUrl, width: 60, height: 80, fit: BoxFit.cover)
                  : Container(width: 60, height: 80, color: Colors.grey[200], child: const Icon(Icons.book, color: Colors.grey)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF00253A))),
                  const SizedBox(height: 4),
                  Text(author, style: const TextStyle(fontSize: 14, color: Colors.black54)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
