# SehatGo

**SehatGo SDG3 – Pemantau Kebiasaan Sehat Harian** membantu pengguna mencatat dan meninjau kebiasaan sehat sehari-hari. Aplikasi mendukung autentikasi pengguna serta operasi tambah, baca, ubah, dan hapus aktivitas dengan isolasi data melalui Supabase Row Level Security (RLS).

> **Langkah kecil, hidup lebih sehat.**

## Informasi aplikasi

- **Pengembang:** Irfan Nur Iqbal
- **NIM:** 152023142
- **Mata kuliah:** Pemrograman Mobile, Praktikum Pertemuan 11
- **Tujuan Pembangunan Berkelanjutan:** SDG 3 – Kehidupan Sehat dan Sejahtera
- **Teknologi:** Flutter, Dart, Supabase Auth, PostgreSQL, dan RLS

## Fitur

- Registrasi dan login menggunakan email dan kata sandi.
- Catat aktivitas dengan nama, durasi, tanggal, dan catatan opsional.
- Lihat ringkasan dan riwayat aktivitas.
- Ubah atau hapus aktivitas.
- Isolasi data antar pengguna menggunakan kebijakan RLS.

## Persiapan

1. Pasang Flutter SDK dan siapkan toolchain untuk platform target.
2. Ambil dependency project:

   ```bash
   flutter pub get
   ```

3. Siapkan project Supabase dan jalankan [schema.sql](schema.sql) di Supabase SQL Editor.
4. Salin [supabase.example.json](supabase.example.json) menjadi `supabase.json`, lalu isi URL project dan publishable key Supabase. Jangan gunakan `service_role` atau secret key di aplikasi klien. File `supabase.json` diabaikan oleh Git.
5. Jalankan aplikasi dengan konfigurasi lokal:

   ```bash
   flutter run --dart-define-from-file=supabase.json
   ```

Untuk membuat APK Android release:

```bash
flutter build apk --release --dart-define-from-file=supabase.json
```

APK keluaran tersimpan di `build/app/outputs/flutter-apk/app-release.apk`. Konfigurasi contoh project saat ini memakai debug signing; siapkan release signing milik sendiri sebelum distribusi publik.

## Pengujian

```bash
dart format lib test
flutter analyze
flutter test
```

## Struktur sumber utama

- `lib/main.dart` — inisialisasi Supabase dan pemilihan tampilan berdasarkan status autentikasi.
- `lib/startup_page.dart` — status inisialisasi aplikasi.
- `lib/auth_page.dart` — registrasi dan login.
- `lib/activity_repository.dart` — akses data aktivitas.
- `lib/activities_page.dart` — formulir dan riwayat aktivitas.
- `schema.sql` — definisi tabel dan kebijakan RLS.

## Acknowledgments

Claude Code AI digunakan sebagai alat bantu selama pengembangan untuk membantu implementasi dan pemecahan masalah. Kode dan hasil akhir ditinjau dalam konteks tugas praktikum. Penggunaan bantuan AI dicantumkan secara transparan untuk dokumentasi akademik; tidak dicantumkan sebagai Git co-author.
