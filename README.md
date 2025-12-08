_____________________________________________________

    📚 BookKu - Aplikasi Baca & Tulis Cerita
BookKu adalah aplikasi mobile berbasis Flutter yang dirancang untuk meningkatkan literasi dan menyediakan platform yang nyaman bagi pembaca maupun penulis cerita di Indonesia. Aplikasi ini menghubungkan pembaca dengan cerita-cerita menarik melalui sistem rekomendasi cerdas dan memberikan alat bagi penulis untuk berkarya.
_____________________________________________________

    ✨ Fitur Unggulan
📖 Untuk Pembaca
Sistem Rekomendasi Cerdas (Smart Recommendation): Menampilkan cerita yang relevan berdasarkan genre yang disukai dan riwayat buku favorit pembaca.

Pengalaman Baca Nyaman: Antarmuka baca yang bersih (clean UI), dukungan mode gulir yang halus, dan estimasi waktu baca.

Riwayat Baca (Reading History):

Indikator "Baru Dilihat" vs "Sedang Dibaca".

Penanda Centang Hijau otomatis pada bab yang sudah selesai dibaca.

Melanjutkan bacaan terakhir secara otomatis.

Pencarian & Filter Genre: Cari judul, penulis, atau jelajahi cerita berdasarkan kategori (Romance, Horror, Fantasy, dll).

Manajemen Favorit: Simpan buku yang disukai agar mudah diakses kembali.

✍️ Untuk Penulis
Manajemen Cerita (Draft & Publish): Tulis cerita sekarang, simpan sebagai draft, dan terbitkan (publish) saat sudah siap.

Koleksi Cerita Saya: Tampilan Grid Estetik untuk melihat seluruh koleksi karya penulis dengan indikator status (ONGOING / END) yang minimalis.

Editor Bab: Fitur untuk menambah dan mengedit bab cerita dengan mudah.

👤 Fitur Akun
Profil Pengguna: Kustomisasi foto profil dan username.

Pengingat Harian (Daily Reminder): Notifikasi untuk mengingatkan pengguna agar rutin membaca/menulis.
_____________________________________________________

    🛠️ Teknologi yang Digunakan
Framework: Flutter (Dart)

Backend & Database: Firebase Firestore

Authentication: Firebase Auth (Email/Password)

Storage: Firebase Storage / Supabase Storage (untuk gambar sampul & profil)

State Management: Native setState & Streams
_____________________________________________________
    📸 Tangkapan Layar (Screenshots)

| Halaman Utama (Home) | Halaman Baca (Reader) | Halaman Akun Pengguna |
| :---: | :---: | :---: |
| <img src="screenshots/home.png" width="200" /> | <img src="screenshots/reader.png" width="200" /> | <img src="screenshots/account.png" width="200" /> |
_____________________________________________________

    🚀 Cara Menjalankan (Installation)
Ikuti langkah-langkah ini untuk menjalankan proyek di komputer lokal Anda:

1. Clone Repository

-Bash

git clone https://github.com/username-anda/bookku.git
cd bookku

2. Install Dependencies Pastikan Anda memiliki Flutter SDK terinstal.

-Bash

flutter pub get

3. Konfigurasi Firebase

- Buat proyek baru di Firebase Console.
- Unduh google-services.json (Android) dan    GoogleService-Info.plist (iOS).
- Letakkan file tersebut di folder android/app/ dan ios/Runner/.
- Atau gunakan flutterfire configure jika menggunakan CLI.

4. Jalankan Aplikasi

-Bash

flutter run
_____________________________________________________

    🤝 Kontribusi
Kontribusi selalu diterima! Jika Anda ingin menambahkan fitur baru atau memperbaiki bug:
1. Fork repository ini.
2. Buat branch fitur baru (git checkout -b fitur-keren).
3. Commit perubahan Anda (git commit -m 'Menambahkan fitur keren').
4. Push ke branch tersebut (git push origin fitur-keren).
5. Buat Pull Request.
_____________________________________________________

    📄 Lisensi
Proyek ini didistribusikan di bawah lisensi MIT. Lihat file LICENSE untuk informasi lebih lanjut.
_____________________________________________________

Dibuat dengan ❤️ untuk Literasi Indonesia.
_____________________________________________________