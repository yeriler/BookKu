import 'package:flutter/material.dart';
import 'package:bookku_fix/models/chapter.dart';
import 'package:bookku_fix/services/firestore_service.dart';

class TulisCeritaPage extends StatefulWidget {
  final Chapter chapter;

  const TulisCeritaPage({super.key, required this.chapter});

  @override
  State<TulisCeritaPage> createState() => _TulisCeritaPageState();
}

class _TulisCeritaPageState extends State<TulisCeritaPage> {
  late TextEditingController _controller;
  bool _isSaving = false;

  // Variable state untuk status publish
  late bool _isPublished;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.chapter.content);
    // Load status publish dari data chapter yang ada
    _isPublished = widget.chapter.isPublished;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // --- FUNGSI SIMPAN KE FIRESTORE ---
  Future<void> saveContent() async {
    setState(() {
      _isSaving = true;
    });

    // Membuat objek chapter baru dengan data terupdate
    final updatedChapter = Chapter(
      id: widget.chapter.id,
      storyId: widget.chapter.storyId,
      title: widget.chapter.title,
      content: _controller.text,
      isPublished: _isPublished, // Simpan status publish terbaru
    );

    try {
      // Update konten bab
      await FirestoreService().updateChapter(updatedChapter);

      // Update status publish secara eksplisit (untuk memastikan)
      await FirestoreService().updateChapterPublishStatus(
          widget.chapter.storyId, widget.chapter.id!, _isPublished);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isPublished
              ? "Bab berhasil disimpan & DIPUBLIKASIKAN"
              : "Bab berhasil disimpan sebagai DRAFT"),
          backgroundColor: _isPublished ? Colors.green : Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal menyimpan: $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Bisa tambahkan dialog konfirmasi save jika ingin
            Navigator.pop(context);
          },
        ),
        title: Column(
          children: [
            Text(widget.chapter.title,
                style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            Text(
              _isPublished ? "(Terpublikasi)" : "(Draft)",
              style: TextStyle(
                  fontSize: 12,
                  color: _isPublished ? Colors.green : Colors.orange),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              onPressed: _isSaving ? null : saveContent,
              child: _isSaving
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text("SIMPAN"),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // --- BAR OPSI PUBLISH ---
          Container(
            color: Colors.grey[100],
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Publikasikan Bab Ini?",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Switch(
                  value: _isPublished,
                  activeColor: Colors.green,
                  onChanged: (val) {
                    setState(() {
                      _isPublished = val;
                    });
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),

          // --- AREA MENULIS ---
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: TextField(
                controller: _controller,
                maxLines: null, // Unlimited lines agar scrollable
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  hintText:
                      "Mulai menulis ceritamu di sini...\n\nKetuk untuk mengetik.",
                  border: InputBorder.none,
                ),
                style: const TextStyle(
                    fontSize: 16, height: 1.6, color: Colors.black87),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
