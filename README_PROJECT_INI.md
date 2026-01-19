# Aplikasi Absensi Guru PAUD Damhil
fl
Aplikasi ini dibuat menggunakan Flutter untuk mencatat kehadiran guru berdasarkan lokasi (Geofencing).

## 1. Persiapan

Pastikan Anda sudah menginstall Flutter di komputer Anda.

1. Buka folder ini di Terminal / VS Code.
2. Jalankan perintah ini untuk mendownload library yang diperlukan:

   ```bash
   flutter pub get
   ```

## 2. Cara Menjalankan

1. Hubungkan HP Android Anda via USB (Pastikan USB Debugging aktif), atau buka Android Emulator.
2. Jalankan perintah:

   ```bash
   flutter run
   ```

## 3. Fitur Utama

* **Login Sederhana**: Masukkan NIP sembarang untuk masuk.
* **Validasi Lokasi**:
  * Aplikasi menggunakan koordinat dummy (Monas Jakarta) sebagai lokasi sekolah.
  * Jika Anda menjalankan ini di rumah, status akan merah ("Diluar Jangkauan").
  * **Untuk Testing**:
    * Buka file `lib/services/location_service.dart`.
    * Ubah nilai `schoolLatitude` dan `schoolLongitude` menjadi `0.0` (Agar jarak jadi jauh) atau sesuaikan dengan lokasi Anda saat ini (bisa cek di Google Maps).
* **Simpan Data**: Data absensi disimpan sementara di HP (akan hilang jika aplikasi di-uninstall).

## 4. Struktur Folder

* `lib/screens`: Berisi tampilan (Login, Home, History).
* `lib/services`: Berisi logika (GPS dan Penyimpanan Data).
