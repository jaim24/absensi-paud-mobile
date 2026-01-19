import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/data_service.dart';

class StatsScreen extends StatefulWidget {
  @override
  _StatsScreenState createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final DataService _dataService = DataService();
  Map<String, int> _stats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = await _dataService.getMonthlyStats();
    setState(() {
      _stats = stats;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    int total = (_stats['hadir'] ?? 0) + (_stats['izin'] ?? 0) + (_stats['sakit'] ?? 0);
    if (total == 0) total = 1; // Avoid division by zero

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Rekap Kehadiran', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.teal,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  // Bulan Ini
                  Text(
                    'Rekap Bulan Ini',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 20),

                  // Pie Chart
                  Container(
                    height: 200,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
                      ],
                    ),
                    child: (_stats['hadir'] ?? 0) == 0 && (_stats['izin'] ?? 0) == 0 && (_stats['sakit'] ?? 0) == 0
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.pie_chart_outline, size: 48, color: Colors.grey),
                                SizedBox(height: 8),
                                Text('Belum ada data', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          )
                        : PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 40,
                              sections: [
                                PieChartSectionData(
                                  value: (_stats['hadir'] ?? 0).toDouble(),
                                  color: Colors.green,
                                  title: '${_stats['hadir'] ?? 0}',
                                  radius: 50,
                                  titleStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                                PieChartSectionData(
                                  value: (_stats['terlambat'] ?? 0).toDouble(),
                                  color: Colors.orange,
                                  title: '${_stats['terlambat'] ?? 0}',
                                  radius: 50,
                                  titleStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                                PieChartSectionData(
                                  value: (_stats['izin'] ?? 0).toDouble(),
                                  color: Colors.blue,
                                  title: '${_stats['izin'] ?? 0}',
                                  radius: 50,
                                  titleStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                                PieChartSectionData(
                                  value: (_stats['sakit'] ?? 0).toDouble(),
                                  color: Colors.purple,
                                  title: '${_stats['sakit'] ?? 0}',
                                  radius: 50,
                                  titleStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                  ),

                  SizedBox(height: 20),

                  // Stats Cards Grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.3,
                    children: [
                      _buildStatCard(
                        icon: Icons.check_circle,
                        label: 'Hadir',
                        count: _stats['hadir'] ?? 0,
                        color: Colors.green,
                      ),
                      _buildStatCard(
                        icon: Icons.access_time,
                        label: 'Terlambat',
                        count: _stats['terlambat'] ?? 0,
                        color: Colors.orange,
                      ),
                      _buildStatCard(
                        icon: Icons.event_note,
                        label: 'Izin',
                        count: _stats['izin'] ?? 0,
                        color: Colors.blue,
                      ),
                      _buildStatCard(
                        icon: Icons.local_hospital,
                        label: 'Sakit',
                        count: _stats['sakit'] ?? 0,
                        color: Colors.purple,
                      ),
                    ],
                  ),

                  SizedBox(height: 20),

                  // Persentase Kehadiran
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.teal.shade400, Colors.teal.shade700],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Persentase Kehadiran',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '${((_stats['hadir'] ?? 0) / total * 100).toStringAsFixed(0)}%',
                          style: GoogleFonts.poppins(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (_stats['hadir'] ?? 0) / total,
                          backgroundColor: Colors.white24,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
            child: Icon(icon, color: color, size: 28),
          ),
          SizedBox(height: 8),
          Text(
            '$count',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
