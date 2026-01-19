import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import '../services/data_service.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final DataService _dataService = DataService();

  double _schoolLatitude = -6.175110;
  double _schoolLongitude = 106.827220;
  double _maxDistance = 100.0;
  bool _rememberLogin = false;
  bool _isGettingLocation = false;

  final _latController = TextEditingController();
  final _longController = TextEditingController();
  final _distanceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _schoolLatitude = prefs.getDouble('school_lat') ?? -6.175110;
      _schoolLongitude = prefs.getDouble('school_long') ?? 106.827220;
      _maxDistance = prefs.getDouble('max_distance') ?? 100.0;
      _rememberLogin = prefs.getBool('remember_login') ?? false;

      _latController.text = _schoolLatitude.toString();
      _longController.text = _schoolLongitude.toString();
      _distanceController.text = _maxDistance.toStringAsFixed(0);
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(
        'school_lat', double.tryParse(_latController.text) ?? _schoolLatitude);
    await prefs.setDouble('school_long',
        double.tryParse(_longController.text) ?? _schoolLongitude);
    await prefs.setDouble('max_distance',
        double.tryParse(_distanceController.text) ?? _maxDistance);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('Pengaturan disimpan!'), backgroundColor: Colors.green),
    );
  }

  /// FITUR BARU: Ambil lokasi saat ini dan jadikan lokasi sekolah
  Future<void> _useCurrentLocation() async {
    setState(() {
      _isGettingLocation = true;
    });

    try {
      // Cek izin
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi ditolak permanen');
      }

      // Ambil lokasi
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _latController.text = position.latitude.toStringAsFixed(6);
        _longController.text = position.longitude.toStringAsFixed(6);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Lokasi saat ini berhasil diambil! Jangan lupa klik Simpan.'),
          backgroundColor: Colors.blue,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Gagal: ${e.toString()}'),
            backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        _isGettingLocation = false;
      });
    }
  }

  Future<void> _logout() async {
    await _dataService.setRememberLogin(false, '');
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _clearAllData() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus Semua Data?'),
        content: Text(
            'Tindakan ini akan menghapus semua riwayat absensi dan data profil.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _dataService.clearAllData();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text('Semua data dihapus'),
                    backgroundColor: Colors.red),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Pengaturan',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.teal,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Lokasi Sekolah', Icons.location_on),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  // TOMBOL BARU: Gunakan Lokasi Saya
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed:
                          _isGettingLocation ? null : _useCurrentLocation,
                      icon: _isGettingLocation
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(Icons.gps_fixed),
                      label: Text(_isGettingLocation
                          ? 'Mengambil lokasi...'
                          : 'Gunakan Lokasi Saya Sekarang'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue,
                        side: BorderSide(color: Colors.blue),
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),

                  Text(
                    'Atau masukkan koordinat manual:',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  SizedBox(height: 12),

                  TextField(
                    controller: _latController,
                    keyboardType: TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    decoration: InputDecoration(
                      labelText: 'Latitude',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      prefixIcon: Icon(Icons.my_location),
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: _longController,
                    keyboardType: TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                    decoration: InputDecoration(
                      labelText: 'Longitude',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      prefixIcon: Icon(Icons.my_location),
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: _distanceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Jarak Toleransi (meter)',
                      helperText: 'Contoh: 100 meter dari titik sekolah',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      prefixIcon: Icon(Icons.social_distance),
                      suffixText: 'm',
                    ),
                  ),
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveSettings,
                      icon: Icon(Icons.save),
                      label: Text('Simpan Pengaturan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            _buildSectionHeader('Akun', Icons.person),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text('Ingat Login'),
                    subtitle: Text('Tidak perlu login ulang'),
                    value: _rememberLogin,
                    onChanged: (value) async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('remember_login', value);
                      setState(() {
                        _rememberLogin = value;
                      });
                    },
                    activeColor: Colors.teal,
                  ),
                  Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.logout, color: Colors.orange),
                    title: Text('Keluar'),
                    trailing: Icon(Icons.chevron_right),
                    onTap: _logout,
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            _buildSectionHeader('Data', Icons.storage),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red.shade100),
              ),
              child: ListTile(
                leading: Icon(Icons.delete_forever, color: Colors.red),
                title: Text('Hapus Semua Data',
                    style: TextStyle(color: Colors.red)),
                trailing: Icon(Icons.chevron_right, color: Colors.red),
                onTap: _clearAllData,
              ),
            ),
            SizedBox(height: 32),
            Center(
                child:
                    Text('Versi 1.0.0', style: TextStyle(color: Colors.grey))),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.teal),
          SizedBox(width: 8),
          Text(title,
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.teal.shade700)),
        ],
      ),
    );
  }
}
