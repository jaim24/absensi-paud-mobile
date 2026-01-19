import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../services/data_service.dart';

class CalendarScreen extends StatefulWidget {
  @override
  _CalendarScreenState createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final DataService _dataService = DataService();
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  
  List<AttendanceRecord> _allRecords = [];
  Map<String, String> _attendanceMap = {}; // 'yyyy-MM-dd' -> 'hadir'/'terlambat'/'izin'

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final records = await _dataService.getHistory();
    final leaves = await _dataService.getLeaveRecords();
    
    Map<String, String> map = {};
    
    // Mark attendance days
    for (var record in records) {
      // For demo, we'll create some sample dates
      String dateKey = DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(Duration(days: records.indexOf(record))));
      map[dateKey] = record.isLate ? 'terlambat' : 'hadir';
    }
    
    // Mark leave days
    for (var leave in leaves) {
      String dateKey = leave.date;
      map[dateKey] = leave.type.toLowerCase(); // 'izin' or 'sakit'
    }

    setState(() {
      _allRecords = records;
      _attendanceMap = map;
    });
  }

  Color _getDateColor(DateTime day) {
    String dateKey = DateFormat('yyyy-MM-dd').format(day);
    String? status = _attendanceMap[dateKey];
    
    switch (status) {
      case 'hadir':
        return Colors.green;
      case 'terlambat':
        return Colors.orange;
      case 'izin':
        return Colors.blue;
      case 'sakit':
        return Colors.purple;
      default:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Kalender Absensi', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.teal,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Calendar Widget
          Container(
            margin: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
              ],
            ),
            child: TableCalendar(
              firstDay: DateTime.utc(2024, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              locale: 'id_ID',
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: Colors.teal.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: Colors.teal,
                  shape: BoxShape.circle,
                ),
              ),
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (context, day, focusedDay) {
                  Color bgColor = _getDateColor(day);
                  if (bgColor != Colors.transparent) {
                    return Container(
                      margin: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: bgColor.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: bgColor, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '${day.day}',
                          style: TextStyle(color: bgColor, fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  }
                  return null;
                },
              ),
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onFormatChanged: (format) {
                setState(() {
                  _calendarFormat = format;
                });
              },
            ),
          ),

          // Legend
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildLegend(Colors.green, 'Hadir'),
                _buildLegend(Colors.orange, 'Terlambat'),
                _buildLegend(Colors.blue, 'Izin'),
                _buildLegend(Colors.purple, 'Sakit'),
              ],
            ),
          ),

          SizedBox(height: 20),

          // Selected Day Info
          if (_selectedDay != null)
            Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 16),
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDay!),
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    _buildSelectedDayInfo(),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
        ),
        SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildSelectedDayInfo() {
    String dateKey = DateFormat('yyyy-MM-dd').format(_selectedDay!);
    String? status = _attendanceMap[dateKey];

    if (status == null) {
      return Center(
        child: Column(
          children: [
            Icon(Icons.event_busy, size: 48, color: Colors.grey),
            SizedBox(height: 8),
            Text('Tidak ada data absensi', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (status) {
      case 'hadir':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Hadir Tepat Waktu';
        break;
      case 'terlambat':
        statusColor = Colors.orange;
        statusIcon = Icons.warning;
        statusText = 'Hadir (Terlambat)';
        break;
      case 'izin':
        statusColor = Colors.blue;
        statusIcon = Icons.event_note;
        statusText = 'Izin';
        break;
      case 'sakit':
        statusColor = Colors.purple;
        statusIcon = Icons.local_hospital;
        statusText = 'Sakit';
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help;
        statusText = 'Unknown';
    }

    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(statusIcon, color: statusColor, size: 32),
        ),
        SizedBox(width: 16),
        Text(
          statusText,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: statusColor,
          ),
        ),
      ],
    );
  }
}
