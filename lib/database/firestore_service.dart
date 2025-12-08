import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Wajib untuk UID
import 'package:bookku_fix/models/story.dart';
import 'package:bookku_fix/models/chapter.dart';

class FirestoreService {
  // Instance Firestore
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Helper untuk mendapatkan UID pengguna saat ini
  String? get currentUid => FirebaseAuth.instance.currentUser?.uid;

  // === STORIES ===

  // Ambil Stream Cerita (Real-time)
  Stream<List<Story>> getStories() {
    return _db
        .collection('stories')
        .orderBy('createdTime', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Story.fromSnapshot(doc)).toList(),
        );
  }

  // Tambah Cerita Baru (FIXED: Menambahkan authorId dan timestamps)
  Future<String> addStory(Story story) async {
    final uid = currentUid;
    if (uid == null) {
      throw Exception("User not authenticated. Cannot add story.");
    }

    final storyMap = story.toMap();
    storyMap['authorId'] = uid; // ⬅️ Wajib untuk Security Rules
    storyMap['createdAt'] = FieldValue.serverTimestamp();
    storyMap['updatedAt'] = FieldValue.serverTimestamp();
    storyMap['chaptersCount'] = 0; // Inisialisasi
    storyMap['readsCount'] = 0; // Inisialisasi

    DocumentReference docRef = await _db.collection('stories').add(storyMap);
    return docRef.id; // Kembalikan ID string yang baru dibuat
  }

  // Update Cerita (FIXED: Menambahkan updatedAt)
  Future<void> updateStory(Story story) async {
    final uid = currentUid;
    if (uid == null || story.id == null) {
      throw Exception("Authentication or Story ID missing for update.");
    }

    final storyMap = story.toMap();
    storyMap['updatedAt'] = FieldValue.serverTimestamp(); // ⬅️ Update timestamp

    await _db.collection('stories').doc(story.id).update(storyMap);
  }

  // Hapus Cerita (OK)
  Future<void> deleteStory(String storyId) async {
    await _db.collection('stories').doc(storyId).delete();
  }

  // === CHAPTERS (Sub-collection) ===

  // Ambil Stream Chapter berdasarkan Story ID (OK)
  Stream<List<Chapter>> getChapters(String storyId) {
    return _db
        .collection('stories')
        .doc(storyId)
        .collection('chapters')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Chapter.fromSnapshot(doc)).toList(),
        );
  }

  // Tambah Chapter Baru (FIXED: Update chaptersCount)
  Future<Chapter> addChapter(String storyId, Chapter chapter) async {
    final chapterMap = chapter.toMap();
    chapterMap['createdAt'] =
        FieldValue.serverTimestamp(); // Tambahkan timestamp
    chapterMap['updatedAt'] = FieldValue.serverTimestamp();

    // 1. Tambahkan Bab ke Subkoleksi
    DocumentReference docRef = await _db
        .collection('stories')
        .doc(storyId)
        .collection('chapters')
        .add(chapterMap);

    // 2. PERBARUI chaptersCount di dokumen induk STORIES
    await _db.collection('stories').doc(storyId).update({
      'chaptersCount': FieldValue.increment(1), // Tambah 1
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Kembalikan objek chapter dengan ID baru
    return Chapter(
      id: docRef.id,
      storyId: storyId,
      title: chapter.title,
      content: chapter.content,
      // Salin fields lain yang diperlukan
    );
  }

  // Update Chapter (FIXED: Update timestamp)
  Future<void> updateChapter(Chapter chapter) async {
    final chapterMap = chapter.toMap();
    chapterMap['updatedAt'] = FieldValue.serverTimestamp(); // Update timestamp

    await _db
        .collection('stories')
        .doc(chapter.storyId)
        .collection('chapters')
        .doc(chapter.id)
        .update(chapterMap);

    // Update updatedAt di dokumen stories induk juga
    await _db.collection('stories').doc(chapter.storyId).update({
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Hapus Chapter (FIXED: Update chaptersCount)
  Future<void> deleteChapter(String storyId, String chapterId) async {
    // 1. Hapus Bab
    await _db
        .collection('stories')
        .doc(storyId)
        .collection('chapters')
        .doc(chapterId)
        .delete();

    // 2. PERBARUI chaptersCount di dokumen induk STORIES
    await _db.collection('stories').doc(storyId).update({
      'chaptersCount': FieldValue.increment(-1), // Kurangi 1
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
