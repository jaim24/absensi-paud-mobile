# Absensi Sekolah (Mobile App)

Aplikasi absensi mobile untuk guru sekolah, dibangun dengan **Flutter**. Aplikasi ini terintegrasi dengan backend **Laravel** untuk manajemen data guru dan absensi secara real-time.

## 📱 Fitur Utama

- **Login Guru**: Autentikasi aman menggunakan NIP dan Password (terhubung ke API).
- **Absen Selfie**: Mewajibkan guru mengambil foto selfie saat absen sebagai bukti kehadiran.
- **Validasi Lokasi (Geofencing)**: Memastikan guru hanya bisa absen dalam radius tertentu dari sekolah (default 100m).
- **Dashboard Informatif**: Menampilkan jam real-time, status kehadiran hari ini, dan lokasi.
- **Riwayat Kehadiran**: Menampilkan log absensi (Masuk/Pulang) yang diambil dari server.
- **Pengajuan Izin/Sakit**: Form pengajuan izin yang langsung terkirim ke admin.
- **Kalender & Statistik**: Visualisasi kehadiran bulanan (Hadir, Sakit, Izin, Terlambat).

## 🛠 Teknologi

- **Framework**: Flutter (Dart)
- **State Management**: `setState` (Native)
- **Networking**: `http` & `dio` (Multipart request untuk upload foto)
- **Maps & Location**: `geolocator`
- **Camera**: `image_picker`
- **Storage**: `shared_preferences` (Cache lokal)

## 🚀 Cara Menjalankan Project

1. **Clone Repository**

   ```bash
   git clone https://github.com/username/absensi-sekolah-flutter.git
   cd absensi-sekolah-flutter
   ```

2. **Install Dependencies**

   ```bash
   flutter pub get
   ```

3. **Konfigurasi API**
   Buka file `lib/config/app_config.dart` dan sesuaikan URL API server Anda:

   ```dart
   static const String baseUrl = 'http://192.168.1.x:8000/api';
   ```

4. **Jalankan Aplikasi**

   ```bash
   flutter run
   ```

## 📸 Struktur Folder

```
lib/
├── config/         # Konfigurasi konstanta (URL API, dll)
├── screens/        # Halaman UI (Login, Home, History, dll)
├── services/       # Logika bisnis (ApiService, LocationService)
└── main.dart       # Entry point
```

---
Dibuat dengan ❤️ menggunakan Flutter.
