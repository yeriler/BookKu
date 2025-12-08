import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

// Import Navigasi
import 'favorite_page.dart';
import 'tulis_cerita_page.dart';
import 'reminder_page.dart';
import 'package:bookku_fix/tulis_cerita/cerita_saya_detail.dart';
import 'package:bookku_fix/models/story.dart';
// IMPORT FILE BARU DISINI (Pastikan path sesuai)
import 'package:bookku_fix/screens/my_stories_list_page.dart'; 

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  String? _username;
  String? _email;
  String? _photoUrl;
  User? _currentUser;
  bool _isAuthReady = false;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted) {
        setState(() {
          _currentUser = user;
          _email = user?.email;
          _isAuthReady = true;
        });
        if (user != null) {
          _loadUserDataFromFirestore(user.uid);
        }
      }
    });
  }

  Future<void> _loadUserDataFromFirestore(String uid) async {
    try {
      final docSnapshot =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (docSnapshot.exists) {
        if (mounted) {
          setState(() {
            _username = docSnapshot.data()?['username'] ?? "No Username Set";
            _photoUrl = docSnapshot.data()?['photoUrl'];
          });
        }
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  Future<void> _changeUsername() async {
    if (_currentUser == null) return;
    final controller = TextEditingController(text: _username ?? "");

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Ganti Username"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "Nama pengguna baru..."),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              final newUsername = controller.text.trim();
              if (newUsername.isNotEmpty) {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(_currentUser!.uid)
                    .update({'username': newUsername});
                if (mounted) setState(() => _username = newUsername);
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadProfileImage() async {
    if (_currentUser == null) return;

    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() => _isUploading = true);

      try {
        final fileBytes = await image.readAsBytes();
        final fileName =
            'avatar_${_currentUser!.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final filePath = 'profiles/$fileName';

        final supabase = Supabase.instance.client;
        await supabase.storage.from('covers').uploadBinary(
              filePath,
              fileBytes,
              fileOptions:
                  const FileOptions(contentType: 'image/jpeg', upsert: true),
            );

        final publicUrl =
            supabase.storage.from('covers').getPublicUrl(filePath);

        await FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser!.uid)
            .update({'photoUrl': publicUrl});

        if (mounted) {
          setState(() {
            _photoUrl = publicUrl;
            _isUploading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Foto profil berhasil diperbarui!")),
          );
        }
      } catch (e) {
        debugPrint("Upload Error: $e");
        if (mounted) {
          setState(() => _isUploading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Gagal upload foto: $e")),
          );
        }
      }
    }
  }

  Future<void> _confirmLogout() async {
    if (_currentUser == null) {
      Navigator.pushReplacementNamed(context, "/login");
      return;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Konfirmasi Logout"),
        content: const Text("Apakah Anda yakin ingin keluar?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (mounted) {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, "/login");
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- MODIFIKASI: BUTTON LIHAT SEMUA ---
  Widget _buildUserStories() {
    if (_currentUser == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header dengan "Lihat Semua"
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Cerita Saya",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  // Navigasi ke Halaman List Lengkap
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MyStoriesListPage(userId: _currentUser!.uid),
                    ),
                  );
                },
                child: const Text("Lihat Semua"),
              ),
            ],
          ),
        ),
        
        // List Horizontal (Preview Terbaru)
        SizedBox(
          height: 160,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('stories')
                .where('authorId', isEqualTo: _currentUser!.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              var docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return Container(
                  width: double.infinity,
                  height: 100,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey[300]!)),
                  child: const Center(
                    child: Text("Belum ada cerita."),
                  ),
                );
              }

              // Sorting
              docs.sort((a, b) {
                final dataA = a.data() as Map<String, dynamic>;
                final dataB = b.data() as Map<String, dynamic>;
                final tA = dataA['updatedAt'] ?? dataA['createdAt'];
                final tB = dataB['updatedAt'] ?? dataB['createdAt'];
                if (tA is Timestamp && tB is Timestamp) {
                  return tB.compareTo(tA);
                }
                return 0;
              });

              // Batasi tampilan di Home Akun cuma 5 buku terbaru biar enteng
              // User bisa klik "Lihat Semua" untuk sisanya
              final displayDocs = docs.take(10).toList();

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: displayDocs.length,
                itemBuilder: (context, index) {
                  final story = Story.fromSnapshot(displayDocs[index]);

                  ImageProvider imgProv;
                  if (story.coverUrl.isNotEmpty &&
                      story.coverUrl.startsWith('http')) {
                    imgProv = NetworkImage(story.coverUrl);
                  } else if (story.imagePath != null &&
                      File(story.imagePath!).existsSync()) {
                    imgProv = FileImage(File(story.imagePath!));
                  } else {
                    imgProv = const AssetImage('assets/cover1.jpg');
                  }

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CeritaSayaDetailPage(story: story),
                        ),
                      );
                    },
                    child: Container(
                      width: 280,
                      margin: const EdgeInsets.only(right: 12, bottom: 5, top: 5),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image(
                              image: imgProv,
                              width: 80,
                              height: 120,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, stack) => Container(
                                width: 80,
                                height: 120,
                                color: Colors.grey[200],
                                child: const Icon(Icons.broken_image),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  story.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: story.status == 'draft'
                                          ? Colors.orange.shade100
                                          : Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(4)),
                                  child: Text(
                                    (story.status ?? "ONGOING").toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: story.status == 'draft'
                                          ? Colors.orange[800]
                                          : Colors.green[800],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  story.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54),
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = Colors.black,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 16),
            Text(title, style: TextStyle(fontSize: 16, color: color)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthReady) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const SizedBox(height: 40),
              const Text(
                "Akun Saya",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              GestureDetector(
                onTap: _pickAndUploadProfileImage,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircleAvatar(
                      radius: 55,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: _photoUrl != null
                          ? NetworkImage(_photoUrl!)
                          : null,
                      child: _photoUrl == null
                          ? const Icon(Icons.person,
                              size: 50, color: Colors.grey)
                          : null,
                    ),
                    if (_isUploading)
                      const CircularProgressIndicator(color: Colors.white),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text("Ketuk foto untuk mengubah",
                  style: TextStyle(fontSize: 12, color: Colors.grey)),

              const SizedBox(height: 24),

              // LIST CERITA SAYA (SUDAH ADA TOMBOL LIHAT SEMUA)
              if (_currentUser != null) _buildUserStories(),

              const SizedBox(height: 10),
              const Divider(),

              if (_currentUser == null)
                Column(
                  children: [
                    const Text("Anda belum login.",
                        style: TextStyle(color: Colors.red)),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushReplacementNamed(context, "/login"),
                      child: const Text("Login Sekarang"),
                    ),
                  ],
                ),

              if (_currentUser != null)
                Column(
                  children: [
                    _menuItem(
                      icon: Icons.person,
                      title: "Username",
                      onTap: _changeUsername,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 40),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _username ?? "Loading...",
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ),
                    ),
                    const Divider(),

                    _menuItem(icon: Icons.email, title: "Email", onTap: () {}),
                    Padding(
                      padding: const EdgeInsets.only(left: 40),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _email ?? "No Email",
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ),
                    ),
                    const Divider(),

                    _menuItem(
                      icon: Icons.favorite,
                      title: "Favorit",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => FavoritePage()),
                      ),
                    ),
                    const Divider(),

                    _menuItem(
                      icon: Icons.edit,
                      title: "Menu Tulis Cerita",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const TulisCeritaPage()),
                      ),
                    ),
                    const Divider(),

                    _menuItem(
                      icon: Icons.access_time,
                      title: "Atur Pengingat",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ReminderPage()),
                      ),
                    ),
                    const Divider(),

                    _menuItem(
                      icon: Icons.logout,
                      title: "Logout",
                      color: Colors.red,
                      onTap: _confirmLogout,
                    ),
                  ],
                ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}