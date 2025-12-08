import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoriteManager {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Cache lokal untuk kecepatan check isFavorite()
  static List<Map<String, dynamic>> _favoriteCache = [];

  // Mendapatkan UID pengguna yang sedang login
  static String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  // Mendapatkan referensi subkoleksi favorit pengguna
  static CollectionReference get _userFavoritesCollection {
    final userId = _userId;
    if (userId == null) {
      // Throw Exception karena ini adalah helper function yang seharusnya dipanggil setelah login
      // Kita tambahkan return agar tidak terjadi crash saat dipanggil sebelum login, namun tetap memberi peringatan.
      // throw Exception("Pengguna tidak login. Tidak dapat mengakses favorit.");
      return _firestore
          .collection('dummy')
          .doc('temp')
          .collection('favorites'); // Mengembalikan referensi dummy
    }
    // Path: users/{userId}/favorites
    return _firestore.collection('users').doc(userId).collection('favorites');
  }

  // ===================== LOAD FAVORITE LIST (DARI FIRESTORE) =====================
  // Mengisi _favoriteCache dengan ID cerita dan metadata minimal
  static Future<void> loadCache() async {
    final userId = _userId;
    if (userId == null) {
      _favoriteCache = [];
      return;
    }

    try {
      final snapshot = await _userFavoritesCollection.get();

      // Mengisi cache dengan data favorit dari Firestore
      _favoriteCache = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>; // Konversi
        return {
          "storyId": doc.id, // ID dokumen adalah storyId
          "title": data["title"],
          "coverUrl": data["coverUrl"],
        };
      }).toList();
    } catch (e) {
      print("Error loading favorites from Firestore: $e");
      _favoriteCache = [];
    }
  }

  // ===================== ADD OR REMOVE (TOGGLE) =====================
  static Future<void> toggleFavorite({
    required String storyId,
    required Map<String, dynamic>
    storyMetadata, // Metadata minimal dari BookDetailPage
  }) async {
    final userId = _userId;
    if (userId == null) return;

    // Cek apakah sudah ada di cache
    bool exists = isFavorite(storyId);

    if (exists) {
      // Hapus dari Firestore
      await _userFavoritesCollection.doc(storyId).delete();
    } else {
      // Tambah ke Firestore
      await _userFavoritesCollection.doc(storyId).set({
        "storyId": storyId,
        "title": storyMetadata["title"] ?? "Untitled",
        "coverUrl": storyMetadata["coverUrl"] ?? "",
        "timestamp": FieldValue.serverTimestamp(),
      });
    }

    // Selalu perbarui cache lokal setelah operasi berhasil
    await loadCache();
  }

  // ===================== CHECK FAVORITE =====================
  static bool isFavorite(String storyId) {
    // Mengecek apakah storyId ada di cache
    return _favoriteCache.any((item) => item["storyId"] == storyId);
  }

  // ===================== AMBIL LIST FAVORIT =====================
  static List<Map<String, dynamic>> getFavorites() {
    // Mengembalikan list cache
    return _favoriteCache;
  }
}
