import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bookku_fix/screens/book_reader_page.dart';
import 'package:bookku_fix/utils/favorite_manager.dart';
import 'package:bookku_fix/utils/history_manager.dart'; // Import History

class BookDetailPage extends StatefulWidget {
  final String storyId;
  const BookDetailPage({required this.storyId, super.key});

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  Map<String, dynamic>? _storyData;
  List<Map<String, dynamic>> _chapters = [];
  Set<String> _readChapterIds = {}; // Menyimpan ID bab yang sudah dibaca
  
  bool _isLoading = true;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _fetchBookDetails();
    // Catat bahwa user mengunjungi halaman ini
    HistoryManager.recordBookVisit(widget.storyId);
  }

  Future<void> _fetchBookDetails() async {
    try {
      // 1. Ambil Data Cerita
      final doc = await _firestore.collection('stories').doc(widget.storyId).get();
      
      // 2. Ambil Daftar Bab
      final chaptersSnapshot = await _firestore
          .collection('stories')
          .doc(widget.storyId)
          .collection('chapters')
          .orderBy('createdAt', descending: false) // Urutkan dari bab 1
          .get();

      // 3. Ambil Status Baca User (History)
      final readHistory = await HistoryManager.getReadChapters(widget.storyId);

      // 4. Cek Favorit
      await FavoriteManager.loadCache();
      bool fav = FavoriteManager.isFavorite(widget.storyId);

      if (mounted) {
        setState(() {
          _storyData = doc.data();
          _chapters = chaptersSnapshot.docs.map((d) {
             return {
               "id": d.id,
               "title": d.data()['title'] ?? "Bab Tanpa Judul",
               "createdAt": d.data()['createdAt'], 
             };
          }).toList();
          
          // Sorting manual jaga-jaga jika createdAt null
          _chapters.sort((a, b) {
            final tA = a['createdAt'];
            final tB = b['createdAt'];
            if (tA == null) return -1;
            if (tB == null) return 1;
            if (tA is Timestamp && tB is Timestamp) return tA.compareTo(tB);
            return 0;
          });

          _readChapterIds = readHistory;
          _isFavorite = fav;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading detail: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _toggleFavorite() async {
    if (_storyData == null) return;
    
    await FavoriteManager.toggleFavorite(
      storyId: widget.storyId,
      storyMetadata: {
        "title": _storyData!['title'],
        "coverUrl": _storyData!['coverUrl'],
      },
    );

    setState(() {
      _isFavorite = !_isFavorite;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isFavorite
            ? "Ditambahkan ke Favorit"
            : "Dihapus dari Favorit"),
        duration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_storyData == null) {
      return const Scaffold(
        body: Center(child: Text("Buku tidak ditemukan")),
      );
    }

    final title = _storyData!['title'] ?? 'Tanpa Judul';
    final coverUrl = _storyData!['coverUrl'] ?? 'https://placehold.co/150x200';
    final description = _storyData!['description'] ?? 'Tidak ada deskripsi.';
    final author = _storyData!['authorName'] ?? 'Penulis Misterius';
    final List<dynamic> genres = _storyData!['genres'] ?? [];

    // Hitung Progress
    int totalChapters = _chapters.length;
    int readCount = _readChapterIds.length;
    bool isCompleted = readCount > 0 && readCount == totalChapters;
    bool hasStarted = readCount > 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // APP BAR & COVER
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Background Image Blur
                  Image.network(
                    coverUrl,
                    fit: BoxFit.cover,
                    color: Colors.white.withOpacity(0.9),
                    colorBlendMode: BlendMode.modulate,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.white.withOpacity(0.9), Colors.white],
                      ),
                    ),
                  ),
                  // Cover Image Asli
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        Container(
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(color: Colors.black26, blurRadius: 15, offset: Offset(0, 8))
                            ]
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              coverUrl,
                              width: 140,
                              height: 200,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22, 
                              fontWeight: FontWeight.bold,
                              color: Colors.black87
                            ),
                          ),
                        ),
                        Text(
                          "Oleh $author",
                          style: const TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // CONTENT
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // STATUS BAR ROW
                  Row(
                    children: [
                      // Indikator Status Baca (Baru Dilihat / Progress)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: hasStarted ? Colors.blue.shade50 : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: hasStarted ? Colors.blue.shade200 : Colors.orange.shade200
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              hasStarted ? Icons.auto_stories : Icons.visibility_outlined, 
                              size: 16, 
                              color: hasStarted ? Colors.blue : Colors.orange
                            ),
                            const SizedBox(width: 6),
                            Text(
                              hasStarted 
                                  ? (isCompleted ? "Selesai Dibaca" : "$readCount/$totalChapters Bab Dibaca") 
                                  : "Baru Dilihat", // Indikator jika belum baca
                              style: TextStyle(
                                fontSize: 12, 
                                fontWeight: FontWeight.bold,
                                color: hasStarted ? Colors.blue.shade800 : Colors.orange.shade800
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Tombol Favorit
                      IconButton(
                        onPressed: _toggleFavorite,
                        icon: Icon(
                          _isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: _isFavorite ? Colors.pink : Colors.grey,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),

                  // GENRE
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: genres.map((g) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(g.toString(), style: const TextStyle(fontSize: 12)),
                    )).toList(),
                  ),

                  const SizedBox(height: 25),
                  
                  const Text("Sinopsis", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
                  ),

                  const SizedBox(height: 30),
                  
                  // TOMBOL BACA MULAI
                  if (_chapters.isNotEmpty)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                         // Cari bab terakhir yang dibaca, atau mulai dari 0
                         // Logic sederhana: Mulai dari bab pertama yang BELUM dibaca
                         int targetIndex = 0;
                         for(int i=0; i<_chapters.length; i++) {
                           if(!_readChapterIds.contains(_chapters[i]['id'])) {
                             targetIndex = i;
                             break;
                           }
                         }

                         Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BookReaderPage(
                              storyId: widget.storyId,
                              chapterId: _chapters[targetIndex]['id'],
                              chapterIndex: targetIndex,
                            ),
                          ),
                        ).then((_) => _fetchBookDetails()); // Refresh saat kembali
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.menu_book, color: Colors.white),
                      label: Text(
                        hasStarted ? "Lanjutkan Membaca" : "Mulai Membaca",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                  const Divider(),
                  const SizedBox(height: 10),

                  // DAFTAR BAB (Dengan Indikator Hijau)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Daftar Bab ($totalChapters)", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (readCount > 0)
                      Text("$readCount selesai", style: TextStyle(fontSize: 12, color: Colors.green[700], fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          // LIST BAB
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final chapter = _chapters[index];
                final bool isRead = _readChapterIds.contains(chapter['id']);

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  leading: CircleAvatar(
                    radius: 14,
                    // INDIKATOR HIJAU DISINI
                    backgroundColor: isRead ? Colors.green.shade100 : Colors.grey.shade200,
                    child: Icon(
                      isRead ? Icons.check : Icons.lock_open,
                      size: 14,
                      color: isRead ? Colors.green : Colors.grey,
                    ),
                  ),
                  title: Text(
                    "${index + 1}. ${chapter['title']}",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isRead ? FontWeight.normal : FontWeight.w500,
                      color: isRead ? Colors.black54 : Colors.black87,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookReaderPage(
                          storyId: widget.storyId,
                          chapterId: chapter['id'],
                          chapterIndex: index,
                        ),
                      ),
                    ).then((_) => _fetchBookDetails()); // Refresh status saat kembali
                  },
                );
              },
              childCount: _chapters.length,
            ),
          ),
          
          const SliverToBoxAdapter(child: SizedBox(height: 50)),
        ],
      ),
    );
  }
}