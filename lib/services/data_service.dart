import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// ===== MODEL ABSENSI =====
class AttendanceRecord {
  final String date;
  final String time;
  final String type; // 'Masuk' atau 'Pulang'
  final bool isLate;
  final double? latitude;
  final double? longitude;

  AttendanceRecord({
    required this.date,
    required this.time,
    required this.type,
    this.isLate = false,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toMap() => {
        'date': date,
        'time': time,
        'type': type,
        'isLate': isLate,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) =>
      AttendanceRecord(
        date: map['date'],
        time: map['time'],
        type: map['type'],
        isLate: map['isLate'] ?? false,
        latitude: map['latitude'],
        longitude: map['longitude'],
      );
}

// ===== MODEL IZIN/SAKIT =====
class LeaveRecord {
  final String id;
  final String date;
  final String type; // 'Izin' atau 'Sakit'
  final String reason;
  final String status; // 'Pending', 'Disetujui', 'Ditolak'

  LeaveRecord({
    required this.id,
    required this.date,
    required this.type,
    required this.reason,
    this.status = 'Pending',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date,
        'type': type,
        'reason': reason,
        'status': status,
      };

  factory LeaveRecord.fromMap(Map<String, dynamic> map) => LeaveRecord(
        id: map['id'],
        date: map['date'],
        type: map['type'],
        reason: map['reason'],
        status: map['status'] ?? 'Pending',
      );
}

// ===== MODEL PROFIL GURU =====
class TeacherProfile {
  final String nip;
  final String name;
  final String position;
  final String phone;
  final String email;

  TeacherProfile({
    required this.nip,
    required this.name,
    required this.position,
    this.phone = '',
    this.email = '',
  });

  Map<String, dynamic> toMap() => {
        'nip': nip,
        'name': name,
        'position': position,
        'phone': phone,
        'email': email,
      };

  factory TeacherProfile.fromMap(Map<String, dynamic> map) => TeacherProfile(
        nip: map['nip'] ?? '',
        name: map['name'] ?? '',
        position: map['position'] ?? '',
        phone: map['phone'] ?? '',
        email: map['email'] ?? '',
      );

  // Data dummy default
  factory TeacherProfile.dummy() => TeacherProfile(
        nip: '19800101 202301 1 001',
        name: 'Budi Santoso, S.Pd',
        position: 'Guru Kelas A1',
        phone: '081234567890',
        email: 'budi.santoso@sekolah.sch.id',
      );
}

// ===== DATA SERVICE =====
class DataService {
  static const String keyHistory = 'attendance_history';
  static const String keyLeaves = 'leave_records';
  static const String keyProfile = 'teacher_profile';
  static const String keyRememberLogin = 'remember_login';
  static const String keySavedNip = 'saved_nip';

  // ===== ABSENSI =====
  Future<void> saveAttendance(AttendanceRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(keyHistory) ?? [];
    history.add(jsonEncode(record.toMap()));
    await prefs.setStringList(keyHistory, history);
  }

  Future<List<AttendanceRecord>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(keyHistory) ?? [];
    return history
        .map((e) => AttendanceRecord.fromMap(jsonDecode(e)))
        .toList()
        .reversed
        .toList();
  }

  Future<Map<DateTime, List<AttendanceRecord>>> getAttendanceByDate() async {
    final history = await getHistory();
    Map<DateTime, List<AttendanceRecord>> result = {};

    for (var record in history) {
      // Parse date string ke DateTime (format: "Senin, 1 Januari 2026")
      try {
        // Simplified: just use today's date for demo
        DateTime date = DateTime.now();
        if (result[date] == null) {
          result[date] = [];
        }
        result[date]!.add(record);
      } catch (e) {
        // Skip invalid dates
      }
    }
    return result;
  }

  // ===== STATISTIK =====
  Future<Map<String, int>> getMonthlyStats() async {
    final history = await getHistory();
    int hadir = 0;
    int terlambat = 0;
    int izin = 0;
    int sakit = 0;

    // Hitung dari riwayat absensi
    for (var record in history) {
      if (record.type == 'Masuk') {
        hadir++;
        if (record.isLate) terlambat++;
      }
    }

    // Hitung dari izin/sakit
    final leaves = await getLeaveRecords();
    for (var leave in leaves) {
      if (leave.type == 'Izin') izin++;
      if (leave.type == 'Sakit') sakit++;
    }

    return {
      'hadir': hadir,
      'terlambat': terlambat,
      'izin': izin,
      'sakit': sakit,
    };
  }

  // ===== IZIN/SAKIT =====
  Future<void> saveLeaveRecord(LeaveRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> leaves = prefs.getStringList(keyLeaves) ?? [];
    leaves.add(jsonEncode(record.toMap()));
    await prefs.setStringList(keyLeaves, leaves);
  }

  Future<List<LeaveRecord>> getLeaveRecords() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> leaves = prefs.getStringList(keyLeaves) ?? [];
    return leaves
        .map((e) => LeaveRecord.fromMap(jsonDecode(e)))
        .toList()
        .reversed
        .toList();
  }

  // ===== PROFIL =====
  Future<void> saveProfile(TeacherProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyProfile, jsonEncode(profile.toMap()));
  }

  Future<TeacherProfile> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    String? data = prefs.getString(keyProfile);
    if (data != null) {
      return TeacherProfile.fromMap(jsonDecode(data));
    }
    return TeacherProfile.dummy();
  }

  // ===== REMEMBER LOGIN =====
  Future<void> setRememberLogin(bool value, String nip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyRememberLogin, value);
    if (value) {
      await prefs.setString(keySavedNip, nip);
    } else {
      await prefs.remove(keySavedNip);
    }
  }

  Future<String?> getSavedNip() async {
    final prefs = await SharedPreferences.getInstance();
    bool remember = prefs.getBool(keyRememberLogin) ?? false;
    if (remember) {
      return prefs.getString(keySavedNip);
    }
    return null;
  }

  // ===== CLEAR ALL DATA =====
  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
