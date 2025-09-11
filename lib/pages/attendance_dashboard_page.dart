import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AttendanceDashboardPage extends StatefulWidget {
  const AttendanceDashboardPage({super.key});

  @override
  State<AttendanceDashboardPage> createState() => _AttendanceDashboardPageState();
}

class _AttendanceDashboardPageState extends State<AttendanceDashboardPage> {
  DateTime selectedDate = DateTime.now();
  String selectedGeofenceId = 'all';
  List<String> geofenceOptions = ['all'];
  Map<String, String> geofenceNames = {'all': 'All Locations'};

  @override
  void initState() {
    super.initState();
    _loadGeofences();
    _debugAttendanceData();
  }

  // Enhanced debug function to check data structure
  Future<void> _debugAttendanceData() async {
    try {
      final dateString = _formatDate(selectedDate);
      print('Debug: Looking for date: $dateString');

      // Check employees collection
      final employees = await FirebaseFirestore.instance
          .collection('employees')
          .get();

      print('Debug: Found ${employees.docs.length} employees');

      // Check what attendance data actually exists
      int totalAttendanceRecords = 0;
      for (var employeeDoc in employees.docs) {
        print('Debug: Checking employee: ${employeeDoc.id}');

        // First, get ALL attendance records for this employee (no date filter)
        final allAttendanceQuery = await employeeDoc.reference
            .collection('attendance')
            .limit(5)
            .get();

        print('Debug: Employee ${employeeDoc.id} has ${allAttendanceQuery.docs.length} total attendance records');

        if (allAttendanceQuery.docs.isNotEmpty) {
          print('Debug: Sample attendance documents for ${employeeDoc.id}:');
          for (var doc in allAttendanceQuery.docs) {
            final data = doc.data();
            print('  - Document ID: ${doc.id}');
            print('  - Date field: "${data['date']}" (type: ${data['date'].runtimeType})');
            print('  - Full data: $data');
          }
        }

        // FIXED: Check for specific date using document ID instead of date field
        final specificDateDoc = await employeeDoc.reference
            .collection('attendance')
            .doc(dateString)
            .get();

        if (specificDateDoc.exists) {
          totalAttendanceRecords++;
          print('Debug: Employee ${employeeDoc.id} has attendance record for $dateString');
          print('Debug: Data: ${specificDateDoc.data()}');
        }
      }

      print('Debug: Total attendance records found for $dateString: $totalAttendanceRecords');

      // Also check if there's a top-level attendance collection
      try {
        final topLevelAttendance = await FirebaseFirestore.instance
            .collection('attendance')
            .limit(3)
            .get();

        if (topLevelAttendance.docs.isNotEmpty) {
          print('Debug: Found ${topLevelAttendance.docs.length} documents in top-level attendance collection');
          for (var doc in topLevelAttendance.docs) {
            print('Debug: Top-level attendance document: ${doc.data()}');
          }
        } else {
          print('Debug: No top-level attendance collection found');
        }
      } catch (e) {
        print('Debug: Error checking top-level attendance: $e');
      }

    } catch (e) {
      print('Debug error: $e');
    }
  }

