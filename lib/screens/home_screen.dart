import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart'; // Tambahan untuk kamera
import '../services/location_service.dart';
import '../services/data_service.dart';
import '../services/api_service.dart';
import '../config/app_config.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'calendar_screen.dart';
import 'stats_screen.dart';
import 'leave_request_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final LocationService _locationService = LocationService();
  final DataService _dataService = DataService();

  String _statusMessage = "Mencari Lokasi...";
  Color _statusColor = Colors.grey;
  bool _canAbsent = false;
  double _currentDistance = 0.0;
  bool _isLoading = false;
  TeacherProfile? _profile;

  // Untuk jam realtime
  late Timer _timer;
  String _currentTime = '';
  String _currentDate = '';

  // Animasi
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _checkLocation();
    _updateTime();

    // Timer untuk update jam setiap detik
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      _updateTime();
    });

    // Animasi pulse untuk tombol absen
    _pulseController = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _updateTime() {
    setState(() {
      _currentTime = DateFormat('HH:mm:ss').format(DateTime.now());
      _currentDate =
          DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());
    });
  }

  Future<void> _loadProfile() async {
    final profile = await _dataService.getProfile();
    setState(() {
      _profile = profile;
    });
  }

  Future<void> _checkLocation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Gunakan fungsi baru yang membaca pengaturan dari SharedPreferences
      final result = await _locationService.checkDistanceToSchool();

      if (result.containsKey('error')) {
        throw Exception(result['error']);
      }

      double distance = result['distance'];
      bool inRange = result['isWithinRange'];

      setState(() {
        _currentDistance = distance;
        _canAbsent = inRange;
        _statusMessage = inRange
            ? "Anda di area sekolah (${distance.toStringAsFixed(0)}m)"
            : "Diluar jangkauan (${distance.toStringAsFixed(0)}m)";
        _statusColor = inRange ? Colors.green : Colors.red;
      });
    } catch (e) {
      setState(() {
        _statusMessage = "Error: ${e.toString()}";
        _statusColor = Colors.red;
        _canAbsent = false;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _performAbsensi() async {
    if (!_canAbsent) return;

    // 1. Ambil Foto Selfie
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 50, // Kompres agar tidak terlalu besar
        preferredCameraDevice: CameraDevice.front // Prioritas kamera depan
        );

    if (photo == null) {
      // User batal foto
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 2. Ambil Lokasi
      final position = await _locationService.getCurrentLocation();
      if (position == null) {
        throw Exception('Gagal mendapatkan lokasi');
      }

      final now = DateTime.now();
      final type = now.hour < 12 ? 'masuk' : 'pulang';

      // 3. Kirim ke server dengan Foto
      final apiService = ApiService();
      final result = await apiService.submitAttendance(
        type: type,
        latitude: position.latitude,
        longitude: position.longitude,
        imagePath: photo.path, // Kirim path foto
      );

      // Simpan juga ke lokal sebagai backup
      final record = AttendanceRecord(
        date: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now),
        time: DateFormat('HH:mm').format(now),
        type: type == 'masuk' ? 'Masuk' : 'Pulang',
        isLate: now.hour > 8,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      await _dataService.saveAttendance(record);

      // Tampilkan hasil
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Text("Berhasil Absen ${record.type}!"),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      } else {
        // Server gagal, tapi lokal tersimpan
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Tersimpan lokal. Server Gagal: ${result['message']}"),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 5),
        ));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Error Koneksi: $e"),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 5),
      ));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      drawer: _buildDrawer(),
      appBar: AppBar(
        title: Text(AppConfig.appName,
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.teal,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.history),
            onPressed: () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => HistoryScreen()));
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _checkLocation,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // User Card
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => ProfileScreen()));
                  },
                  child: Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.teal.shade400, Colors.teal.shade700],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.teal.withOpacity(0.3),
                              blurRadius: 10,
                              offset: Offset(0, 4))
                        ]),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.white,
                              child: Icon(Icons.person,
                                  size: 30, color: Colors.teal)),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Selamat Datang,",
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 12)),
                              Text(
                                _profile?.name ?? "Guru",
                                style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(_profile?.nip ?? "",
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: Colors.white70),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 24),

                // JAM DIGITAL
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        _currentTime,
                        style: GoogleFonts.outfit(
                          fontSize: 56,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal.shade700,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        _currentDate,
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 24),

                // ABSEN BUTTON
                ScaleTransition(
                  scale: _canAbsent
                      ? _pulseAnimation
                      : AlwaysStoppedAnimation(1.0),
                  child: GestureDetector(
                    onTap: _isLoading
                        ? null
                        : (_canAbsent ? _performAbsensi : null),
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              _canAbsent ? Colors.teal : Colors.grey.shade400,
                          boxShadow: [
                            BoxShadow(
                                color: (_canAbsent ? Colors.teal : Colors.grey)
                                    .withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 5)
                          ],
                          gradient: _canAbsent
                              ? LinearGradient(
                                  colors: [
                                      Colors.teal.shade400,
                                      Colors.teal.shade700
                                    ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight)
                              : null),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.fingerprint,
                              size: 60, color: Colors.white),
                          SizedBox(height: 8),
                          Text(
                            _isLoading ? "Mengecek..." : "TEKAN UNTUK\nABSEN",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                          )
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 20),

                // Indikator Status
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                      color: _statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _statusColor.withOpacity(0.5))),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on, size: 18, color: _statusColor),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _statusMessage,
                          style: TextStyle(
                              color: _statusColor, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),

                TextButton.icon(
                  onPressed: _checkLocation,
                  icon: Icon(Icons.refresh, size: 18),
                  label: Text("Refresh Lokasi"),
                ),

                SizedBox(height: 20),

                // Quick Menu Grid
                GridView.count(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    _buildQuickMenu(
                        Icons.calendar_month, "Kalender", Colors.blue, () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => CalendarScreen()));
                    }),
                    _buildQuickMenu(Icons.bar_chart, "Rekap", Colors.orange,
                        () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => StatsScreen()));
                    }),
                    _buildQuickMenu(Icons.event_note, "Izin", Colors.purple,
                        () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => LeaveRequestScreen()));
                    }),
                    _buildQuickMenu(Icons.history, "Riwayat", Colors.green, () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => HistoryScreen()));
                    }),
                  ],
                ),

                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickMenu(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade400, Colors.teal.shade700],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 35,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 40, color: Colors.teal),
                ),
                SizedBox(height: 12),
                Text(
                  _profile?.name ?? "Guru",
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
                Text(
                  _profile?.position ?? "",
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.home, color: Colors.teal),
            title: Text('Beranda'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: Icon(Icons.person, color: Colors.teal),
            title: Text('Profil Saya'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => ProfileScreen()));
            },
          ),
          ListTile(
            leading: Icon(Icons.calendar_month, color: Colors.teal),
            title: Text('Kalender Absensi'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => CalendarScreen()));
            },
          ),
          ListTile(
            leading: Icon(Icons.bar_chart, color: Colors.teal),
            title: Text('Rekap Kehadiran'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => StatsScreen()));
            },
          ),
          ListTile(
            leading: Icon(Icons.event_note, color: Colors.teal),
            title: Text('Pengajuan Izin/Sakit'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => LeaveRequestScreen()));
            },
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red),
            title: Text('Keluar', style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context); // Tutup drawer

              // 1. Hapus token API
              final apiService = ApiService();
              await apiService.logout();

              // 2. Hapus status Remember Me dan data profil lokal
              final dataService = DataService();
              await dataService.setRememberLogin(false, '');
              await dataService.clearAllData();

              // 3. Kembali ke Login Screen
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
