import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bookku_fix/screens/book_detail_page.dart';
import 'package:bookku_fix/screens/search_page.dart';
import 'package:bookku_fix/screens/genre_page.dart';
import 'package:bookku_fix/utils/favorite_manager.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<String> allGenres = [
    "Semua Genre",
    "Romance",
    "Comedy",
    "Fantasy",
    "Adventure",
    "Sad",
    "Action",
    "Thriller",
    "Horror"
  ];

  late Future<List<Map<String, dynamic>>> _recommendationFuture;

  @override
  void initState() {
    super.initState();
    _recommendationFuture = _fetchPersonalizedStories();
  }

  // --- LOGIKA REKOMENDASI CERDAS (Revisi: Ongoing Favorit + Genre Similar) ---
  Future<List<Map<String, dynamic>>> _fetchPersonalizedStories() async {
    final firestore = FirebaseFirestore.instance;

    // 1. Load data favorit user terbaru
    await FavoriteManager.loadCache();
    final favoriteList = FavoriteManager.getFavorites();

    // 2. Profiling: Analisis Genre yang disukai
    Map<String, int> genreFrequency = {};
    Set<String> favoritedStoryIds = {};

    if (favoriteList.isNotEmpty) {
      for (var fav in favoriteList) {
        favoritedStoryIds.add(fav['storyId']); 
        
        try {
          // Ambil detail genre dari buku yang difavoritkan
          final doc = await firestore.collection('stories').doc(fav['storyId']).get();
          if (doc.exists) {
            final List<dynamic> g = doc.data()?['genres'] ?? [];
            for (var genre in g) {
              String genreName = genre.toString();
              // Semakin sering genre muncul, semakin tinggi bobotnya
              genreFrequency[genreName] = (genreFrequency[genreName] ?? 0) + 1;
            }
          }
        } catch (e) {
          debugPrint("Error analyzing favorite: $e");
        }
      }
    }

    // 3. Ambil Kandidat Cerita (Pool of Stories)
    final snapshot = await firestore
        .collection('stories')
        .orderBy('updatedAt', descending: true)
        .limit(100)
        .get();

    List<Map<String, dynamic>> scoredStories = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final status = data["status"] ?? "draft";
      final storyId = doc.id;

      // Filter dasar: Jangan tampilkan draft
      if (status == 'draft') continue;

      List<String> storyGenres = List<String>.from(data['genres'] ?? []);
      bool isFavorite = favoritedStoryIds.contains(storyId);
      int score = 0;

      // --- ALGORITMA SKORING REVISI ---
      
      if (isFavorite) {
        // KASUS A: Buku ini sudah ada di Favorit
        if (status == 'ongoing') {
          // Jika masih ONGOING, beri skor SUPER TINGGI agar muncul di awal
          // Ini menjawab request: "munculkan juga buku A jika status nya masih ongoing"
          score = 500; 
        } else {
          // Jika sudah END (Tamat) dan sudah difavoritkan, kita skip saja
          // supaya slot rekomendasi dipakai untuk buku baru atau ongoing lainnya.
          continue; 
        }
      } else {
        // KASUS B: Buku Baru (Belum difavoritkan)
        // Hitung skor berdasarkan kecocokan genre
        if (genreFrequency.isEmpty) {
          // Jika user belum punya favorit sama sekali, beri skor netral
          score = 1; 
        } else {
          for (var genre in storyGenres) {
            if (genreFrequency.containsKey(genre)) {
              // Poin: Bobot frekuensi genre * 10
              score += (genreFrequency[genre]! * 10);
            }
          }
        }
        
        // Bonus kecil jika status ongoing (mendorong konten aktif tapi di bawah favorit user)
        if (status == 'ongoing') score += 5;
      }

      // Hanya masukkan ke list jika memiliki skor > 0 (artinya relevan)
      if (score > 0) {
        scoredStories.add({
          "storyId": storyId,
          "title": data["title"] ?? "Untitled",
          "coverUrl": data["coverUrl"] ?? "https://placehold.co/120x160",
          "description": data["description"] ?? "No description.",
          "status": status,
          "genres": storyGenres,
          "score": score,        
          "updatedAt": data['updatedAt'],
        });
      }
    }

    // 4. Pengurutan (Sorting)
    scoredStories.sort((a, b) {
      // Prioritas 1: Skor Tertinggi
      // (Buku Favorit Ongoing -> Buku Genre Cocok -> Buku Random)
      int scoreCompare = b["score"].compareTo(a["score"]);
      if (scoreCompare != 0) return scoreCompare;

      // Prioritas 2: Update Terbaru
      Timestamp tA = a['updatedAt'] is Timestamp ? a['updatedAt'] : Timestamp.now();
      Timestamp tB = b['updatedAt'] is Timestamp ? b['updatedAt'] : Timestamp.now();
      return tB.compareTo(tA);
    });

    return scoredStories;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _recommendationFuture = _fetchPersonalizedStories();
            });
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SEARCH BAR
                  TextField(
                    textInputAction: TextInputAction.search,
                    onSubmitted: (query) {
                      if (query.trim().isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SearchPage(query: query),
                          ),
                        );
                      }
                    },
                    decoration: InputDecoration(
                      hintText: "Cari judul, penulis, atau genre...",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 0, horizontal: 20),
                    ),
                  ),

                  const SizedBox(height: 25),
                  GenreSection(allGenres: allGenres),
                  const SizedBox(height: 25),

                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _recommendationFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 200,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(child: Text("Error: ${snapshot.error}"));
                      }

                      final stories = snapshot.data ?? [];
                      if (stories.isEmpty) {
                        return const SizedBox(
                          height: 100,
                          child: Center(child: Text("Belum ada cerita yang tersedia.")),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // BAGIAN 1: Top Picks (Campuran Favorit Ongoing & Rekomendasi Genre)
                          horizontalSection(
                            "Rekomendasi & Favorit Kamu",
                            stories
                                .take(5)
                                .map((s) => BookCoverCard(
                                      storyId: s["storyId"],
                                      image: s["coverUrl"],
                                    ))
                                .toList(),
                          ),
                          
                          // BAGIAN 2: Sisanya
                          if (stories.length > 5)
                            horizontalSection(
                              "Mungkin Kamu Suka",
                              stories
                                  .skip(5)
                                  .map((s) => BookFullCard(
                                        storyId: s["storyId"],
                                        image: s["coverUrl"],
                                        title: s["title"],
                                        status: s["status"],
                                        sinopsis: s["description"],
                                        genres: s["genres"],
                                      ))
                                  .toList(),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ================= WIDGETS PENDUKUNG =================

Widget horizontalSection(String title, List<Widget> items) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 20),
      Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(children: items),
      ),
    ],
  );
}