  Future<void> _loadGeofences() async {
    try {
      final geofencesSnapshot = await FirebaseFirestore.instance
          .collection('geofences')
          .get();

      setState(() {
        geofenceOptions = ['all'];
        geofenceNames = {'all': 'All Locations'};

        for (var doc in geofencesSnapshot.docs) {
          final data = doc.data();
          geofenceOptions.add(doc.id);
          geofenceNames[doc.id] = data['location_name'] ?? 'Unknown Location';
        }
      });
    } catch (e) {
      debugPrint('Error loading geofences: $e');
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '--';
    final time = timestamp.toDate();
    return DateFormat('HH:mm').format(time);
  }

  int _calculateTotalHours(Timestamp? checkIn, Timestamp? checkOut) {
    if (checkIn == null || checkOut == null) return 0;
    final duration = checkOut.toDate().difference(checkIn.toDate());
    return duration.inHours;
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(Duration(days: 1)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: const Color(0xFFE94560),
              onPrimary: Colors.white,
              surface: const Color(0xFF1A1A2E),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      _debugAttendanceData(); // Debug new date selection
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF1A1A2E),
            const Color(0xFF16213E),
          ],
        ),
      ),
      child: Column(
        children: [
          // Header with filters
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0F3460),
                  const Color(0xFF16213E),
                ],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(25),
                bottomRight: Radius.circular(25),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.analytics,
                      color: const Color(0xFFE94560),
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Attendance Dashboard',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Date and Location Filters
                Row(
                  children: [
                    // Date Picker
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _selectDate,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    color: const Color(0xFFE94560),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Date',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.white60,
                                          ),
                                        ),
                                        Text(
                                          DateFormat('dd MMM yyyy').format(selectedDate),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Location Dropdown
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withOpacity(0.2)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedGeofenceId,
                              isExpanded: true,
                              dropdownColor: const Color(0xFF16213E),
                              style: TextStyle(color: Colors.white),
                              icon: Icon(Icons.arrow_drop_down, color: Colors.white60),
                              onChanged: (String? newValue) {
                                setState(() {
                                  selectedGeofenceId = newValue!;
                                });
                              },
                              items: geofenceOptions.map<DropdownMenuItem<String>>((String value) {
                                return DropdownMenuItem<String>(
                                  value: value,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          color: const Color(0xFFE94560),
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            geofenceNames[value] ?? 'Unknown',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Add Debug Info Button (remove this in production)
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _debugAttendanceData,
                  child: Text('Debug Data'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Statistics Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _getAttendanceStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  print('StreamBuilder error: ${snapshot.error}');
                  return _buildStatsCards(0, 0, 0);
                }

                if (!snapshot.hasData) {
                  return _buildStatsCards(0, 0, 0);
                }

                print('StreamBuilder: Found ${snapshot.data!.length} documents');

                int totalEmployees = 0;
                int presentCount = 0;
                int absentCount = 0;

                for (var record in snapshot.data!) {
                  totalEmployees++;
                  final data = record['data'] as Map<String, dynamic>;
                  final status = data['status'] as String?;

                  if (status == 'Present') {
                    presentCount++;
                  } else {
                    absentCount++;
                  }
                }

                return _buildStatsCards(presentCount, totalEmployees, absentCount);
              },
            ),
          ),

          const SizedBox(height: 20),

          // Attendance Table
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.1),
                    Colors.white.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                  // Table Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFE94560).withOpacity(0.2),
                          Colors.transparent,
                        ],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Employee',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Check In',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Check Out',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Hours',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Status',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Table Content
                  Expanded(
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _getAttendanceStream(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                const Color(0xFFE94560),
                              ),
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          print('Table StreamBuilder error: ${snapshot.error}');
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error,
                                  size: 60,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Error loading data',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white60,
                                  ),
                                ),
                                Text(
                                  '${snapshot.error}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        }

                        print('Table: Found ${snapshot.data?.length ?? 0} documents');

                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.event_busy,
                                  size: 60,
                                  color: Colors.white30,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _isToday() ? 'No attendance records yet' : 'Holiday',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white60,
                                  ),
                                ),
                                Text(
                                  _isToday()
                                      ? 'Records will appear as employees check in'
                                      : 'No attendance recorded for this date',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Looking for date: ${_formatDate(selectedDate)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white38,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: snapshot.data!.length,
                          itemBuilder: (context, index) {
                            final attendanceRecord = snapshot.data![index];
                            return _buildAttendanceRow(attendanceRecord, index);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStatsCards(int present, int total, int absent) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Present',
            present.toString(),
            const Color(0xFF28A745),
            Icons.check_circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Total',
            total.toString(),
            const Color(0xFFE94560),
            Icons.people,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Absent',
            absent.toString(),
            const Color(0xFFDC3545),
            Icons.cancel,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withOpacity(0.1),
            color.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceRow(Map<String, dynamic> attendanceRecord, int index) {
    final data = attendanceRecord['data'] as Map<String, dynamic>;
    final employeeName = attendanceRecord['employeeName'] as String;
    final checkIn = data['check_in'] as Timestamp?;
    final checkOut = data['check_out'] as Timestamp?;
    final status = data['status'] as String? ?? 'Absent';

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: index.isEven
            ? Colors.white.withOpacity(0.05)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFE94560),
                        const Color(0xFFD63384),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    employeeName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatTime(checkIn),
              style: TextStyle(color: Colors.white70, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatTime(checkOut),
              style: TextStyle(color: Colors.white70, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              data['total_hours']?.toString() ?? '0',
              style: TextStyle(color: Colors.white70, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _getStatusColor(status).withOpacity(0.5),
                ),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: _getStatusColor(status),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'present':
        return const Color(0xFF28A745);
      case 'absent':
        return const Color(0xFFDC3545);
      case 'late':
        return const Color(0xFFFFC107);
      default:
        return Colors.white60;
    }
  }

  // FIXED: Updated method to use document IDs instead of date field filtering
  Stream<List<Map<String, dynamic>>> _getAttendanceStream() {
    final dateString = _formatDate(selectedDate);
    print('Getting attendance stream for date: $dateString');

    // Get all employees first, then check their attendance for the specific date
    return FirebaseFirestore.instance
        .collection('employees')
        .snapshots()
        .asyncMap((employeesSnapshot) async {
      List<Map<String, dynamic>> allAttendance = [];

      for (var employeeDoc in employeesSnapshot.docs) {
        try {
          final employeeData = employeeDoc.data();
          final employeeName = employeeData['name'] ?? 'Unknown';

          // FIXED: Get attendance document by date as document ID
          DocumentSnapshot attendanceDoc = await employeeDoc.reference
              .collection('attendance')
              .doc(dateString)
              .get();

          if (attendanceDoc.exists) {
            final attendanceData = attendanceDoc.data() as Map<String, dynamic>;

            // Apply geofence filter if not 'all'
            if (selectedGeofenceId == 'all' ||
                attendanceData['geofence_id'] == selectedGeofenceId) {

              allAttendance.add({
                'employeeName': employeeName,
                'employeeId': employeeDoc.id,
                'data': attendanceData,
              });
            }
          }
        } catch (e) {
          print('Error getting attendance for employee ${employeeDoc.id}: $e');
        }
      }

      return allAttendance;
    });
  }

  bool _isToday() {
    final today = DateTime.now();
    return selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;
  }
}


/*import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceDashboardPage extends StatefulWidget {
  final String geofenceId;

  const AttendanceDashboardPage({super.key, required this.geofenceId});

  @override
  State<AttendanceDashboardPage> createState() =>
      _AttendanceDashboardPageState();
}

class _AttendanceDashboardPageState extends State<AttendanceDashboardPage> {
  DateTime selectedDate = DateTime.now();

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '-';
    final date = timestamp.toDate().toLocal();
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _dateKey(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          children: [
            // Header with back + title
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.yellow),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        "LocationName",
                        style:
                        const TextStyle(color: Colors.white, fontSize: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 🔹 Summary Row (dynamic)
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('employees')
                  .where('geofence_id', isEqualTo: widget.geofenceId)
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final employees = snap.data!.docs;
                final total = employees.length;

                return FutureBuilder<List<bool>>(
                  future: Future.wait(employees.map((emp) async {
                    final attDoc = await FirebaseFirestore.instance
                        .collection('employees')
                        .doc(emp.id)
                        .collection('attendance')
                        .doc(_dateKey(selectedDate))
                        .get();

                    if (attDoc.exists) {
                      final data = attDoc.data() as Map<String, dynamic>?;
                      return data != null && data['check_in'] != null;
                    }
                    return false;
                  })),
                  builder: (context, attSnap) {
                    if (!attSnap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final presentCount =
                        attSnap.data!.where((p) => p).length;
                    final absentCount = total - presentCount;

                    return Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text("Present",
                                  style: TextStyle(color: Colors.white)),
                              Text("$presentCount",
                                  style: const TextStyle(
                                      color: Colors.yellow, fontSize: 18)),
                            ],
                          ),
                          Column(
                            children: [
                              const Text("Total",
                                  style: TextStyle(color: Colors.white)),
                              Text("$total",
                                  style: const TextStyle(
                                      color: Colors.yellow, fontSize: 18)),
                            ],
                          ),
                          Column(
                            children: [
                              const Text("Absent",
                                  style: TextStyle(color: Colors.white)),
                              Text("$absentCount",
                                  style: const TextStyle(
                                      color: Colors.yellow, fontSize: 18)),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),

            // Date Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow),
                  onPressed: () async {
                    DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2022),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedDate = picked;
                      });
                    }
                  },
                  child: const Text("Select Date",
                      style: TextStyle(color: Colors.black)),
                ),
                const SizedBox(width: 12),
                Text(
                  _dateKey(selectedDate),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // 🔹 Optimized Table (attendance fetched once per employee)
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('employees')
                    .where('geofence_id', isEqualTo: widget.geofenceId)
                    .snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final employees = snap.data!.docs;
                  if (employees.isEmpty) {
                    return const Center(
                      child: Text('No employees assigned to this geofence',
                          style: TextStyle(color: Colors.white)),
                    );
                  }

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                      MaterialStateProperty.all(Colors.amber),
                      columns: const [
                        DataColumn(label: Text("Name")),
                        DataColumn(label: Text("Check In")),
                        DataColumn(label: Text("Check Out")),
                        DataColumn(label: Text("Total Hours")),
                      ],
                      rows: employees.map((employee) {
                        final phone = employee.id;
                        final name = employee['name'] ?? phone;

                        return DataRow(
                          cells: [
                            DataCell(Text(name)),
                            DataCell(
                              FutureBuilder<DocumentSnapshot>(
                                future: FirebaseFirestore.instance
                                    .collection('employees')
                                    .doc(phone)
                                    .collection('attendance')
                                    .doc(_dateKey(selectedDate))
                                    .get(),
                                builder: (context, attSnap) {
                                  if (!attSnap.hasData ||
                                      !attSnap.data!.exists) {
                                    return const Text("-");
                                  }
                                  final att = attSnap.data!.data()
                                  as Map<String, dynamic>;

                                  final checkIn = _formatTime(
                                      att['check_in'] as Timestamp?);
                                  final checkOut = _formatTime(
                                      att['check_out'] as Timestamp?);
                                  final totalHours =
                                      att['total_hours']?.toString() ?? "-";

                                  return Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                    children: [
                                      SizedBox(width: 70, child: Text(checkIn)),
                                      SizedBox(width: 70, child: Text(checkOut)),
                                      SizedBox(
                                          width: 70, child: Text(totalHours)),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
*/