import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:bookku_fix/account/login_page.dart'
    hide MainPage; // FIX: Hide MainPage to prevent import conflict
import 'package:bookku_fix/main_page.dart';
import 'package:bookku_fix/screens/reminder_page.dart';
import 'package:bookku_fix/utils/favorite_manager.dart';
import 'package:bookku_fix/utils/notification_service.dart';
import 'package:bookku_fix/firebase_options.dart';

// SOLUSI: Gunakan 'hide User' agar tidak bentrok dengan User milik Firebase
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Inisialisasi Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Inisialisasi Supabase (Ganti URL & KEY sesuai project Anda)
    // Pastikan URL dan Key sudah benar, jangan biarkan default string jika ingin dijalankan
    await Supabase.initialize(
      url: 'https://nuxwfyyjyxpqmukbepsy.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im51eHdmeXlqeXhwcW11a2JlcHN5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ2NTQ5OTcsImV4cCI6MjA4MDIzMDk5N30.y-IzMEuTQbyUI0icwU74MXttZ7Br6VPHrXZPgbtlsDU',
    );
  } catch (e) {
    print("Failed to initialize services: $e");
  }

  // Load cache & services lain
  await FavoriteManager.loadCache();
  await NotificationService.init();

  runApp(const BookKuApp());
}

class BookKuApp extends StatelessWidget {
  const BookKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // HAPUS IKON DEBUG
      home: StreamBuilder<User?>(
        // Sekarang 'User' ini otomatis merujuk ke Firebase User
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData) {
            return const MainPage();
          }
          return const LoginPage();
        },
      ),
      routes: {
        "/login": (_) => const LoginPage(),
        "/main": (_) => const MainPage(),
        "/reminder": (_) => const ReminderPage(),
      },
    );
  }
}
