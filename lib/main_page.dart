import 'package:flutter/material.dart';

// Import halaman-halaman
import 'package:bookku_fix/screens/home_page.dart';
import 'package:bookku_fix/screens/favorite_page.dart';
import 'package:bookku_fix/tulis_cerita/cerita_saya.dart';
import 'package:bookku_fix/screens/account_page.dart';
import 'package:bookku_fix/tulis_cerita/draft_page.dart'; // Import Draft Page

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const HomePage(),
    FavoritePage(),
    const CeritaSayaPage(),
    const AccountPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],

      // --- SHORTCUT DRAFT ---
      // Tombol melayang di pojok kanan bawah untuk akses cepat ke Draft
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const DraftPage()),
          );
        },
        backgroundColor:
            Colors.black, // Warna hitam elegan agar kontras dengan putih
        elevation: 4,
        tooltip: 'Ke Draft Saya',
        child: const Icon(Icons.edit_note, color: Colors.white, size: 28),
      ),
      // -----------------------

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 10,
        showUnselectedLabels: true,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border), label: "Favorite"),
          BottomNavigationBarItem(
              icon: Icon(Icons.book_outlined), label: "Karya"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: "Akun"),
        ],
      ),
    );
  }
}
