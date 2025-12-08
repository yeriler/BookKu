import 'package:flutter/material.dart';
import 'package:bookku_fix/utils/favorite_manager.dart'; // Asumsi utility ini ada
import 'package:bookku_fix/screens/book_detail_page.dart'; // Untuk navigasi ke detail buku

class FavoritePage extends StatefulWidget {
  @override
  _FavoritePageState createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  // Gunakan state untuk menyimpan daftar favorit (hanya ID dan metadata cache)
  List<Map<String, dynamic>> _favoriteStories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Memuat daftar favorit saat halaman dimuat
    _loadFavorites();
  }

  // Fungsi untuk memuat daftar favorit dari FavoriteManager
  void _loadFavorites() async {
    // 1. Muat cache favorite list dari Firestore (hanya storyId, title, coverUrl)
    await FavoriteManager.loadCache();

    setState(() {
      _favoriteStories = FavoriteManager.getFavorites();
      _isLoading = false;
    });
  }

  // Fungsi untuk menghapus item dari favorit dan refresh tampilan ⬅️ FIXED
  void _removeFavorite(String storyId) async {
    // Panggil toggleFavorite dengan metadata minimal (karena kita tahu ini untuk dihapus)
    await FavoriteManager.toggleFavorite(
      storyId: storyId,
      storyMetadata: {
        "title": "dummy", // Data placeholder karena kita hanya ingin menghapus
        "coverUrl": "dummy",
      },
    );

    // Refresh list agar item hilang dari tampilan
    _loadFavorites();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Berhasil dihapus dari Favorit.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // PENTING: Jika FavoriteManager.getFavorites() mengembalikan list Map
    // kita harus memastikan cast-nya aman sebelum digunakan di Listview
    final favoriteBooks = _favoriteStories;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Buku Favorit"),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: favoriteBooks.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 80, color: Colors.grey),
                  SizedBox(height: 10),
                  Text(
                    "Belum ada buku favorit.",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 5),
                  Text(
                    "Tambahkan cerita dari halaman detail buku!",
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: favoriteBooks.length,
              itemBuilder: (context, index) {
                final story = favoriteBooks[index];

                // PENTING: Gunakan key yang dijamin ada di cache (storyId, title, coverUrl)
                final storyId = story['storyId'] as String;
                final title = story['title'] as String;
                final coverUrl = story['coverUrl'] as String;

                // AuthorName tidak selalu dijamin ada di cache, gunakan fallback
                final authorName = story['authorName'] ?? "Loading Author";

                return FavoriteBookTile(
                  storyId: storyId,
                  title: title,
                  coverUrl: coverUrl,
                  authorName: authorName,
                  onTap: () {
                    // Navigasi ke BookDetailPage
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookDetailPage(storyId: storyId),
                      ),
                    ).then((_) {
                      _loadFavorites();
                    });
                  },
                  onDelete: () =>
                      _removeFavorite(storyId), // ⬅️ Panggil fungsi async
                );
              },
            ),
    );
  }
}

// Widget untuk setiap item favorit dalam bentuk List Tile
class FavoriteBookTile extends StatelessWidget {
  final String storyId;
  final String title;
  final String coverUrl;
  final String authorName;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const FavoriteBookTile({
    required this.storyId,
    required this.title,
    required this.coverUrl,
    required this.authorName,
    required this.onTap,
    required this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(10),

        // Cover Buku
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            coverUrl, // Menggunakan Image.network untuk URL Firestore
            width: 60,
            height: 90,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 60,
              height: 90,
              color: Colors.grey[300],
              child: const Center(child: Icon(Icons.book, size: 30)),
            ),
          ),
        ),

        // Judul dan Penulis
        title: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            "Oleh: $authorName",
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),

        // Tombol Hapus Favorit
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
