import 'package:supabase_flutter/supabase_flutter.dart';

class EmployeePayrollSlip {
  const EmployeePayrollSlip({
    required this.id,
    required this.month,
    required this.year,
    required this.baseSalary,
    required this.allowances,
    required this.attendanceDeduction,
    required this.pph21,
    required this.bpjsTk,
    required this.bpjsKes,
    required this.netSalary,
    required this.status,
    required this.paymentDate,
    required this.slipSentAt,
  });

  final int id;
  final int month;
  final int year;
  final num baseSalary;
  final num allowances;
  final num attendanceDeduction;
  final num pph21;
  final num bpjsTk;
  final num bpjsKes;
  final num netSalary;
  final String status;
  final DateTime? paymentDate;
  final DateTime? slipSentAt;

  factory EmployeePayrollSlip.fromMap(Map<String, dynamic> row) {
    final id = _intValue(row['id_penggajian']);
    final month = _intValue(row['bulan']);
    final year = _intValue(row['tahun']);
    final status = row['status']?.toString();
    final rawPaymentDate = row['tanggal_bayar']?.toString();
    final paymentDate = rawPaymentDate == null || rawPaymentDate.isEmpty
        ? null
        : DateTime.tryParse(rawPaymentDate);
    final rawSlipSentAt = row['slip_sent_at']?.toString();
    final slipSentAt = rawSlipSentAt == null || rawSlipSentAt.isEmpty
        ? null
        : DateTime.tryParse(rawSlipSentAt);

    if (id == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        year == null ||
        year < 1 ||
        status == null ||
        !{'approved', 'paid'}.contains(status) ||
        (rawPaymentDate != null &&
            rawPaymentDate.isNotEmpty &&
            paymentDate == null) ||
        (rawSlipSentAt != null &&
            rawSlipSentAt.isNotEmpty &&
            slipSentAt == null)) {
      throw const FormatException('Data slip gaji tidak valid.');
    }

    return EmployeePayrollSlip(
      id: id,
      month: month,
      year: year,
      baseSalary: _amount(row['gaji_pokok'], 'gaji_pokok'),
      allowances: _amount(row['tunjangan'], 'tunjangan'),
      attendanceDeduction: _amount(row['potongan_absensi'], 'potongan_absensi'),
      pph21: _amount(row['pph21'], 'pph21'),
      bpjsTk: _amount(row['bpjs_tk'], 'bpjs_tk'),
      bpjsKes: _amount(row['bpjs_kes'], 'bpjs_kes'),
      netSalary: _amount(row['gaji_bersih'], 'gaji_bersih'),
      status: status,
      paymentDate: paymentDate,
      slipSentAt: slipSentAt,
    );
  }

  num get totalDeductions => attendanceDeduction + pph21 + bpjsTk + bpjsKes;
}

class EmployeePayrollRequest {
  const EmployeePayrollRequest({
    required this.id,
    required this.month,
    required this.year,
    required this.status,
    required this.createdAt,
    this.note,
    this.rejectionReason,
  });

  final int id;
  final int month;
  final int year;
  final String status;
  final DateTime createdAt;
  final String? note;
  final String? rejectionReason;

  factory EmployeePayrollRequest.fromMap(Map<String, dynamic> row) {
    final id = _intValue(row['id_pengajuan_penggajian']);
    final month = _intValue(row['bulan']);
    final year = _intValue(row['tahun']);
    final status = row['status']?.toString();
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    if (id == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        year == null ||
        status == null ||
        !{'pending', 'approved', 'rejected'}.contains(status) ||
        createdAt == null) {
      throw const FormatException('Data pengajuan gaji tidak valid.');
    }
    return EmployeePayrollRequest(
      id: id,
      month: month,
      year: year,
      status: status,
      createdAt: createdAt,
      note: row['catatan']?.toString(),
      rejectionReason: row['alasan_penolakan']?.toString(),
    );
  }
}

