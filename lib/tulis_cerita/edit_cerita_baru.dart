import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// 1. Import Firebase Auth (Untuk ID User)
import 'package:firebase_auth/firebase_auth.dart';

// 2. Import Supabase (HANYA UNTUK UPLOAD GAMBAR)
import 'package:supabase_flutter/supabase_flutter.dart';

// 3. Import Service Firestore (UNTUK SIMPAN DATA TEKS)
import 'package:bookku_fix/database/firestore_service.dart';
import 'package:bookku_fix/models/story.dart';
import 'package:bookku_fix/tulis_cerita/edit_bab_page.dart';

class EditCeritaBaru extends StatefulWidget {
  final String? storyId;
  final String title;
  final String description;
  final String? currentCoverUrl; // Tambahan: URL cover lama jika sedang edit
  final File? coverFile;
  final Uint8List? coverBytes;

  const EditCeritaBaru({
    super.key,
    this.storyId,
    required this.title,
    required this.description,
    this.currentCoverUrl,
    this.coverFile,
    this.coverBytes,
  });

  @override
  State<EditCeritaBaru> createState() => _EditCeritaBaruState();
}

class _EditCeritaBaruState extends State<EditCeritaBaru> {
  final TextEditingController judulController = TextEditingController();
  final TextEditingController deskripsiController = TextEditingController();
  final TextEditingController _customGenreController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();

  File? coverImage;
  Uint8List? coverBytes;
  String? currentStoryId;
  String? existingCoverUrl; // Untuk menampung URL lama

  final List<String> _selectedGenres = [];
  final List<String> _availableGenres = [
    "Romance",
    "Comedy",
    "Fantasy",
    "Adventure",
    "Sad",
    "Action",
    "Thriller",
    "Horror",
    "Sci-Fi",
    "Mystery"
  ];

  bool _isSaving = false;
  String _saveMessage = "Lanjutkan ke Bab";

  @override
  void initState() {
    super.initState();
    currentStoryId = widget.storyId;
    judulController.text = widget.title;
    deskripsiController.text = widget.description;

    // Inisialisasi gambar
    coverImage = widget.coverFile;
    coverBytes = widget.coverBytes;
    existingCoverUrl = widget.currentCoverUrl;
  }

  @override
  void dispose() {
    judulController.dispose();
    deskripsiController.dispose();
    _customGenreController.dispose();
    super.dispose();
  }

