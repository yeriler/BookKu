import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

// Imports project
import 'package:bookku_fix/models/story.dart';
import 'package:bookku_fix/models/chapter.dart';
import 'package:bookku_fix/services/firestore_service.dart';
import 'package:bookku_fix/screens/book_reader_page.dart';
// Import EditBabPage untuk navigasi menu
import 'package:bookku_fix/tulis_cerita/edit_bab_page.dart';

class CeritaSayaDetailPage extends StatefulWidget {
  final Story story;
  const CeritaSayaDetailPage({super.key, required this.story});

  @override
  State<CeritaSayaDetailPage> createState() => _CeritaSayaDetailPageState();
}

class _CeritaSayaDetailPageState extends State<CeritaSayaDetailPage> {
  final FirestoreService _firestore = FirestoreService();

  // --- LOGIKA BACA SEKARANG ---
  Future<void> _readFirstChapter() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('stories')
          .doc(widget.story.id)
          .collection('chapters')
          .orderBy('createdAt', descending: false)
          .limit(1)
          .get();

      if (mounted) Navigator.pop(context);

      if (snapshot.docs.isNotEmpty) {
        final firstChapterId = snapshot.docs.first.id;
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookReaderPage(
                storyId: widget.story.id!,
                chapterId: firstChapterId,
                chapterIndex: 0,
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Belum ada bab untuk dibaca.")),
          );
        }
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      debugPrint("Error reading chapter: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Terjadi kesalahan saat membuka bab.")),
        );
      }
    }
  }

  // --- LOGIKA EDIT DATA ---
  void _editField(String title, String initialValue, Function(String) onSave) {
    TextEditingController c = TextEditingController(text: initialValue);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Edit $title"),
        content: TextField(
          controller: c,
          maxLines: title == "Sinopsis" ? 8 : 1,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () {
              onSave(c.text);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _updateCover() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img == null) return;

    await _firestore.updateStoryField(widget.story.id!, {
      'imagePath': img.path,
    });
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Hapus Cerita?"),
        content: const Text("Tindakan ini tidak dapat dibatalkan."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal")),
          TextButton(
            onPressed: () async {
              await _firestore.deleteStory(widget.story.id!);
              if (mounted) {
                Navigator.pop(context);
                Navigator.pop(context);
              }
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // --- MENU EDIT LENGKAP ---
  // Diupdate menerima parameter currentStatus
  void _showEditOptions(
      String currentTitle, String currentDesc, String currentStatus) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Agar muat jika menunya panjang
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Menu Edit",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),

            // === MENU 1: KELOLA BAB ===
            ListTile(
              leading: const Icon(Icons.library_books, color: Colors.blue),
              title: const Text("Kelola Bab & Isi Cerita",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.blue)),
              subtitle: const Text("Tambah, edit isi, atau hapus bab"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditBabPage(
                      storyId: widget.story.id!,
                      storyTitle: currentTitle,
                    ),
                  ),
                );
              },
            ),
            const Divider(),

            // === MENU 2: STATUS END / ONGOING (BARU) ===
            ListTile(
              leading: Icon(
                currentStatus == 'end' ? Icons.history_edu : Icons.check_circle,
                color: Colors.purple,
              ),
              title: Text(
                currentStatus == 'end'
                    ? "Lanjutkan Cerita (Ongoing)"
                    : "Tandai Tamat (End)",
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.purple),
              ),
              subtitle: Text(currentStatus == 'end'
                  ? "Ubah status kembali menjadi Ongoing"
                  : "Ubah status menjadi End (Tamat)"),
              onTap: () async {
                Navigator.pop(context);
                // Toggle Status
                String newStatus = currentStatus == 'end' ? 'ongoing' : 'end';

                await _firestore.updateStoryStatus(widget.story.id!, newStatus);

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          "Status berhasil diubah menjadi ${newStatus.toUpperCase()}"),
                      backgroundColor: Colors.purple,
                    ),
                  );
                }
              },
            ),
            const Divider(),

            // === MENU EDIT METADATA ===
            ListTile(
              leading: const Icon(Icons.title),
              title: const Text("Ubah Judul"),
              onTap: () {
                Navigator.pop(context);
                _editField(
                    "Judul",
                    currentTitle,
                    (val) => _firestore
                        .updateStoryField(widget.story.id!, {'title': val}));
              },
            ),
            ListTile(
              leading: const Icon(Icons.description),
              title: const Text("Ubah Sinopsis"),
              onTap: () {
                Navigator.pop(context);
                _editField(
                    "Sinopsis",
                    currentDesc,
                    (val) => _firestore.updateStoryField(
                        widget.story.id!, {'description': val}));
              },
            ),
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text("Ganti Cover"),
              onTap: () {
                Navigator.pop(context);
                _updateCover();
              },
            ),
            const Divider(),

            // === MENU PINDAH KE DRAFT ===
            ListTile(
              leading: const Icon(Icons.archive, color: Colors.orange),
              title: const Text("Pindahkan ke Draft",
                  style: TextStyle(
                      color: Colors.orange, fontWeight: FontWeight.bold)),
              subtitle: const Text("Sembunyikan cerita dari publik"),
              onTap: () async {
                Navigator.pop(context);
                await _firestore.updateStoryStatus(widget.story.id!, 'draft');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Buku berhasil dipindahkan ke Draft!")),
                  );
                  Navigator.pop(context); // Kembali ke halaman list
                }
              },
            ),

            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text("Hapus Cerita",
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('stories')
            .doc(widget.story.id)
            .snapshots(),
        builder: (context, snapshot) {
          // Data default
          String title = widget.story.title;
          String description = widget.story.description;
          String status = widget.story.status ?? 'ongoing';
          String? imagePath = widget.story.imagePath;
          String coverUrl = widget.story.coverUrl;
          List<String> genres = widget.story.genres;

          // Update Data Realtime
          if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            title = data['title'] ?? title;
            description = data['description'] ?? description;
            status = data['status'] ?? status;
            imagePath = data['imagePath'];
            coverUrl = data['coverUrl'] ?? coverUrl;
            if (data['genres'] != null) {
              genres = List<String>.from(data['genres']);
            }
          }

          // Logic Warna & Teks Status
          Color statusColor;
          Color statusBgColor;

          if (status == 'draft') {
            statusColor = Colors.orange[800]!;
            statusBgColor = Colors.orange.shade100;
          } else if (status == 'end') {
            statusColor = Colors.purple[800]!; // Warna Ungu untuk End
            statusBgColor = Colors.purple.shade100;
          } else {
            statusColor = Colors.green[800]!;
            statusBgColor = Colors.green.shade100;
          }

          ImageProvider imageProvider;
          if (coverUrl.isNotEmpty && coverUrl.startsWith('http')) {
            imageProvider = NetworkImage(coverUrl);
          } else if (imagePath != null &&
              imagePath.isNotEmpty &&
              File(imagePath).existsSync()) {
            imageProvider = FileImage(File(imagePath));
          } else {
            imageProvider = const AssetImage('assets/cover1.jpg');
          }

          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.more_vert, color: Colors.black),
                  // PASSING STATUS KE FUNGSI EDIT MENU
                  onPressed: () => _showEditOptions(title, description, status),
                )
              ],
            ),
            body: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Center(
                        child: Container(
                          height: 220,
                          width: 150,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              ),
                            ],
                            image: DecorationImage(
                              image: imageProvider,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // TAMPILAN CHIP STATUS YANG DINAMIS
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusBgColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),
                      const SizedBox(height: 20),
                      StreamBuilder<List<Chapter>>(
                          stream: _firestore.getChapters(widget.story.id!),
                          builder: (context, snapshot) {
                            final chaptersCount = snapshot.data?.length ?? 0;
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildStatItem(
                                    Icons.remove_red_eye_outlined, "0 dibaca"),
                                _buildStatDivider(),
                                _buildStatItem(
                                    Icons.list, "$chaptersCount Bab"),
                                _buildStatDivider(),
                                _buildStatItem(Icons.access_time, "N/A"),
                              ],
                            );
                          }),
                      const SizedBox(height: 30),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Sinopsis",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description.isEmpty
                            ? "Belum ada deskripsi."
                            : description,
                        textAlign: TextAlign.justify,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (genres.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: genres.map((genre) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: Text(
                                genre,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[600]),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: Container(
                    height: 70,
                    decoration: BoxDecoration(
                      color: const Color(0xFF555555),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _readFirstChapter,
                            child: const Text(
                              "BACA SEKARANG",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        Container(width: 1, height: 30, color: Colors.white24),
                        InkWell(
                          // PASSING STATUS KE FUNGSI EDIT MENU
                          onTap: () =>
                              _showEditOptions(title, description, status),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 30),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.edit_note, color: Colors.white),
                                Text(
                                  "Edit",
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 12),
                                )
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        });
  }

  Widget _buildStatItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.black87),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Container(width: 1, height: 12, color: Colors.grey),
    );
  }
}
