import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HistoryManager {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  // 1. Menandai bab sebagai "Sudah Dibaca" (SAMA SEPERTI SEBELUMNYA)
  static Future<void> markChapterAsRead(String storyId, String chapterId) async {
    final uid = _userId;
    if (uid == null) return;

    final docRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('reading_progress')
        .doc(storyId);

    await docRef.set({
      'lastReadAt': FieldValue.serverTimestamp(),
      'lastReadChapterId': chapterId,
      'readChapters': FieldValue.arrayUnion([chapterId])
    }, SetOptions(merge: true));
  }

  // 2. NEW: Mencatat "Terakhir Dilihat" (Tanpa menandai bab selesai)
  static Future<void> recordBookVisit(String storyId) async {
    final uid = _userId;
    if (uid == null) return;

    // Kita update field 'lastVisitedAt'
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('reading_progress')
        .doc(storyId)
        .set({
      'lastVisitedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // 3. Mengambil daftar ID bab yang sudah dibaca (SAMA SEPERTI SEBELUMNYA)
  static Future<Set<String>> getReadChapters(String storyId) async {
    final uid = _userId;
    if (uid == null) return {};

    try {
      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .collection('reading_progress')
          .doc(storyId)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final List<dynamic> list = data['readChapters'] ?? [];
        return list.map((e) => e.toString()).toSet();
      }
    } catch (e) {
      print("Error fetching history: $e");
    }
    return {};
  }
}