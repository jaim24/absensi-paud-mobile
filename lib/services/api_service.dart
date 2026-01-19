import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  // Helper untuk Headers
  Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ==========================================
  // AUTHENTICATION
  // ==========================================

  Future<Map<String, dynamic>> login(String nip, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('${AppConfig.baseUrl}/login'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json'
            },
            body: jsonEncode({'nip': nip, 'password': password}),
          )
          .timeout(Duration(seconds: AppConfig.timeoutSeconds));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // PERUBAHAN: Sesuai spek, token ada di data['data']['token']
        final token = data['data']['token'];
        final user = data['data']['teacher'];

        await _saveToken(token);
        await _saveUserData(user);

        return {'success': true, 'message': data['message'], 'data': user};
      } else {
        return {'success': false, 'message': data['message'] ?? 'Login gagal'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.remove('school_settings');
  }

  Future<bool> isLoggedIn() async {
    final token = await _getToken();
    return token != null && token.isNotEmpty;
  }

  // ==========================================
  // ABSENSI
  // ==========================================

  Future<Map<String, dynamic>> submitAttendance({
    required String type, // 'masuk' atau 'pulang'
    required double latitude,
    required double longitude,
    String? imagePath, // Tambahan: Foto Selfie
  }) async {
    try {
      final token = await _getToken();
      final uri = Uri.parse('${AppConfig.baseUrl}/absensi');

      final request = http.MultipartRequest('POST', uri);

      // Headers
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Fields
      request.fields['type'] = type;
      request.fields['latitude'] = latitude.toString();
      request.fields['longitude'] = longitude.toString();

      // File
      if (imagePath != null) {
        request.files
            .add(await http.MultipartFile.fromPath('photo', imagePath));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      // Handle 401 Unauthorized
      if (response.statusCode == 401) {
        await logout();
        return {
          'success': false,
          'message': 'Sesi habis',
          'unauthorized': true
        };
      }

      final data = jsonDecode(response.body);

      // Terima 200 OK atau 201 Created sebagai sukses
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': data['message'] ?? 'Berhasil'};
      } else {
        final msg = data['message'] ?? 'Gagal absen';
        return {
          'success': false,
          'message': '$msg (Code: ${response.statusCode})'
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> getAttendanceHistory() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/absensi/history'),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 401) {
        await logout();
        return {
          'success': false,
          'message': 'Sesi habis',
          'unauthorized': true
        };
      }

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        // Data berupa list event: data['data']
        return {'success': true, 'data': data['data'] ?? []};
      } else {
        return {'success': false, 'message': data['message']};
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ==========================================
  // PENGAJUAN IZIN
  // ==========================================

  Future<Map<String, dynamic>> submitLeave({
    required String type, // 'izin' atau 'sakit'
    required String date,
    required String reason,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/izin'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'type': type,
          'date': date,
          'reason': reason,
        }),
      );

      if (response.statusCode == 401) {
        await logout();
        return {
          'success': false,
          'message': 'Sesi habis',
          'unauthorized': true
        };
      }

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {'success': false, 'message': data['message'] ?? 'Gagal'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ==========================================
  // PENGATURAN SEKOLAH (Tanpa Token)
  // ==========================================

  Future<Map<String, dynamic>> getSchoolSettings() async {
    try {
      // Endpoint GET /settings tanpa token sesuai spek
      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/settings'),
        headers: {'Accept': 'application/json'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return {'success': true, 'data': data['data']};
      } else {
        return {'success': false, 'message': 'Gagal mengambil pengaturan'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ==========================================
  // PRIVATE METHODS
  // ==========================================

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> _saveUserData(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }
}
