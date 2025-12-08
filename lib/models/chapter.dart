import 'package:cloud_firestore/cloud_firestore.dart';

class Chapter {
  final String? id;
  final String storyId;
  final String title;
  final String content;
  final bool isPublished; // TAMBAHAN: Status Publish

  Chapter({
    this.id,
    required this.storyId,
    required this.title,
    required this.content,
    this.isPublished = false, // Default false (Draft)
  });

  // Konversi dari Firestore ke Model
  static Chapter fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Chapter(
      id: doc.id,
      storyId: data['storyId'] ?? '',
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      isPublished: data['isPublished'] ?? false, // Ambil status dari DB
    );
  }

  // Konversi dari Model ke Map untuk Firestore
  Map<String, dynamic> toMap() {
    return {
      'storyId': storyId,
      'title': title,
      'content': content,
      'isPublished': isPublished, // Simpan status ke DB
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
