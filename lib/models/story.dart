import 'package:cloud_firestore/cloud_firestore.dart';

class Story {
  final String? id;
  final String title;
  final String description;
  final String? imagePath; // Path lokal (untuk web/mobile upload)
  final String? status;
  final DateTime createdTime;

  // ⬅️ FIELD INTEGRASI YANG HILANG
  final List<String> genres;
  final String coverUrl;

  Story({
    this.id,
    required this.title,
    required this.description,
    this.imagePath,
    this.status = 'ongoing', // Default value di constructor
    required this.createdTime,
    this.genres = const [], // Default array kosong
    this.coverUrl = '',
  });

  // Konversi dari Firestore ke Model
  factory Story.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Story(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      imagePath: data['imagePath'],
      status: data['status'] ?? 'ongoing',
      // Handle Timestamp Firestore ke DateTime Dart
      createdTime: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      // Menerapkan field baru
      genres: List<String>.from(data['genres'] ?? []),
      coverUrl: data['coverUrl'] ?? '',
    );
  }

  // Konversi dari Model ke Map untuk disimpan ke Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'imagePath': imagePath,
      'status': status,
      // Jangan simpan createdTime/updatedAt di sini, Service Layer yang harus mengisi FieldValue.serverTimestamp()
      // 'createdTime': Timestamp.fromDate(createdTime), // Dihapus/dipindahkan ke Service Layer

      // Menerapkan field baru
      'genres': genres,
      'coverUrl': coverUrl,
    };
  }

  // Method copyWith untuk operasi update (wajib untuk Flutter)
  Story copyWith({
    String? id,
    String? title,
    String? description,
    String? imagePath,
    String? status,
    DateTime? createdTime,
    List<String>? genres,
    String? coverUrl,
  }) {
    return Story(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      status: status ?? this.status,
      createdTime: createdTime ?? this.createdTime,
      genres: genres ?? this.genres,
      coverUrl: coverUrl ?? this.coverUrl,
    );
  }
}
