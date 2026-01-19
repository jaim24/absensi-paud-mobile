import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class LocationService {
  final ApiService _apiService = ApiService();

  // Default jika API gagal
  static const double defaultLat = -6.175110;
  static const double defaultLong = 106.827220;
  static const double defaultMaxDist = 100.0;

  /// Ambil pengaturan sekolah dari API (dengan Timeout Cepat)
  Future<Map<String, double>> getSchoolLocation() async {
    try {
      // Timeout 3 detik agar responsif
      final result =
          await _apiService.getSchoolSettings().timeout(Duration(seconds: 3));

      if (result['success'] == true && result['data'] != null) {
        final data = result['data'];
        final prefs = await SharedPreferences.getInstance();

        double lat =
            double.tryParse(data['school_latitude'].toString()) ?? defaultLat;
        double long =
            double.tryParse(data['school_longitude'].toString()) ?? defaultLong;
        double dist =
            double.tryParse(data['max_distance'].toString()) ?? defaultMaxDist;

        await prefs.setDouble('school_lat', lat);
        await prefs.setDouble('school_long', long);
        await prefs.setDouble('max_dist', dist);

        return {
          'latitude': lat,
          'longitude': long,
          'maxDistance': dist,
        };
      }
    } catch (e) {
      // Ignore error/timeout, proceed to fallback
    }

    // Fallback ke cache lokal
    final prefs = await SharedPreferences.getInstance();
    return {
      'latitude': prefs.getDouble('school_lat') ?? defaultLat,
      'longitude': prefs.getDouble('school_long') ?? defaultLong,
      'maxDistance': prefs.getDouble('max_dist') ?? defaultMaxDist,
    };
  }

  /// Ambil lokasi GPS saat ini
  Future<Position?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('GPS tidak aktif');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied)
        throw Exception('Izin lokasi ditolak');
    }

    if (permission == LocationPermission.deniedForever)
      throw Exception('Izin lokasi ditolak permanen');

    return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
  }

  /// Mengecek jarak ke sekolah (Logic yang hilang tadi)
  Future<Map<String, dynamic>> checkDistanceToSchool() async {
    try {
      final position = await getCurrentLocation();
      if (position == null) {
        return {'error': 'Tidak bisa mendapatkan lokasi'};
      }

      final settings = await getSchoolLocation();
      double schoolLat = settings['latitude']!;
      double schoolLong = settings['longitude']!;
      double maxDistance = settings['maxDistance']!;

      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        schoolLat,
        schoolLong,
      );

      return {
        'distance': distance,
        'isWithinRange': distance <= maxDistance,
        'userLat': position.latitude,
        'userLong': position.longitude,
        'schoolLat': schoolLat,
        'schoolLong': schoolLong,
        'maxDistance': maxDistance,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}
