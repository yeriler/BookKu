import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bookku_fix/utils/favorite_manager.dart';
// JANGAN LUPA IMPORT INI (Sesuaikan path jika perlu)
import 'package:bookku_fix/utils/history_manager.dart'; 

class BookReaderPage extends StatefulWidget {
  final String storyId;
  final String chapterId;
  final int chapterIndex;

  const BookReaderPage({
    super.key,
    required this.storyId,
    required this.chapterId,
    required this.chapterIndex,
  });

  @override
  _BookReaderPageState createState() => _BookReaderPageState();
}

class _BookReaderPageState extends State<BookReaderPage> {
  late PageController _controller;
  int _currentChapterIndex = 0;

  List<Map<String, dynamic>> _allChapters = [];
  bool _isLoading = true;
  String _storyTitle = "";

  // Set untuk menyimpan ID bab yang sudah dibaca (untuk visual indikator)
  Set<String> _readChapterIds = {};

  @override
  void initState() {
    super.initState();
    _currentChapterIndex = widget.chapterIndex;
    _controller = PageController(initialPage: widget.chapterIndex);
    
    // Mulai inisialisasi
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _fetchAllChapters();
    // Setelah bab termuat, kita load history pembaca
    await _loadReadingHistory();
    // Tandai bab pertama yang dibuka user saat ini sebagai sudah dibaca
    _markCurrentAsRead(_currentChapterIndex);
  }

  // --- LOGIKA HISTORY ---
  Future<void> _loadReadingHistory() async {
    Set<String> history = await HistoryManager.getReadChapters(widget.storyId);
    if (mounted) {
      setState(() {
        _readChapterIds = history;
      });
    }
  }

