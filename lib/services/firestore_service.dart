import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:bookku_fix/models/story.dart';
import 'package:bookku_fix/models/chapter.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Helper: Ambil UID User saat ini
  String? get currentUid => FirebaseAuth.instance.currentUser?.uid;

  // ===========================================================================
  // MODULE: STORIES (CERITA)
  // ===========================================================================

  Stream<List<Story>> getStories({String? status}) {
    Query query =
        _db.collection('stories').orderBy('updatedAt', descending: true);
    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Story.fromSnapshot(doc)).toList();
    });
  }

  Future<String> addStory(Story story) async {
    final uid = currentUid;
    if (uid == null) throw Exception("User must be logged in");

    final data = story.toMap();
    data['authorId'] = uid;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    data['chaptersCount'] = 0;
    data['readsCount'] = 0; // Inisialisasi views
    data['status'] = story.status ?? 'draft';

    final docRef = await _db.collection('stories').add(data);
    return docRef.id;
  }

  Future<void> updateStory(Story story) async {
    if (story.id == null) return;
    final data = story.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection('stories').doc(story.id).update(data);
  }

  Future<void> updateStoryField(
      String storyId, Map<String, dynamic> data) async {
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection('stories').doc(storyId).update(data);
  }

  Future<void> updateStoryStatus(String storyId, String newStatus) async {
    await _db.collection('stories').doc(storyId).update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // --- FITUR BARU: INCREMENT VIEWS ---
  Future<void> incrementStoryView(String storyId) async {
    // Menggunakan FieldValue.increment agar aman saat banyak user akses bersamaan
    await _db.collection('stories').doc(storyId).update({
      'readsCount': FieldValue.increment(1),
    });
  }

  Future<void> deleteStory(String storyId) async {
    await _db.collection('stories').doc(storyId).delete();
  }

  // ===========================================================================
  // MODULE: CHAPTERS (BAB)
  // ===========================================================================

  Stream<List<Chapter>> getChapters(String storyId) {
    return _db
        .collection('stories')
        .doc(storyId)
        .collection('chapters')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Chapter.fromSnapshot(doc)).toList();
    });
  }

  Future<void> addChapter(Chapter chapter) async {
    await _db
        .collection('stories')
        .doc(chapter.storyId)
        .collection('chapters')
        .add({
      ...chapter.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _db.collection('stories').doc(chapter.storyId).update({
      'chaptersCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateChapter(Chapter chapter) async {
    if (chapter.id == null) return;
    await _db
        .collection('stories')
        .doc(chapter.storyId)
        .collection('chapters')
        .doc(chapter.id)
        .update(chapter.toMap());
  }

  Future<void> updateChapterPublishStatus(
      String storyId, String chapterId, bool isPublished) async {
    await _db
        .collection('stories')
        .doc(storyId)
        .collection('chapters')
        .doc(chapterId)
        .update({'isPublished': isPublished});
  }

  Future<void> deleteChapter(String storyId, String chapterId) async {
    await _db
        .collection('stories')
        .doc(storyId)
        .collection('chapters')
        .doc(chapterId)
        .delete();

    await _db.collection('stories').doc(storyId).update({
      'chaptersCount': FieldValue.increment(-1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
