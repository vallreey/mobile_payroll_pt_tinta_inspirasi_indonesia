import 'package:supabase_flutter/supabase_flutter.dart';

class AccountApprovalPendingException extends StateError {
  AccountApprovalPendingException() : super('Akun menunggu persetujuan admin.');
}

class DashboardData {
  const DashboardData({
    required this.name,
    required this.role,
    required this.jobTitle,
    required this.isSuperAdmin,
    required this.activeEmployeeCount,
    required this.leaveBalance,
    required this.attendanceCount,
    required this.lateCount,
    required this.absentCount,
    required this.todayPresentCount,
    required this.todayAttendance,
    required this.recentAttendance,
    required this.pendingAttendanceApprovals,
    this.payrollNotifications = const [],
  });

  final String name;
  final String role;
  final String? jobTitle;
  final bool isSuperAdmin;
  final int activeEmployeeCount;
  final int leaveBalance;
  final int attendanceCount;
  final int lateCount;
  final int absentCount;
  final int todayPresentCount;
  final AttendanceRecord? todayAttendance;
  final List<AttendanceRecord> recentAttendance;
  final List<AttendanceRecord> pendingAttendanceApprovals;
  final List<PayrollNotificationRecord> payrollNotifications;

  int get notCheckedInCount {
    final remaining = activeEmployeeCount - todayPresentCount;
    return remaining < 0 ? 0 : remaining;
  }

  static Future<DashboardData> load() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final account = await client
        .from('tbl_pengguna')
        .select('id_pengguna,username,role,status,status_persetujuan')
        .eq('auth_id', user.id)
        .maybeSingle();

    if (account == null) {
      throw StateError('Profil akun Supabase tidak ditemukan di tbl_pengguna.');
    }
    if (account['status_persetujuan'] == 'pending') {
      throw AccountApprovalPendingException();
    }
    if (account['status'] != 'aktif' ||
        account['status_persetujuan'] != 'approved') {
      throw StateError('Akun tidak aktif atau status persetujuan ditolak.');
    }

    final userId = _intValue(account['id_pengguna']);
    if (userId == null) {
      throw StateError('ID pengguna tidak valid pada tbl_pengguna.');
    }

    final role = account['role'] as String? ?? 'karyawan';
    final isSuperAdmin = role == 'super_admin';
    final List<Map<String, dynamic>> employees;

    if (isSuperAdmin) {
      employees = await client
          .from('tbl_karyawan')
          .select('id_karyawan,nama_lengkap,status');
    } else {
      final employee = await client
          .from('tbl_karyawan')
          .select(
            'id_pengguna,id_karyawan,nama_lengkap,jabatan,sisa_cuti,status',
          )
          .eq('id_pengguna', userId)
          .maybeSingle();

      if (employee == null) {
        throw StateError('Data karyawan untuk akun ini tidak ditemukan.');
      }
      if (employee['status'] != 'aktif') {
        throw StateError('Status karyawan tidak aktif.');
      }
      employees = [employee];
    }

    final employeeNames = <int, String>{};
    Map<String, dynamic>? currentEmployee;
    for (final employee in employees) {
      final id = _intValue(employee['id_karyawan']);
      final employeeName = employee['nama_lengkap']?.toString();
      if (id != null && employeeName != null) {
        employeeNames[id] = employeeName;
      }
      if (!isSuperAdmin && _intValue(employee['id_pengguna']) == userId) {
        currentEmployee = employee;
      }
    }

    if (!isSuperAdmin) {
      currentEmployee ??= employees.first;
    }

    final employeeId = currentEmployee == null
        ? null
        : _intValue(currentEmployee['id_karyawan']);
    if (!isSuperAdmin && employeeId == null) {
      throw StateError('ID karyawan tidak valid.');
    }

    final now = DateTime.now();
    final startOfMonth = _dateKey(DateTime(now.year, now.month));
    final today = _dateKey(now);

    final List<Map<String, dynamic>> monthlyRows;
    if (isSuperAdmin) {
      monthlyRows = await client
          .from('v_rekap_absensi')
          .select(
            'id_karyawan,tahun,bulan,total_hadir,total_terlambat,total_alpha',
          )
          .eq('tahun', now.year)
          .eq('bulan', now.month);
    } else {
      monthlyRows = await client
          .from('v_rekap_absensi')
          .select(
            'id_karyawan,tahun,bulan,total_hadir,total_terlambat,total_alpha',
          )
          .eq('id_karyawan', employeeId!)
          .eq('tahun', now.year)
          .eq('bulan', now.month);
    }

    final List<Map<String, dynamic>> recentRows;
    if (isSuperAdmin) {
      recentRows = await client
          .from('tbl_absensi')
          .select('id_karyawan,tanggal,jam_masuk,jam_keluar,nama_lokasi,status')
          .gte('tanggal', startOfMonth)
          .lte('tanggal', today)
          .neq('status_persetujuan', 'rejected')
          .order('tanggal', ascending: false)
          .order('jam_masuk', ascending: false)
          .limit(3);
    } else {
      recentRows = await client
          .from('tbl_absensi')
          .select('id_karyawan,tanggal,jam_masuk,jam_keluar,nama_lokasi,status')
          .eq('id_karyawan', employeeId!)
          .gte('tanggal', startOfMonth)
          .lte('tanggal', today)
          .neq('status_persetujuan', 'rejected')
          .order('tanggal', ascending: false)
          .order('jam_masuk', ascending: false)
          .limit(3);
    }