class EmployeePayrollData {
  static Future<List<EmployeePayrollSlip>> load() async {
    final client = Supabase.instance.client;
    final employeeId = await _loadCurrentEmployeeId(client);

    final rows = await client
        .from('tbl_penggajian')
        .select(
          'id_penggajian,bulan,tahun,gaji_pokok,tunjangan,potongan_absensi,'
          'pph21,bpjs_tk,bpjs_kes,gaji_bersih,status,tanggal_bayar,'
          'slip_sent_at',
        )
        .eq('id_karyawan', employeeId)
        .inFilter('status', ['approved', 'paid'])
        .not('slip_sent_at', 'is', null)
        .order('tahun', ascending: false)
        .order('bulan', ascending: false);

    return rows
        .map((row) => EmployeePayrollSlip.fromMap(row))
        .toList(growable: false);
  }

  static Future<EmployeePayrollRequest?> loadCurrentRequest() async {
    final client = Supabase.instance.client;
    final employeeId = await _loadCurrentEmployeeId(client);
    final now = DateTime.now();
    final rows = await client
        .from('tbl_pengajuan_penggajian')
        .select(
          'id_pengajuan_penggajian,bulan,tahun,catatan,status,created_at,'
          'alasan_penolakan',
        )
        .eq('id_karyawan', employeeId)
        .eq('bulan', now.month)
        .eq('tahun', now.year)
        .order('created_at', ascending: false)
        .order('id_pengajuan_penggajian', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    return EmployeePayrollRequest.fromMap(rows.first);
  }

  static Future<EmployeePayrollRequest> submitCurrentRequest({
    required String note,
  }) async {
    final client = Supabase.instance.client;
    final employeeId = await _loadCurrentEmployeeId(client);
    final employee = await client
        .from('tbl_karyawan')
        .select('gaji_pokok')
        .eq('id_karyawan', employeeId)
        .maybeSingle();
    final rawSalary = employee?['gaji_pokok'];
    final baseSalary = rawSalary is num
        ? rawSalary
        : num.tryParse(rawSalary?.toString() ?? '');
    if (baseSalary == null || baseSalary <= 0) {
      throw StateError(
        'Pengajuan hanya dapat dikirim jika gaji pokok sudah diatur.',
      );
    }
    final now = DateTime.now();
    final row = await client
        .from('tbl_pengajuan_penggajian')
        .insert({
          'id_karyawan': employeeId,
          'bulan': now.month,
          'tahun': now.year,
          'catatan': note.isEmpty ? null : note,
          'status': 'pending',
        })
        .select(
          'id_pengajuan_penggajian,bulan,tahun,catatan,status,created_at,'
          'alasan_penolakan',
        )
        .single();
    return EmployeePayrollRequest.fromMap(row);
  }

  static Future<int> _loadCurrentEmployeeId(SupabaseClient client) async {
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }
    final account = await client
        .from('tbl_pengguna')
        .select('id_pengguna,status,status_persetujuan')
        .eq('auth_id', user.id)
        .maybeSingle();
    final userId = _intValue(account?['id_pengguna']);
    if (userId == null ||
        account?['status'] != 'aktif' ||
        account?['status_persetujuan'] != 'approved') {
      throw StateError('Akun tidak memiliki akses ke payroll karyawan.');
    }
    final employee = await client
        .from('tbl_karyawan')
        .select('id_karyawan')
        .eq('id_pengguna', userId)
        .eq('status', 'aktif')
        .maybeSingle();
    final employeeId = _intValue(employee?['id_karyawan']);
    if (employeeId == null) {
      throw StateError('Data karyawan aktif tidak ditemukan.');
    }
    return employeeId;
  }
}

int? _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

num _amount(Object? value, String column) {
  final parsed = value is num ? value : num.tryParse(value?.toString() ?? '');
  if (parsed == null || parsed < 0) {
    throw FormatException('Nilai $column pada slip gaji tidak valid.');
  }
  return parsed;
}
