// lib/utils/draft_manager.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DraftManager {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static List<Map<String, dynamic>> draftList = []; // Cache lokal

  // ===========================================================
  // FUNGSI BARU: MENGAMBIL UID PENGGUNA YANG SEDANG LOGIN
  // ===========================================================
  static String? get authorUid {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  // ===========================================================
  // FUNGSI BARU: MEMUAT SEMUA DRAFT PENGGUNA DARI FIRESTORE
  // ===========================================================
  static Future<void> loadDrafts() async {
    final uid = authorUid;
    if (uid == null) {
      draftList = [];
      return;
    }

    try {
      final snapshot = await _firestore
          .collection('drafts')
          .where('authorId', isEqualTo: uid)
          .orderBy('updatedAt', descending: true)
          .get();

      // Mengisi ulang draftList sebagai cache lokal
      draftList = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          "draftId": doc.id,
          "authorId": data["authorId"],
          "coverUrl": data["coverUrl"],
          "title": data["title"],
          "description": data["description"],
          "chapters": data["chapters"] ?? [],
          "updatedAt": data["updatedAt"]?.toDate().toIso8601String(),
        };
      }).toList();
    } catch (e) {
      print("Error loading drafts: $e");
      draftList = [];
    }
  }

  // ===========================================================
  // FUNGSI BARU: MENDAPATKAN DRAFT BERDASARKAN ID
  // (Berguna saat update tanpa load ulang semua list)
  // ===========================================================
  static Map<String, dynamic>? getDraftById(String draftId) {
    try {
      return draftList.firstWhere((d) => d["draftId"] == draftId);
    } catch (_) {
      return null;
    }
  }

  // ===========================================================
  // FUNGSI KRITIS: MENYIMPAN/MEMPERBARUI DRAFT KE FIRESTORE ⬅️ FIX ERROR PUBLISH_MANAGER
  // Fungsi ini dipanggil oleh PublishedManager.moveToDraft()
  // ===========================================================
  static Future<void> saveDraftToFirestore({
    required String authorId,
    String? draftId, // Jika null, ini draft baru
    String? coverUrl, // Digunakan saat pindah dari Published
    required String title,
    required String description,
    required List chapters,
  }) async {
    // Memastikan kita menggunakan UID dari parameter (lebih aman)
    final uid = authorId;
    if (uid == null) return;

    final draftData = {
      "authorId": uid,
      "title": title,
      "description": description,
      "chapters": chapters,
      "updatedAt": FieldValue.serverTimestamp(),
      if (coverUrl != null) "coverUrl": coverUrl,
    };

    DocumentReference docRef;
    if (draftId == null) {
      // Draft BARU (dari EditCeritaBaru)
      docRef = _firestore.collection('drafts').doc();
    } else {
      // Draft LAMA / Pindahan dari PublishedManager.moveToDraft
      docRef = _firestore.collection('drafts').doc(draftId);
    }

    // Simpan/Update di Firestore
    await docRef.set(draftData, SetOptions(merge: true));

    // Perbarui cache lokal
    await loadDrafts();
  }

  // ===========================================================
  // TAMBAH BUKU DRAFT BARU (DIUBAH KE ASYNC)
  // ===========================================================
  static Future<void> addNewBookDraft({
    required String title,
    required String description,
    String coverUrl = "", // Set default value
  }) async {
    final uid = authorUid;
    if (uid == null) return;

    // Panggil fungsi inti saveDraftToFirestore
    await saveDraftToFirestore(
      authorId: uid,
      title: title,
      description: description,
      chapters: [], // Draft baru selalu mulai dari chapters kosong
      coverUrl: coverUrl,
    );
  }

  // ===========================================================
  // UPDATE META BUKU DRAFT (DIUBAH KE ASYNC)
  // ===========================================================
  static Future<void> updateBookDraft(
    String draftId, {
    String? title,
    String? description,
    String? coverUrl,
  }) async {
    final uid = authorUid;
    if (uid == null) return;

    // Mengambil data saat ini dari cache untuk mendapatkan chapters
    final currentDraft = getDraftById(draftId);
    if (currentDraft == null) return;

    // Panggil fungsi inti saveDraftToFirestore
    await saveDraftToFirestore(
      authorId: uid,
      draftId: draftId,
      title: title ?? currentDraft["title"],
      description: description ?? currentDraft["description"],
      coverUrl: coverUrl ?? currentDraft["coverUrl"],
      chapters: currentDraft["chapters"], // Pertahankan chapters yang sudah ada
    );
  }

  // ===========================================================
  // UPDATE SEMUA CHAPTER (DIUBAH KE ASYNC)
  // ===========================================================
  static Future<void> updateDraftChapter(
    String draftId,
    List<Map<String, dynamic>> chapters,
  ) async {
    final uid = authorUid;
    if (uid == null) return;

    // Ambil data saat ini
    final currentDraft = getDraftById(draftId);
    if (currentDraft == null) return;

    // Panggil fungsi inti saveDraftToFirestore untuk update hanya chapters
    await saveDraftToFirestore(
      authorId: uid,
      draftId: draftId,
      title: currentDraft["title"],
      description: currentDraft["description"],
      coverUrl: currentDraft["coverUrl"],
      chapters: chapters, // Update list chapters yang baru
    );
  }

  // ===========================================================
  // HAPUS DRAFT (DIUBAH KE ASYNC)
  // ===========================================================
  static Future<void> removeDraft(String draftId) async {
    final uid = authorUid;
    if (uid == null) return;

    // Hapus dari Firestore
    await _firestore.collection('drafts').doc(draftId).delete();

    // Perbarui cache lokal
    await loadDrafts();
  }
}
