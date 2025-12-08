// lib/utils/publish_manager.dart

import 'dart:typed_data';
// import 'dart:collection'; // ⬅️ DIHAPUS: unused_import
import 'package:bookku_fix/utils/draft_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PublishedManager {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static List<Map<String, dynamic>> publishedList = [];

  // ===========================================================
  // FUNGSI BARU: MENGAMBIL UID PENGGUNA YANG SEDANG LOGIN
  // ===========================================================
  static String? get authorUid {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  // ===========================================================
  // FUNGSI BARU: MEMUAT SEMUA BUKU PUBLIK DARI FIRESTORE (UNTUK HOME/CERITA SAYA)
  // ===========================================================
  static Future<void> loadPublishedBooks() async {
    try {
      final snapshot = await _firestore.collection('stories').get();

      publishedList = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          "bookId": doc.id,
          "title": data["title"],
          "authorId": data["authorId"],
          // ... mapping fields lainnya dari Firestore
        };
      }).toList();
    } catch (e) {
      // Perbaiki penggunaan print
      print("Error loading published books: $e");
    }
  }

  // ===========================================================
  // AMBIL DATA BUKU (DIPERBAIKI DARI VERSI LAMA) ⬅️ ERROR FIX #1
  // ===========================================================
  static Map<String, dynamic>? getPublishedBook(String bookId) {
    try {
      // Mengambil dari cache lokal
      return publishedList.firstWhere((b) => b["bookId"] == bookId);
    } catch (_) {
      return null;
    }
  }

  // ===========================================================
  // CEK BUKU SUDAH ADA ATAU BELUM
  // ===========================================================
  static bool isBookExist(String bookId) {
    return publishedList.any((b) => b["bookId"] == bookId);
  }

  // ===========================================================
  // TAMBAH BUKU BARU YANG DIPUBLISH (DARI DRAFT)
  // ... (Fungsi ini tetap sama)
  // ...
  static Future<void> addPublishedBook({
    required String authorId,
    required String bookId,
    required Uint8List? coverBytes,
    required String title,
    required String description,
    required List<Map<String, dynamic>> chapters,
    String status = "ongoing",
  }) async {
    // Perbaikan: uid tidak bisa null karena authorId required, tapi kita biarkan cek ini
    final uid = authorUid;
    if (uid == null) return;

    // 1. Siapkan data metadata STORIES
    final storyData = {
      "authorId": authorId,
      "title": title,
      "description": description,
      "status": status,
      "coverUrl": "ASSET_DEFAULT",
      "readsCount": 0,
      "chaptersCount": chapters.length,
      "createdAt": FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    };

    // 2. Tambahkan dokumen ke koleksi 'stories'
    final newStoryRef = await _firestore.collection('stories').add(storyData);
    // final newBookId = newStoryRef.id; // ⬅️ DIHILANGKAN: unused_local_variable

    // 3. Tambahkan Bab ke Subkoleksi 'chapters'
    for (var chapter in chapters) {
      await newStoryRef.collection('chapters').doc(chapter["id"]).set({
        "order": chapters.indexOf(chapter) + 1,
        "title": chapter["title"],
        "content": chapter["content"],
        "updatedAt": FieldValue.serverTimestamp(),
      });
    }

    // 4. Perbarui cache lokal
    await loadPublishedBooks();
  }

  // ... (updateBookMeta, updateStatus, publishChapter, markChapterAsDraft, deleteChapter tetap sama) ...

  // ===========================================================
  // Pindahkan seluruh buku ke Draft (Sinkronisasi dengan DraftManager Firestore) ⬅️ ERROR FIX #2
  // ===========================================================
  static Future<void> moveToDraft(String bookId) async {
    final uid = authorUid;
    if (uid == null) return;

    final book = getPublishedBook(bookId); // ⬅️ ERROR FIX #1 BERMANFAAT DI SINI
    if (book == null) return;

    // 1. Ambil semua bab dari subkoleksi chapters
    final chaptersSnapshot = await _firestore
        .collection('stories')
        .doc(bookId)
        .collection('chapters')
        .get();

    final chaptersData = chaptersSnapshot.docs
        .map(
          (doc) => {
            // Ubah format data menjadi format DraftManager
            "id": doc.id,
            "title": doc["title"],
            "content": doc["content"],
          },
        )
        .toList();

    // 2. Tambahkan/Simpan ke koleksi 'drafts' di Firestore (melalui DraftManager yang baru)
    // KOREKSI: Panggilan fungsi harus sesuai dengan yang ada di DraftManager yang baru.
    await DraftManager.saveDraftToFirestore(
      // ⬅️ ERROR FIX #2
      authorId: uid,
      draftId: bookId,
      title: book["title"] ?? "", // Tambahkan null check
      description: book["description"] ?? "", // Tambahkan null check
      chapters: chaptersData,
    );

    // 3. Hapus Metadata Cerita dari koleksi 'stories' (Menghapus publikasi)
    await _firestore.collection('stories').doc(bookId).delete();

    // 4. Perbarui cache lokal
    await loadPublishedBooks();
  }

  // ===========================================================
  // Hapus satu buku yang sudah publish
  // ... (fungsi deleteBook tetap sama)
  // ...
}
