import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bookku_fix/models/story.dart';
import 'package:bookku_fix/tulis_cerita/cerita_saya_detail.dart';

class MyStoriesListPage extends StatelessWidget {
  final String userId;

  const MyStoriesListPage({required this.userId, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: const Text(
          "Koleksi Cerita Saya",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('stories')
            .where('authorId', isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          var docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.library_books_outlined,
                      size: 60, color: Colors.grey[300]),
                  const SizedBox(height: 12),
                  Text(
                    "Belum ada cerita.",
                    style: TextStyle(color: Colors.grey[400], fontSize: 14),
                  ),
                ],
              ),
            );
          }

          // Sorting: Terbaru paling atas
          docs.sort((a, b) {
            final dataA = a.data() as Map<String, dynamic>;
            final dataB = b.data() as Map<String, dynamic>;
            final tA = dataA['updatedAt'] ?? dataA['createdAt'];
            final tB = dataB['updatedAt'] ?? dataB['createdAt'];
            if (tA is Timestamp && tB is Timestamp) {
              return tB.compareTo(tA);
            }
            return 0;
          });

          return GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, // Tiga kolom (Buku Kecil)
              childAspectRatio: 0.72, // RASIO LEBIH PENDEK (Agar tidak terlalu tinggi)
              crossAxisSpacing: 14,
              mainAxisSpacing: 24,
            ),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final story = Story.fromSnapshot(docs[index]);

              // Logic Gambar Cover
              ImageProvider imgProv;
              if (story.coverUrl.isNotEmpty &&
                  story.coverUrl.startsWith('http')) {
                imgProv = NetworkImage(story.coverUrl);
              } else if (story.imagePath != null &&
                  File(story.imagePath!).existsSync()) {
                imgProv = FileImage(File(story.imagePath!));
              } else {
                imgProv = const AssetImage('assets/cover1.jpg');
              }

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CeritaSayaDetailPage(story: story),
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- COVER BUKU (Tanpa Background Putih) ---
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 4,
                              offset: const Offset(1, 2),
                            )
                          ],
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image(
                                image: imgProv,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.broken_image,
                                      size: 20, color: Colors.grey),
                                ),
                              ),
                            ),
                            // Badge Status Kecil di Pojok
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color: story.status == 'draft'
                                      ? Colors.black.withOpacity(0.7)
                                      : Colors.green.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  (story.status ?? "ON").toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 7,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // --- JUDUL BUKU (Minimalis) ---
                    Text(
                      story.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 11, // Font kecil agar estetik
                        height: 1.2,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}