    final List<Map<String, dynamic>> pendingAttendanceRows;
    if (isSuperAdmin) {
      pendingAttendanceRows = await client
          .from('tbl_absensi')
          .select('id_karyawan,tanggal,jam_masuk,jam_keluar,nama_lokasi,status')
          .eq('status_persetujuan', 'pending')
          .gte('tanggal', startOfMonth)
          .lte('tanggal', today)
          .order('tanggal', ascending: false)
          .order('jam_masuk', ascending: false)
          .limit(50);
    } else {
      pendingAttendanceRows = await client
          .from('tbl_absensi')
          .select('id_karyawan,tanggal,jam_masuk,jam_keluar,nama_lokasi,status')
          .eq('id_karyawan', employeeId!)
          .eq('status_persetujuan', 'pending')
          .gte('tanggal', startOfMonth)
          .lte('tanggal', today)
          .order('tanggal', ascending: false)
          .order('jam_masuk', ascending: false)
          .limit(50);
    }

    final List<Map<String, dynamic>> todayRows;
    if (isSuperAdmin) {
      todayRows = await client
          .from('tbl_absensi')
          .select('id_karyawan,status')
          .eq('tanggal', today)
          .neq('status_persetujuan', 'rejected');
    } else {
      todayRows = recentRows
          .where((row) => row['tanggal']?.toString() == today)
          .toList(growable: false);
    }

    final recentAttendance = recentRows
        .map(
          (row) => AttendanceRecord.fromMap(
            row,
            employeeName: employeeNames[_intValue(row['id_karyawan'])],
          ),
        )
        .toList(growable: false);
    AttendanceRecord? todayAttendance;
    if (!isSuperAdmin) {
      for (final record in recentAttendance) {
        if (record.date == today) {
          todayAttendance = record;
          break;
        }
      }
    }

    final List<Map<String, dynamic>> payrollNotificationRows;
    if (isSuperAdmin) {
      payrollNotificationRows = const [];
    } else {
      payrollNotificationRows = await client
          .from('tbl_notifikasi')
          .select('judul,pesan,created_at,is_read,url')
          .eq('id_pengguna', userId)
          .eq('tipe', 'penggajian')
          .order('created_at', ascending: false)
          .limit(20);
    }

    return DashboardData(
      name: isSuperAdmin
          ? account['username'] as String? ?? 'Super Admin'
          : currentEmployee?['nama_lengkap'] as String? ??
                account['username'] as String? ??
                'Karyawan',
      role: role,
      jobTitle: currentEmployee?['jabatan'] as String?,
      isSuperAdmin: isSuperAdmin,
      activeEmployeeCount: isSuperAdmin
          ? employees.where((employee) => employee['status'] == 'aktif').length
          : 1,
      leaveBalance: isSuperAdmin
          ? 0
          : _intValue(currentEmployee?['sisa_cuti']) ?? 0,
      attendanceCount: _sum(monthlyRows, 'total_hadir'),
      lateCount: _sum(monthlyRows, 'total_terlambat'),
      absentCount: _sum(monthlyRows, 'total_alpha'),
      todayPresentCount: todayRows.where((row) {
        final status = row['status'];
        return status == 'hadir' || status == 'terlambat';
      }).length,
      todayAttendance: todayAttendance,
      recentAttendance: recentAttendance,
      pendingAttendanceApprovals: pendingAttendanceRows
          .map(
            (row) => AttendanceRecord.fromMap(
              row,
              employeeName: employeeNames[_intValue(row['id_karyawan'])],
            ),
          )
          .toList(growable: false),
      payrollNotifications: payrollNotificationRows
          .map(PayrollNotificationRecord.fromMap)
          .toList(growable: false),
    );
  }

  static int _sum(List<Map<String, dynamic>> rows, String key) {
    return rows.fold(0, (total, row) => total + (_intValue(row[key]) ?? 0));
  }

  static String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }
}

class PayrollNotificationRecord {
  const PayrollNotificationRecord({
    required this.title,
    required this.message,
    required this.createdAt,
    required this.isRead,
    this.url,
  });

  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final String? url;

  factory PayrollNotificationRecord.fromMap(Map<String, dynamic> row) {
    final title = row['judul']?.toString();
    final message = row['pesan']?.toString();
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    if (title == null ||
        title.isEmpty ||
        message == null ||
        message.isEmpty ||
        createdAt == null) {
      throw const FormatException('Data notifikasi slip gaji tidak valid.');
    }
    return PayrollNotificationRecord(
      title: title,
      message: message,
      createdAt: createdAt,
      isRead: row['is_read'] == 1 || row['is_read'] == true,
      url: row['url']?.toString(),
    );
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.date,
    required this.checkIn,
    required this.checkOut,
    required this.location,
    required this.status,
    required this.employeeName,
  });

  final String date;
  final String checkIn;
  final String? checkOut;
  final String? location;
  final String status;
  final String? employeeName;

  factory AttendanceRecord.fromMap(
    Map<String, dynamic> row, {
    String? employeeName,
  }) {
    final checkOut = row['jam_keluar']?.toString();
    return AttendanceRecord(
      date: row['tanggal']?.toString() ?? '',
      checkIn: _formatTime(row['jam_masuk']?.toString()) ?? '—',
      checkOut: _formatTime(checkOut),
      location: row['nama_lokasi'] as String?,
      status: row['status']?.toString() ?? '',
      employeeName: employeeName,
    );
  }

  static String? _formatTime(String? value) {
    if (value == null || value.isEmpty) return null;
    return value.length >= 5 ? value.substring(0, 5) : value;
  }
}
