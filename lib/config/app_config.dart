/// Konfigurasi API untuk koneksi ke Laravel
class AppConfig {
  // Base URL API Laravel
  static const String baseUrl = 'http://192.168.1.136:8000/api';

  // Timeout untuk request API (dalam detik)
  static const int timeoutSeconds = 30;

  // Nama aplikasi
  static const String appName = 'Absensi PAUD Damhil';
  static const String appVersion = '1.0.0';
}
