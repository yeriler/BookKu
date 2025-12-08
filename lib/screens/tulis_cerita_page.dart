import 'package:flutter/material.dart';
// Pastikan path import ini sesuai dengan nama folder Anda (gunakan underscore)
import 'package:bookku_fix/tulis_cerita/edit_cerita_baru.dart';
import 'package:bookku_fix/tulis_cerita/draft_page.dart';

class TulisCeritaPage extends StatefulWidget {
  const TulisCeritaPage({super.key});

  @override
  State<TulisCeritaPage> createState() => _TulisCeritaPageState();
}

class _TulisCeritaPageState extends State<TulisCeritaPage> {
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
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const EditCeritaBaru(
                    title: "",
                    description: "",
                    coverFile: null,
                    coverBytes: null,
                  ),
                ),
              ).then((_) {
                // Refresh halaman saat kembali (jika diperlukan update UI)
                if (mounted) setState(() {});
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: const [
                  Icon(Icons.post_add, size: 28, color: Colors.black),
                  SizedBox(width: 14),
                  Text(
                    "Edit Cerita Baru",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1, color: Colors.black26),

          /// === MENU 2: Draft (List Cerita) ===
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DraftPage()),
              ).then((_) {
                // Refresh halaman jika user melakukan perubahan di Draft dan kembali
                if (mounted) setState(() {});
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: const [
                  Icon(Icons.insert_drive_file, size: 26, color: Colors.black),
                  SizedBox(width: 14),
                  Text(
                    "Draft",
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
