import 'dart:io' as io;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Import Service dan Model
import 'package:bookku_fix/services/firestore_service.dart';
import 'package:bookku_fix/models/story.dart';

// Import Halaman Tujuan
import 'package:bookku_fix/tulis_cerita/cerita_saya_detail.dart';
import 'package:bookku_fix/tulis_cerita/edit_bab_page.dart'; // Untuk Edit Isi

class DraftPage extends StatefulWidget {
  const DraftPage({super.key});

  @override
  State<DraftPage> createState() => _DraftPageState();
}

class _DraftPageState extends State<DraftPage> {
  final String? uid = FirebaseAuth.instance.currentUser?.uid;
  final FirestoreService _firestoreService = FirestoreService();

  // Fungsi Konfirmasi Publish
  void _confirmPublish(String storyId, String storyTitle) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Publish Cerita?"),
        content:
            Text("Cerita '$storyTitle' akan ditampilkan ke publik (Ongoing)."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              Navigator.pop(context); // Tutup dialog

              // Panggil service untuk update status
              await _firestoreService.updateStoryStatus(storyId, 'ongoing');

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Cerita berhasil dipublish!"),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text("Publish", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (uid == null) {
      return const Scaffold(body: Center(child: Text("Silakan login.")));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Draft Saya",
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('stories')
            .where('authorId', isEqualTo: uid)
            .where('status', isEqualTo: 'draft')
            .orderBy('updatedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Terjadi kesalahan: ${snapshot.error}"));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.drive_file_rename_outline,
                      size: 60, color: Colors.grey),
                  SizedBox(height: 10),
                  Text(
                    "Tidak ada draft saat ini.",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final story = Story.fromSnapshot(docs[index]);

              // Logic Gambar Cover
              ImageProvider imageProvider;
              if (story.coverUrl.isNotEmpty &&
                  story.coverUrl.startsWith('http')) {
                imageProvider = NetworkImage(story.coverUrl);
              } else if (story.imagePath != null &&
                  story.imagePath!.isNotEmpty) {
                imageProvider = FileImage(io.File(story.imagePath!));
              } else {
                imageProvider = const AssetImage('assets/cover1.jpg');
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    )
                  ],
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    // BAGIAN ATAS: KLIK UNTUK LIHAT DETAIL
                    InkWell(
                      onTap: () {
                        // Navigasi ke Detail (Metadata)
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CeritaSayaDetailPage(story: story),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Cover Image
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: 60,
                                height: 90,
                                color: Colors.grey[200],
                                child: Image(
                                  image: imageProvider,
                                  fit: BoxFit.cover,
                                  errorBuilder: (ctx, err, stack) =>
                                      const Icon(Icons.broken_image),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Info Text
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
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    story.description.isEmpty
                                        ? "Tidak ada deskripsi"
                                        : story.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[600]),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      "DRAFT",
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Divider(height: 1),

                    // BAGIAN BAWAH: TOMBOL AKSI (EDIT ISI & PUBLISH)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // 1. TOMBOL EDIT ISI (BAB)
                          TextButton.icon(
                            onPressed: () {
                              // Navigasi Langsung ke EditBabPage
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EditBabPage(
                                    storyId: story.id!,
                                    storyTitle: story.title,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.edit_note,
                                size: 20, color: Colors.blue),
                            label: const Text("Edit Isi Cerita",
                                style: TextStyle(color: Colors.blue)),
                          ),

                          const SizedBox(width: 8),

                          // 2. TOMBOL PUBLISH
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            onPressed: () =>
                                _confirmPublish(story.id!, story.title),
                            icon: const Icon(Icons.publish,
                                size: 18, color: Colors.white),
                            label: const Text("Publish",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 13)),
                          ),
                        ],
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