  Future<void> pickCover() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    if (kIsWeb) {
      final bytes = await picked.readAsBytes();
      if (mounted)
        setState(() {
          coverBytes = bytes;
          coverImage = null;
        });
    } else {
      if (mounted)
        setState(() {
          coverImage = File(picked.path);
          coverBytes = null;
        });
    }
  }

  bool get isFormValid {
    // Valid jika: Ada judul, deskripsi, genre, DAN (ada gambar baru ATAU ada URL lama)
    bool hasImage = (coverImage != null ||
        coverBytes != null ||
        (existingCoverUrl != null && existingCoverUrl!.isNotEmpty));
    return judulController.text.isNotEmpty &&
        deskripsiController.text.isNotEmpty &&
        hasImage &&
        _selectedGenres.isNotEmpty;
  }

  // =========================================================================
  // FUNGSI PROSES: UPLOAD GAMBAR (SUPABASE) -> SIMPAN DATA (FIRESTORE)
  // =========================================================================
  Future<String> _processData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception("User belum login.");

    // Variable final untuk URL Cover
    String finalCoverUrl = existingCoverUrl ?? "";

    try {
      // ---------------------------------------------------------------------
      // LANGKAH 1: UPLOAD GAMBAR KE SUPABASE (Jika ada gambar baru dipilih)
      // ---------------------------------------------------------------------
      if (coverImage != null || coverBytes != null) {
        if (mounted)
          setState(() => _saveMessage = "Mengunggah Cover ke Supabase...");

        // A. Siapkan File Bytes
        final fileBytes =
            coverImage != null ? await coverImage!.readAsBytes() : coverBytes;

        if (fileBytes == null) throw Exception("Gagal membaca file gambar.");

        // B. Buat Nama File Unik (uid/timestamp.jpg)
        final fileName = 'cover_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final storagePath = '$uid/$fileName';

        // C. Eksekusi Upload ke Bucket 'covers' di Supabase
        final supabase = Supabase.instance.client;
        await supabase.storage.from('covers').uploadBinary(
              storagePath,
              fileBytes,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
                contentType: 'image/jpeg',
              ),
            );

        // D. Ambil Public URL dari Supabase
        finalCoverUrl =
            supabase.storage.from('covers').getPublicUrl(storagePath);

        // Debugging: Pastikan URL keluar
        print("Gambar berhasil diupload ke Supabase: $finalCoverUrl");
      }

      // ---------------------------------------------------------------------
      // LANGKAH 2: SIMPAN METADATA KE FIRESTORE (Data Teks + Link Gambar)
      // ---------------------------------------------------------------------
      if (mounted) setState(() => _saveMessage = "Menyimpan Data Cerita...");

      final story = Story(
        id: currentStoryId,
        title: judulController.text,
        description: deskripsiController.text,
        createdTime: DateTime.now(),
        genres: _selectedGenres,
        coverUrl: finalCoverUrl, // Kita simpan LINK Supabase ini di Firestore
      );

      if (currentStoryId == null) {
        // Create Baru
        final newId = await _firestoreService.addStory(story);
        currentStoryId = newId;
        return newId;
      } else {
        // Update Lama
        await _firestoreService.updateStory(story);
        return currentStoryId!;
      }
    } catch (e) {
      if (e is StorageException) {
        throw Exception('Gagal Upload Supabase: ${e.message}');
      }
      rethrow;
    }
  }

  Future<void> _handleSaveAndNavigate() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _saveMessage = "Memulai...";
    });

    try {
      // Panggil fungsi proses data
      String id = await _processData();

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EditBabPage(
              storyId: id,
              storyTitle: judulController.text,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text("Error: ${e.toString().replaceAll("Exception: ", "")}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveMessage = "Lanjutkan ke Bab";
        });
      }
    }
  }

  // Widget bantuan untuk Genre Chip
  Widget _buildGenreChip(String genre) {
    final isSelected = _selectedGenres.contains(genre);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: FilterChip(
        label: Text(genre),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            if (selected) {
              if (!_selectedGenres.contains(genre)) _selectedGenres.add(genre);
            } else {
              _selectedGenres.remove(genre);
            }
          });
        },
        selectedColor: Colors.blue.shade100,
        backgroundColor: Colors.grey.shade100,
        labelStyle: TextStyle(
            color: isSelected ? Colors.blue.shade800 : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
        checkmarkColor: Colors.blue.shade800,
      ),
    );
  }

  void _addCustomGenre() {
    final genreText = _customGenreController.text.trim();
    if (genreText.isNotEmpty && genreText.length <= 15) {
      final normalizedGenre =
          genreText[0].toUpperCase() + genreText.substring(1).toLowerCase();
      if (!_selectedGenres.contains(normalizedGenre)) {
        setState(() {
          _selectedGenres.add(normalizedGenre);
          if (!_availableGenres.contains(normalizedGenre))
            _availableGenres.add(normalizedGenre);
          _customGenreController.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Cek apakah ada gambar untuk ditampilkan (Gambar baru dipilih ATAU Gambar lama dari URL)
    ImageProvider? imageProvider;
    if (coverBytes != null) {
      imageProvider = MemoryImage(coverBytes!);
    } else if (coverImage != null) {
      imageProvider = FileImage(coverImage!);
    } else if (existingCoverUrl != null && existingCoverUrl!.isNotEmpty) {
      imageProvider = NetworkImage(existingCoverUrl!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Informasi Cerita"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // --- TAMPILAN COVER ---
              GestureDetector(
                onTap: pickCover,
                child: Container(
                  height: 150,
                  width: 110,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(8),
                    image: imageProvider != null
                        ? DecorationImage(
                            image: imageProvider, fit: BoxFit.cover)
                        : null,
                  ),
                  child: imageProvider == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo,
                                size: 30, color: Colors.grey),
                            Text("Upload Cover",
                                style: TextStyle(
                                    fontSize: 10, color: Colors.grey)),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: judulController,
                decoration: const InputDecoration(labelText: "Judul Cerita"),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: deskripsiController,
                decoration: const InputDecoration(labelText: "Deskripsi"),
                maxLines: 3,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 20),

              // --- GENRE SECTION ---
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text("Pilih Genre",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        _selectedGenres.isEmpty
                            ? " (Wajib min. 1)"
                            : " (${_selectedGenres.length} terpilih)",
                        style: TextStyle(
                          color: _selectedGenres.isEmpty
                              ? Colors.red
                              : Colors.green,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4.0,
                    runSpacing: 4.0,
                    children: _availableGenres
                        .map((genre) => _buildGenreChip(genre))
                        .toList(),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customGenreController,
                          decoration: const InputDecoration(
                              labelText: "Tambah Genre Lain",
                              border: OutlineInputBorder(),
                              isDense: true),
                          onSubmitted: (_) => _addCustomGenre(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                          onPressed: _addCustomGenre,
                          child: const Text("Tambah")),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 40),

              // --- TOMBOL SAVE ---
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (isFormValid && !_isSaving)
                      ? _handleSaveAndNavigate
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(_saveMessage,
                          style: const TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
