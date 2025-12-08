import 'package:flutter/material.dart';

// FIX: Menggunakan relative imports yang benar (sesuaikan dengan lokasi file Anda)
// Asumsi EditCeritaBaru dan DraftPage ada di folder screens/tulis_cerita/ atau screens/
import 'edit_cerita_baru.dart';
import 'draft_page.dart';

class TulisCeritaPage extends StatefulWidget {
  const TulisCeritaPage({super.key});

  @override
  State<TulisCeritaPage> createState() => _TulisCeritaPageState();
}

class _TulisCeritaPageState extends State<TulisCeritaPage> {
  // Fungsi untuk navigasi dan refresh
  void _navigateToPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) {
      // Refresh halaman saat kembali (jika diperlukan update UI)
      if (mounted) {
        setState(() {});
      }
    });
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
        title: const Text(
          "Tulis Cerita",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),

      body: Column(
        children: [
          const SizedBox(height: 8),

          /// === MENU 1: Edit Cerita Baru ===
          GestureDetector(
            onTap: () {
              _navigateToPage(
                const EditCeritaBaru(
                  // StoryId null karena ini cerita baru
                  storyId: null,
                  title: "",
                  description: "",
                  coverFile: null,
                  coverBytes: null,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: const [
                  Icon(Icons.post_add, size: 28, color: Colors.black),
                  SizedBox(width: 14),
                  Text(
                    "Buat Cerita Baru",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1, color: Colors.black26),

          /// === MENU 2: Draft (List Cerita) ===
          GestureDetector(
            onTap: () => _navigateToPage(const DraftPage()),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: const [
                  Icon(Icons.insert_drive_file, size: 26, color: Colors.black),
                  SizedBox(width: 14),
                  Text(
                    "Draft Saya",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1, color: Colors.black26),
        ],
      ),
    );
  }
}
