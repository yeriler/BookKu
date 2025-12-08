import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bookku_fix/screens/book_detail_page.dart';

class SearchPage extends StatefulWidget {
  final String query;

  const SearchPage({super.key, required this.query});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late Future<List<Map<String, dynamic>>> _searchResultsFuture;

  @override
  void initState() {
    super.initState();
    _searchResultsFuture = _fetchSearchResults(widget.query);
  }

  // --- LOGIKA PENCARIAN CERDAS ---
  Future<List<Map<String, dynamic>>> _fetchSearchResults(String query) async {
    final lowerCaseQuery = query.toLowerCase();
    final firestore = FirebaseFirestore.instance;

    try {
      // 1. Ambil semua cerita (Published only)
      // Note: Untuk skala besar, gunakan Algolia/ElasticSearch. Ini solusi client-side filtering.
      final storySnap = await firestore
          .collection('stories')
          .where('status', isNotEqualTo: 'draft') // Hanya cari yang published
          .get();

      // 2. Ambil semua data user untuk mencocokkan nama Author
      // (Optimasi: Bisa caching atau fetch on demand, tapi ini cara termudah untuk search author)
      final userSnap = await firestore.collection('users').get();
      final Map<String, String> authorMap = {
        for (var doc in userSnap.docs)
          doc.id: doc.data()['username'] ?? 'Unknown'
      };

      List<Map<String, dynamic>> filteredResults = [];

      for (var doc in storySnap.docs) {
        final data = doc.data();

        // Siapkan data untuk pengecekan
        final title = (data["title"] ?? "").toString().toLowerCase();
        final description =
            (data["description"] ?? "").toString().toLowerCase();
        final status = (data["status"] ?? "").toString().toLowerCase();

        // Cek Genre (Array)
        final List<dynamic> genresRaw = data['genres'] ?? [];
        final List<String> genres =
            genresRaw.map((e) => e.toString().toLowerCase()).toList();

        // Cek Author Name
        final authorId = data['authorId'] ?? '';
        final authorName = (authorMap[authorId] ?? "").toLowerCase();

        // --- LOGIKA PENCOCOKAN ---
        // Mencari apakah Query ada di Judul, Deskripsi, Penulis, Status, atau salah satu Genre
        bool matchTitle = title.contains(lowerCaseQuery);
        bool matchDesc = description.contains(lowerCaseQuery);
        bool matchAuthor = authorName.contains(lowerCaseQuery);
        bool matchStatus =
            status == lowerCaseQuery; // misal user ketik "end" atau "ongoing"
        bool matchGenre = genres.any((g) => g.contains(lowerCaseQuery));

        if (matchTitle ||
            matchDesc ||
            matchAuthor ||
            matchStatus ||
            matchGenre) {
          filteredResults.add({
            "storyId": doc.id,
            "title": data["title"] ?? "Untitled",
            "coverUrl": data["coverUrl"] ?? "https://placehold.co/110x150",
            "description": data["description"] ?? "No description.",
            "status": data["status"] ?? "ongoing",
            "authorName": authorMap[authorId] ??
                "Unknown", // Kirim nama author untuk ditampilkan
            "genres": genresRaw, // Kirim genre untuk ditampilkan
          });
        }
      }

      return filteredResults;
    } catch (e) {
      debugPrint("Error searching: $e");
      return [];
    }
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
          "Hasil: \"${widget.query}\"",
          style:
              const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _searchResultsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final results = snapshot.data ?? [];

          if (results.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 60, color: Colors.grey),
                  const SizedBox(height: 10),
                  Text(
                    "Tidak ditemukan kecocokan untuk\n\"${widget.query}\"",
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    "Coba cari judul, penulis, atau genre lain.",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final book = results[index];
              return _buildSearchItem(context, book);
            },
          );
        },
      ),
    );
  }

  Widget _buildSearchItem(BuildContext context, Map<String, dynamic> book) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookDetailPage(storyId: book["storyId"]),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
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
            // Cover
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                book["coverUrl"],
                width: 70,
                height: 100,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => Container(
                  width: 70,
                  height: 100,
                  color: Colors.grey[300],
                  child: const Icon(Icons.broken_image),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book["title"],
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    "Oleh: ${book['authorName']}",
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 4),
                  // Menampilkan Genre sebagai Chips kecil
                  if (book['genres'] != null &&
                      (book['genres'] as List).isNotEmpty)
                    Wrap(
                      spacing: 4,
                      children:
                          (book['genres'] as List).take(3).map<Widget>((g) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            g.toString(),
                            style: TextStyle(
                                fontSize: 10, color: Colors.blue.shade800),
                          ),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    book["description"],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            // Status Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: book["status"] == "end"
                    ? Colors.purple.shade100
                    : Colors.green.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                (book["status"] ?? "Ongoing").toString().toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: book["status"] == "end"
                      ? Colors.purple
                      : Colors.green[800],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
