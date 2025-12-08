import 'package:flutter/material.dart';
import 'package:bookku_fix/models/chapter.dart';
import 'package:bookku_fix/services/firestore_service.dart';
// Mengarahkan ke halaman editor saat bab diklik
import 'package:bookku_fix/tulis_cerita/tulis_cerita.dart';

class EditBabPage extends StatefulWidget {
  final String storyId;
  final String storyTitle;

  const EditBabPage({
    super.key,
    required this.storyId,
    required this.storyTitle,
  });

  @override
  State<EditBabPage> createState() => _EditBabPageState();
}

class _EditBabPageState extends State<EditBabPage> {
  final FirestoreService _firestoreService = FirestoreService();

  // Dialog untuk menambah bab baru (Hanya Judul)
  void showAddChapterDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Tambah Bab Baru"),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: "Judul Bab",
              hintText: "Contoh: Bab 1 - Pertemuan",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              onPressed: () async {
                String title = controller.text.trim();
                if (title.isEmpty) return;

                Navigator.pop(context);

                try {
                  // Membuat bab baru dengan konten kosong dan status draft
                  final newChapter = Chapter(
                    storyId: widget.storyId,
                    title: title,
                    content: "", // Konten awal kosong
                    isPublished: false, // Default draft
                  );

                  await _firestoreService.addChapter(newChapter);

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Bab berhasil ditambahkan")),
                    );
                  }
                } catch (e) {
                  debugPrint("Error: $e");
                }
              },
              child: const Text("Tambah"),
            ),
          ],
        );
      },
    );
  }

  // Bottom Sheet untuk opsi cepat (Hapus / Ubah Judul)
  void openOptions(Chapter chapter) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text("Edit Isi Cerita"),
              onTap: () {
                Navigator.pop(context);
                // Langsung masuk ke halaman editor
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TulisCeritaPage(chapter: chapter),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text(
                "Hapus Bab",
                style: TextStyle(color: Colors.red),
              ),
              onTap: () async {
                Navigator.pop(context);
                _confirmDelete(chapter);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(Chapter chapter) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Hapus Bab?"),
        content: Text("Bab '${chapter.title}' akan dihapus permanen."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal")),
          TextButton(
            onPressed: () async {
              await _firestoreService.deleteChapter(
                widget.storyId,
                chapter.id!,
              );
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text("Bab dihapus")));
              }
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.storyTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: "Tambah Bab",
            onPressed: showAddChapterDialog,
          ),
        ],
      ),
      body: StreamBuilder<List<Chapter>>(
        stream: _firestoreService.getChapters(widget.storyId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final chapters = snapshot.data ?? [];
          if (chapters.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.library_books, size: 60, color: Colors.grey),
                  const SizedBox(height: 10),
                  const Text("Belum ada bab.",
                      style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: showAddChapterDialog,
                    child: const Text("Tambah Bab Pertama"),
                  )
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: chapters.length,
            padding: const EdgeInsets.all(10),
            itemBuilder: (_, i) {
              final chapter = chapters[i];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        chapter.isPublished ? Colors.green : Colors.orange,
                    child: Text(
                      "${i + 1}",
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(
                    chapter.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    chapter.isPublished
                        ? "Terpublikasi"
                        : "Draft (Belum Publish)",
                    style: TextStyle(
                      color: chapter.isPublished ? Colors.green : Colors.orange,
                      fontSize: 12,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () => openOptions(chapter),
                  ),
                  // Klik item langsung ke editor
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TulisCeritaPage(chapter: chapter),
                    ),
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