class GenreSection extends StatelessWidget {
  final List<String> allGenres;
  const GenreSection({required this.allGenres, super.key});

  @override
  Widget build(BuildContext context) {
    final List<String> visibleGenres = allGenres.take(3).toList();
    final List<String> dropdownGenres = allGenres.skip(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Semua Genre",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              ...visibleGenres.map(
                (g) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GenrePill(
                    text: g,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => GenrePage(genre: g)),
                      );
                    },
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (_) => GenreDropdownSheet(genres: dropdownGenres),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade500),
                  ),
                  child: const Icon(Icons.keyboard_arrow_down),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class GenrePill extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const GenrePill({required this.text, this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.black87),
        ),
        child: Text(text),
      ),
    );
  }
}

class GenreDropdownSheet extends StatelessWidget {
  final List<String> genres;
  const GenreDropdownSheet({required this.genres, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: 400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Pilih Genre",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Container(
            height: 3,
            color: Colors.blue,
            margin: const EdgeInsets.only(bottom: 20),
          ),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              childAspectRatio: 2.5,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: genres.map((g) {
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => GenrePage(genre: g)),
                    );
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black54),
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      g,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class BookCoverCard extends StatelessWidget {
  final String image;
  final String storyId;
  const BookCoverCard({required this.image, required this.storyId, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BookDetailPage(storyId: storyId)),
        );
      },
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            image,
            fit: BoxFit.cover,
            height: 160,
            errorBuilder: (context, error, stackTrace) => Container(
              height: 160,
              color: Colors.grey[300],
              child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
            ),
          ),
        ),
      ),
    );
  }
}

class BookFullCard extends StatelessWidget {
  final String image;
  final String title;
  final String status;
  final String sinopsis;
  final String storyId;
  final List<String> genres;

  const BookFullCard({
    required this.image,
    required this.title,
    required this.status,
    required this.sinopsis,
    required this.storyId,
    required this.genres,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BookDetailPage(storyId: storyId)),
        );
      },
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(10),
        margin: const EdgeInsets.only(right: 12, bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              blurRadius: 4,
              offset: Offset(0, 2),
              color: Colors.black12,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                image,
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 120,
                  color: Colors.grey[300],
                  child: const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),

            // --- TAMPILAN GENRE MINI ---
            if (genres.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Wrap(
                  spacing: 4,
                  children: genres
                      .take(2)
                      .map((g) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(g,
                                style: TextStyle(
                                    fontSize: 9, 
                                    color: Colors.blue.shade800,
                                    fontWeight: FontWeight.w500)),
                          ))
                      .toList(),
                ),
              ),

            const SizedBox(height: 6),
            Text(
              status.toUpperCase(),
              style: TextStyle(
                  fontSize: 10,
                  color: status == 'end' ? Colors.purple : Colors.green[700],
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              sinopsis,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}