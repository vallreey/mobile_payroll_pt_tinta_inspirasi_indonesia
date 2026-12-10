import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format.dart';
import '../core/supabase_config.dart';

class AttendanceOverview {
  final Map<String, dynamic> employee;
  final Map<String, dynamic>? today;
  final List<Map<String, dynamic>> weekly;
  final List<Map<String, dynamic>> recent;
  final Map<String, int> approvedLeaveDays;

  const AttendanceOverview({
    required this.employee,
    required this.today,
    required this.weekly,
    required this.recent,
    required this.approvedLeaveDays,
  });
}

class DashboardSnapshot {
  final String employeeName;
  final List<Map<String, dynamic>> todayAttendance;

  const DashboardSnapshot({
    required this.employeeName,
    required this.todayAttendance,
  });
}

class AttendanceService {
  static SupabaseClient get _client {
    if (!SupabaseConfig.isConfigured) {
      throw StateError(
        'Supabase belum dikonfigurasi. Ikuti docs/SUPABASE_SETUP.md.',
      );
    }
    return Supabase.instance.client;
  }

  static Future<int> _currentEmployeeId() async {
    final result = await _client.rpc('current_employee_id');
    if (result is! num) {
      throw StateError(
        'Akun ini belum terhubung ke data karyawan aktif di Supabase.',
      );
    }
    return result.toInt();
  }

  static Future<AttendanceOverview> getAttendanceOverview() async {
    final employeeId = await _currentEmployeeId();
    final employee = await _client
        .from('tbl_karyawan')
        .select()
        .eq('id_karyawan', employeeId)
        .single();

    final today = nowWib();
    final todayDate = _dateKey(today);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final weekRows = await _client
        .from('tbl_absensi')
        .select(
          'id_absensi, tanggal, jam_masuk, jam_keluar, status, '
          'status_persetujuan, mode_kerja, keterangan',
        )
        .eq('id_karyawan', employeeId)
        .gte('tanggal', _dateKey(monday))
        .lte('tanggal', todayDate)
        .order('tanggal');

    final todayRows = weekRows
        .where((row) => row['tanggal'] == todayDate)
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
    final leaveRows = await _client
        .from('tbl_izin_cuti')
        .select('jenis, total_hari')
        .eq('id_karyawan', employeeId)
        .eq('status', 'approved')
        .gte('tanggal_mulai', '${today.year}-01-01')
        .lte('tanggal_mulai', '${today.year}-12-31');

    final leaveDays = <String, int>{'izin': 0, 'cuti': 0, 'sakit': 0};
    for (final row in leaveRows) {
      final type = row['jenis'] as String;
      leaveDays[type] =
          (leaveDays[type] ?? 0) + (row['total_hari'] as num).toInt();
    }

    final recentRows = await _client
        .from('tbl_absensi')
        .select(
          'id_absensi, tanggal, jam_masuk, status, mode_kerja, keterangan',
        )
        .eq('id_karyawan', employeeId)
        .order('tanggal', ascending: false)
        .order('jam_masuk', ascending: false)
        .limit(5);

    return AttendanceOverview(
      employee: Map<String, dynamic>.from(employee),
      today: todayRows.isEmpty ? null : todayRows.first,
      weekly: weekRows.map((row) => Map<String, dynamic>.from(row)).toList(),
      recent: recentRows.map((row) => Map<String, dynamic>.from(row)).toList(),
      approvedLeaveDays: leaveDays,
    );
  }

  static Future<DashboardSnapshot> getDashboardSnapshot() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Silakan login untuk melihat ringkasan absensi.');
    }

    final profile = await _client
        .from('profiles')
        .select('full_name')
        .eq('id', user.id)
        .single();
    final todayDate = _dateKey(nowWib());
    final rows = await _client
        .from('tbl_absensi')
        .select(
          'id_absensi, id_karyawan, jam_masuk, jam_keluar, status, '
          'status_persetujuan, mode_kerja, tbl_karyawan(nama_lengkap)',
        )
        .eq('tanggal', todayDate)
        .order('jam_masuk', ascending: false)
        .limit(1000);

    return DashboardSnapshot(
      employeeName: profile['full_name'] as String,
      todayAttendance: rows.map((row) {
        final item = Map<String, dynamic>.from(row);
        final employee = item['tbl_karyawan'];
        item['nama_karyawan'] = employee is Map
            ? employee['nama_lengkap'] as String?
            : null;
        return item;
      }).toList(),
    );
  }

  static Future<Map<String, dynamic>> checkIn({
    required Uint8List photoBytes,
    required double latitude,
    required double longitude,
    String modeKerja = 'kantor',
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Silakan login sebelum mencatat absensi.');
    }

    final path = '${user.id}/${DateTime.now().microsecondsSinceEpoch}.jpg';
    await _client.storage
        .from('attendance-photos')
        .uploadBinary(
          path,
          photoBytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );

    try {
      final result = await _client.rpc(
        'record_attendance_check_in',
        params: {
          'p_foto_path': path,
          'p_lat_masuk': latitude,
          'p_long_masuk': longitude,
          'p_mode_kerja': modeKerja,
        },
      );
      if (result is! Map) {
        throw StateError('Supabase tidak mengembalikan catatan absensi.');
      }
      return Map<String, dynamic>.from(result);
    } catch (error, stackTrace) {
      try {
        await _client.storage.from('attendance-photos').remove([path]);
      } catch (cleanupError) {
        Error.throwWithStackTrace(
          StateError(
            'Check-in gagal: $error. Foto sementara belum dapat dihapus: '
            '$cleanupError',
          ),
          stackTrace,
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
