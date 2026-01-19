import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class HistoryScreen extends StatefulWidget {
  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _history = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final result = await _apiService.getAttendanceHistory();

    if (result['success'] == true) {
      setState(() {
        _history = result['data'];
        _isLoading = false;
      });
    } else {
      if (result['unauthorized'] == true) {
        // Redirect ke login jika session expired (sudah dihandle di ApiService logout, tapi UI perlu pop)
        Navigator.of(context).popUntil((route) => route.isFirst);
        // Login screen biasanya di root, atau trigger navigasi ke login
      }

      setState(() {
        _errorMessage = result['message'] ?? 'Gagal memuat data';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Riwayat Absensi',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.teal,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red),
                    SizedBox(height: 16),
                    Text(_errorMessage),
                    TextButton(
                        onPressed: _loadHistory, child: Text("Coba Lagi"))
                  ],
                ))
              : _history.isEmpty
                  ? Center(child: Text("Belum ada riwayat absensi"))
                  : ListView.separated(
                      padding: EdgeInsets.all(16),
                      itemCount: _history.length,
                      separatorBuilder: (c, i) => SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _history[index];
                        return _buildHistoryItem(item);
                      },
                    ),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> item) {
    final isLate = item['is_late'] == true || item['status'] == 'terlambat';
    final isMasuk = item['type'] == 'masuk';

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)
        ],
        border: Border(
            left: BorderSide(
                color: isLate
                    ? Colors.orange
                    : (isMasuk ? Colors.green : Colors.blue),
                width: 5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['date'] ?? '-',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500, color: Colors.grey[700]),
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    isMasuk ? Icons.login : Icons.logout,
                    size: 16,
                    color: isMasuk ? Colors.green : Colors.blue,
                  ),
                  SizedBox(width: 8),
                  Text(
                    (item['type'] ?? '').toString().toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isMasuk ? Colors.green : Colors.blue,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item['time'] ?? '--:--',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.bold),
              ),
              if (isLate)
                Container(
                  margin: EdgeInsets.only(top: 4),
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text("Terlambat",
                      style: TextStyle(
                          color: Colors.orange,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
