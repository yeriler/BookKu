import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bookku_fix/screens/book_detail_page.dart';

class GenrePage extends StatefulWidget {
  final String genre;

  const GenrePage({super.key, required this.genre});

  @override
  _GenrePageState createState() => _GenrePageState();
}

class _GenrePageState extends State<GenrePage> {
  late Future<List<Map<String, dynamic>>> _genreStoriesFuture;

  @override
  void initState() {
    super.initState();
    _genreStoriesFuture = _fetchStoriesByGenre();
  }

  // --- SOLUSI ERROR INDEX: QUERY SEDERHANA + FILTER MANUAL ---
  Future<List<Map<String, dynamic>>> _fetchStoriesByGenre() async {
    final firestore = FirebaseFirestore.instance;

    // 1. Ambil data dengan query sederhana (hanya sorting)
    // HAPUS .where() di sini agar tidak error index
    final snapshot = await firestore
        .collection('stories')
        .orderBy('updatedAt', descending: true)
        .get();

    List<Map<String, dynamic>> filteredList = [];

    // 2. Ambil data Author (untuk menampilkan nama)
    final userSnap = await firestore.collection('users').get();
    final Map<String, String> authorMap = {
      for (var doc in userSnap.docs) doc.id: doc.data()['username'] ?? 'Unknown'
    };

    // 3. Lakukan Filter di dalam aplikasi (Client-side)
    for (var doc in snapshot.docs) {
      final data = doc.data();

      // Filter 1: Jangan tampilkan Draft
      final status = data['status'] ?? 'draft';
      if (status == 'draft') continue;

      // Filter 2: Cek Genre
      final List<dynamic> rawGenres = data['genres'] ?? [];
      final List<String> storyGenres =
          rawGenres.map((e) => e.toString()).toList();

      bool match = false;
      if (widget.genre == "Semua Genre") {
        match = true;
      } else {
        // Cek apakah list genre cerita mengandung genre yang dipilih
        match = storyGenres.contains(widget.genre);
      }

      if (match) {
        filteredList.add({
          "storyId": doc.id,
          "title": data["title"] ?? "Untitled",
          "coverUrl": data["coverUrl"] ?? "https://placehold.co/110x150",
          "description": data["description"] ?? "No description.",
          "status": status,
          "authorId": data["authorId"],
          "authorName": authorMap[data["authorId"]] ?? "Penulis",
          "genres": storyGenres,
        });
      }
    }

    return filteredList;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.genre,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _genreStoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final genreBooks = snapshot.data ?? [];

          if (genreBooks.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.menu_book, size: 50, color: Colors.grey),
                  const SizedBox(height: 10),
                  Text(
                    "Belum ada buku di genre '${widget.genre}'",
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: genreBooks.length,
            itemBuilder: (context, index) {
              final book = genreBooks[index];

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookDetailPage(storyId: book['storyId']),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 18),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 4,
                        color: Colors.black12,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          book['coverUrl'],
                          width: 100,
                          height: 140,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            width: 100,
                            height: 140,
                            color: Colors.grey[300],
                            child: const Center(
                              child: Icon(Icons.broken_image),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              book['title'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              "Oleh: ${book['authorName']}",
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // TAMPILKAN GENRE
                            if ((book['genres'] as List).isNotEmpty)
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: (book['genres'] as List)
                                    .take(3)
                                    .map<Widget>((g) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                          color: Colors.blue.shade100),
                                    ),
                                    child: Text(
                                      g,
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.blue.shade800),
                                    ),
                                  );
                                }).toList(),
                              ),
                            const SizedBox(height: 8),

                            Text(
                              book['description'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54),
                            ),
                          ],
                        ),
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
