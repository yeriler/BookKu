import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'package:bookku_fix/models/story.dart';
import 'package:bookku_fix/tulis_cerita/cerita_saya_detail.dart';

class CeritaSayaPage extends StatelessWidget {
  const CeritaSayaPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Ambil ID User yang sedang login
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text("Silakan login terlebih dahulu.")),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Karya Saya",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      // PERBAIKAN: HAPUS orderBy('updatedAt') AGAR TIDAK ERROR INDEX
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('stories')
            .where('authorId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            // Tampilkan pesan error yang lebih bersahabat
            return Center(child: Text("Gagal memuat cerita."));
          }

          // Ambil dokumen
          var docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.library_books, size: 60, color: Colors.grey),
                  SizedBox(height: 10),
                  Text("Anda belum menulis cerita apapun."),
                ],
              ),
            );
          }

          // PERBAIKAN: SORTING MANUAL CLIENT-SIDE
          docs.sort((a, b) {
            final dataA = a.data() as Map<String, dynamic>;
            final dataB = b.data() as Map<String, dynamic>;
            // Bandingkan updatedAt, jika null gunakan createdAt, jika null return 0
            final tA = dataA['updatedAt'] ?? dataA['createdAt'];
            final tB = dataB['updatedAt'] ?? dataB['createdAt'];

            if (tA is Timestamp && tB is Timestamp) {
              return tB.compareTo(tA); // Descending (Terbaru diatas)
            }
            return 0;
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              // Konversi Dokumen ke Model Story
              final story = Story.fromSnapshot(docs[index]);

              // --- LOGIKA COVER BUKU (PRIORITAS URL -> LOKAL -> ASET) ---
              ImageProvider imageProvider;
              if (story.coverUrl.isNotEmpty &&
                  story.coverUrl.startsWith('http')) {
                imageProvider = NetworkImage(story.coverUrl);
              } else if (story.imagePath != null &&
                  story.imagePath!.isNotEmpty &&
                  File(story.imagePath!).existsSync()) {
                imageProvider = FileImage(File(story.imagePath!));
              } else {
                imageProvider = const AssetImage('assets/cover1.jpg');
              }

              // Warna Status
              Color statusColor = Colors.grey;
              Color statusBg = Colors.grey.shade200;

              if (story.status == 'ongoing') {
                statusColor = Colors.green;
                statusBg = Colors.green.shade50;
              } else if (story.status == 'end') {
                statusColor = Colors.purple;
                statusBg = Colors.purple.shade50;
              } else if (story.status == 'draft') {
                statusColor = Colors.orange;
                statusBg = Colors.orange.shade50;
              }

              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CeritaSayaDetailPage(story: story),
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      // TAMPILAN COVER
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 80,
                          height: 110,
                          color: Colors.grey[200],
                          child: Image(
                            image: imageProvider,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => const Icon(
                                Icons.broken_image,
                                color: Colors.grey),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // INFORMASI BUKU
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              story.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Badge Status
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                (story.status ?? "DRAFT").toUpperCase(),
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),

                            const SizedBox(height: 6),
                            Text(
                              story.description.isEmpty
                                  ? "Tidak ada deskripsi"
                                  : story.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: Colors.grey[600], fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.grey),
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