  void _markCurrentAsRead(int index) {
    if (_allChapters.isEmpty || index >= _allChapters.length) return;
    
    final chapterId = _allChapters[index]['id'];
    
    // Update visual lokal dulu biar cepat
    if (!_readChapterIds.contains(chapterId)) {
      setState(() {
        _readChapterIds.add(chapterId);
      });
    }

    // Simpan ke Firestore di background
    HistoryManager.markChapterAsRead(widget.storyId, chapterId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _fetchAllChapters() async {
    try {
      final firestore = FirebaseFirestore.instance;

      // 1. Ambil Judul Cerita
      final storyDoc =
          await firestore.collection('stories').doc(widget.storyId).get();

      if (mounted) {
        setState(() {
          _storyTitle = storyDoc.data()?['title'] ?? "Membaca";
        });
      }

      // 2. Ambil Semua Bab
      final chaptersSnapshot = await firestore
          .collection('stories')
          .doc(widget.storyId)
          .collection('chapters')
          .get();

      final chapters = chaptersSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          "id": doc.id,
          "title": data['title'] ?? 'Bab Tanpa Judul',
          "content": data['content'] ?? '',
          "createdAt": data['createdAt'],
        };
      }).toList();

      // 3. Sorting Manual (Client-side)
      chapters.sort((a, b) {
        final tA = a['createdAt'];
        final tB = b['createdAt'];
        if (tA == null && tB == null) return 0;
        if (tA == null) return -1;
        if (tB == null) return 1;
        if (tA is Timestamp && tB is Timestamp) {
          return tA.compareTo(tB);
        }
        return 0;
      });

      if (mounted) {
        // 4. Sinkronisasi Index
        int newIndex = chapters.indexWhere((c) => c['id'] == widget.chapterId);
        if (newIndex == -1) newIndex = 0; 

        setState(() {
          _allChapters = chapters;
          _isLoading = false;
          _currentChapterIndex = newIndex;
        });

        if (_controller.hasClients && chapters.isNotEmpty) {
          _controller.jumpToPage(newIndex);
        }
      }
    } catch (e) {
      debugPrint("Error fetching chapters: $e");
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memuat bab: $e")),
        );
      }
    }
  }

  void _openChapterMenu() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return FractionallySizedBox(
          widthFactor: 0.85, 
          alignment: Alignment.centerRight,
          child: Container(
            height: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(blurRadius: 10, color: Colors.black12)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40), 
                const Text(
                  "Daftar Bab",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                   "Hijau = Sudah dibaca",
                   style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const Divider(),
                Expanded(
                  child: _allChapters.isEmpty
                      ? const Center(child: Text("Tidak ada bab"))
                      : ListView.builder(
                          itemCount: _allChapters.length,
                          itemBuilder: (context, index) {
                            final chapter = _allChapters[index];
                            final chapterId = chapter['id'];
                            
                            final bool isSelected = index == _currentChapterIndex;
                            // Cek apakah bab ini ada di list history
                            final bool isRead = _readChapterIds.contains(chapterId);

                            return ListTile(
                              leading: isRead 
                                  ? const Icon(Icons.check_circle, color: Colors.green, size: 20)
                                  : const Icon(Icons.circle_outlined, color: Colors.grey, size: 20),
                              title: Text(
                                "${index + 1}. ${chapter["title"]}",
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : (isRead ? FontWeight.normal : FontWeight.w500),
                                  color: isSelected 
                                      ? Colors.blue 
                                      : (isRead ? Colors.grey : Colors.black87),
                                ),
                              ),
                              tileColor: isSelected
                                  ? Colors.blue.withOpacity(0.1)
                                  : null,
                              onTap: () {
                                Navigator.pop(context);
                                if (_controller.hasClients) {
                                  _controller.jumpToPage(index);
                                }
                                setState(() => _currentChapterIndex = index);
                                // Tandai sebagai dibaca saat diklik manual
                                _markCurrentAsRead(index);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _calculateReadingTime(String content) {
    if (content.isEmpty) return "< 1 menit baca";
    int wordCount = content.trim().split(RegExp(r'\s+')).length;
    int minutes = (wordCount / 200).ceil();
    if (minutes <= 1) return "< 1 menit baca";
    return "$minutes menit baca";
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_allChapters.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(_storyTitle)),
        body: const Center(child: Text("Tidak ada konten bab.")),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA), 
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5, 
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Column(
          children: [
            Text(
              _storyTitle,
              style: const TextStyle(
                  color: Colors.black, 
                  fontSize: 15, 
                  fontWeight: FontWeight.w600
              ),
            ),
            Text(
              "Bab ${_currentChapterIndex + 1}",
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.format_list_bulleted),
            tooltip: "Daftar Bab",
            onPressed: _openChapterMenu,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: _allChapters.length,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (i) {
          setState(() => _currentChapterIndex = i);
          // TRIGGER OTOMATIS: Simpan progress saat user swipe halaman
          _markCurrentAsRead(i);
        },
        itemBuilder: (context, index) {
          final chapter = _allChapters[index];
          final content = chapter["content"] as String;
          final readingTime = _calculateReadingTime(content);

          return Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.access_time, size: 14, color: Colors.grey),
                            const SizedBox(width: 6),
                            Text(
                              readingTime,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        Text(
                          chapter["title"],
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 30),

                        Text(
                          content.isEmpty ? "(Belum ada tulisan di bab ini)" : content,
                          textAlign: TextAlign.justify, 
                          style: const TextStyle(
                            fontSize: 17, 
                            height: 1.8,  
                            color: Color(0xFF333333),
                            letterSpacing: 0.2, 
                          ),
                        ),

                        const SizedBox(height: 60),

                        if (index < _allChapters.length - 1)
                          Center(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                _controller.nextPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut);
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 30, vertical: 15),
                                side: BorderSide(color: Colors.grey.shade300),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              icon: const Icon(Icons.arrow_downward, size: 18, color: Colors.black54),
                              label: const Text(
                                "Bab Selanjutnya", 
                                style: TextStyle(color: Colors.black87)
                              ),
                            ),
                          ),
                        const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}