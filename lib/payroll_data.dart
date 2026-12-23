import 'package:supabase_flutter/supabase_flutter.dart';

import 'payroll_rules.dart';

class PayrollData {
  const PayrollData({
    required this.employees,
    required this.settings,
    required this.period,
    required this.results,
    required this.savedPayrolls,
    this.requests = const [],
  });

  final List<PayrollEmployee> employees;
  final PayrollSettings settings;
  final PayrollPeriod period;
  final List<PayrollResult> results;
  final Map<int, PayrollSavedRecord> savedPayrolls;
  final List<PayrollRequestRecord> requests;

  List<PayrollEmployee> get activeEmployees =>
      employees.where((employee) => employee.isActive).toList(growable: false);

  num get monthlyPayroll => results.fold(
    0,
    (total, result) => total + _includedPayrollAmount(result, result.net),
  );

  num get grossPayroll => results.fold(
    0,
    (total, result) => total + _includedPayrollAmount(result, result.gross),
  );

  num get totalDeductions => results.fold(
    0,
    (total, result) =>
        total + _includedPayrollAmount(result, result.totalDeductions),
  );

  int get employeesWithSalary =>
      activeEmployees.where((employee) => employee.hasSalary).length;

  int get employeesWithoutSalary =>
      activeEmployees.length - employeesWithSalary;

  num _includedPayrollAmount(PayrollResult result, num amount) =>
      result.employee.isActive || result.savedRecord != null ? amount : 0;

  static Future<PayrollData> load({required DateTime month}) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final account = await client
        .from('tbl_pengguna')
        .select('role,status,status_persetujuan')
        .eq('auth_id', user.id)
        .maybeSingle();
    if (account?['role'] != 'super_admin' ||
        account?['status'] != 'aktif' ||
        account?['status_persetujuan'] != 'approved') {
      throw StateError('Halaman penggajian hanya dapat diakses superadmin.');
    }

    final settingsRow = await client
        .from('tbl_pengaturan_aplikasi')
        .select('nilai')
        .eq('kunci', 'aturan_penggajian')
        .maybeSingle();
    if (settingsRow == null) {
      throw StateError(
        'Aturan penggajian belum tersimpan di Supabase. '
        'Pastikan migration dan data aturannya sudah diterapkan.',
      );
    }
    if (settingsRow['nilai'] is! Map) {
      throw const FormatException('Konfigurasi aturan penggajian tidak valid.');
    }
    final settings = PayrollSettings.fromJson(
      Map<String, dynamic>.from(settingsRow['nilai'] as Map),
    );
    _validateSettings(settings);

    final period = PayrollPeriod.forMonth(month, settings.cutoffDay);
    final employeeRows = await client
        .from('tbl_karyawan')
        .select(
          'id_karyawan,nama_lengkap,jabatan,id_departemen,gaji_pokok,status',
        )
        .order('nama_lengkap', ascending: true);
    final departmentRows = await client
        .from('tbl_departemen')
        .select('id_departemen,nama_departemen');

    final departments = <int, String>{};
    for (final row in departmentRows) {
      final id = _intValue(row['id_departemen']);
      final name = row['nama_departemen']?.toString();
      if (id != null && name != null) departments[id] = name;
    }

    final employees = employeeRows
        .map(
          (row) => PayrollEmployee(
            id:
                _intValue(row['id_karyawan']) ??
                (throw const FormatException('ID karyawan tidak valid.')),
            name: row['nama_lengkap']?.toString() ?? 'Tanpa nama',
            position: row['jabatan']?.toString(),
            department: departments[_intValue(row['id_departemen'])],
            baseSalary: _numValue(row['gaji_pokok']),
            status: row['status']?.toString() ?? '',
          ),
        )
        .toList(growable: false);

    final employeeIds = employees.map((employee) => employee.id).toList();
    final List<Map<String, dynamic>> attendanceRows = employeeIds.isEmpty
        ? const []
        : await client
              .from('tbl_absensi')
              .select(
                'id_karyawan,tanggal,jam_masuk,jam_keluar,status,status_persetujuan',
              )
              .inFilter('id_karyawan', employeeIds)
              .eq('status_persetujuan', 'approved')
              .gte('tanggal', _dateKey(period.start))
              .lte('tanggal', _dateKey(period.end));

    final attendanceByEmployee = <int, List<PayrollAttendance>>{};
    for (final row in attendanceRows) {
      final id = _intValue(row['id_karyawan']);
      final date = row['tanggal']?.toString();
      if (id == null || date == null || date.isEmpty) {
        throw const FormatException(
          'Data absensi memiliki ID karyawan atau tanggal yang tidak valid.',
        );
      }
      attendanceByEmployee
          .putIfAbsent(id, () => [])
          .add(
            PayrollAttendance(
              date: date,
              status: row['status']?.toString() ?? '',
              checkIn: row['jam_masuk']?.toString(),
              checkOut: row['jam_keluar']?.toString(),
              approvalStatus: row['status_persetujuan']?.toString(),
            ),
          );
    }

    if (employeeIds.isNotEmpty) {
      final leaveRows = await client
          .from('tbl_izin_cuti')
          .select('id_karyawan,jenis,tanggal_mulai,tanggal_selesai,status')
          .inFilter('id_karyawan', employeeIds)
          .eq('status', 'approved')
          .lte('tanggal_mulai', _dateKey(period.end))
          .gte('tanggal_selesai', _dateKey(period.start));

      for (final row in leaveRows) {
        final employeeId = _intValue(row['id_karyawan']);
        final start = DateTime.tryParse(row['tanggal_mulai']?.toString() ?? '');
        final end = DateTime.tryParse(row['tanggal_selesai']?.toString() ?? '');
        final leaveType = row['jenis']?.toString();
        if (employeeId == null ||
            start == null ||
            end == null ||
            leaveType == null ||
            leaveType.isEmpty) {
          throw const FormatException(
            'Data cuti memiliki karyawan, tanggal, atau jenis yang tidak valid.',
          );
        }

        final firstDay = start.isAfter(period.start) ? start : period.start;
        final lastDay = end.isBefore(period.end) ? end : period.end;
        for (
          var date = firstDay;
          !date.isAfter(lastDay);
          date = date.add(const Duration(days: 1))
        ) {
          if (date.weekday > DateTime.friday) continue;
          attendanceByEmployee
              .putIfAbsent(employeeId, () => [])
              .add(
                PayrollAttendance(
                  date: _dateKey(date),
                  status: leaveType,
                  checkIn: null,
                  checkOut: null,
                  approvalStatus: 'approved',
                ),
              );
        }
      }
    }

    final payrollRows = await client
        .from('tbl_penggajian')
        .select(
          'id_penggajian,id_karyawan,gaji_pokok,tunjangan,potongan_absensi,'
          'pph21,bpjs_tk,'
          'bpjs_kes,gaji_bersih,component_details,status,tanggal_bayar,'
          'slip_sent_at',
        )
        .eq('bulan', period.end.month)
        .eq('tahun', period.end.year);
    final savedPayrolls = <int, PayrollSavedRecord>{};
    for (final row in payrollRows) {
      final savedRecord = PayrollSavedRecord.fromMap(row);
      savedPayrolls[savedRecord.employeeId] = savedRecord;
    }
    final requestRows = await client
        .from('tbl_pengajuan_penggajian')
        .select(
          'id_pengajuan_penggajian,id_karyawan,bulan,tahun,catatan,created_at',
        )
        .eq('status', 'pending')
        .order('created_at', ascending: true)
        .limit(100);
    final requests = requestRows
        .map(PayrollRequestRecord.fromMap)
        .toList(growable: false);

    final results = employees
        .map(
          (employee) => PayrollResult.calculate(
            employee: employee,
            settings: settings,
            period: period,
            attendance: attendanceByEmployee[employee.id] ?? const [],
            savedRecord: savedPayrolls[employee.id],
          ),
        )
        .toList(growable: false);

    return PayrollData(
      employees: employees,
      settings: settings,
      period: period,
      results: results,
      savedPayrolls: savedPayrolls,
      requests: requests,
    );
  }

  static Future<int> savePayroll(PayrollData data) async {
    final client = Supabase.instance.client;
    await _requireSuperAdminAccount();
    final period = data.period;
    final existingRows = await client
        .from('tbl_penggajian')
        .select('id_karyawan')
        .eq('bulan', period.end.month)
        .eq('tahun', period.end.year);
    final existingIds = existingRows
        .map((row) => _intValue(row['id_karyawan']))
        .whereType<int>()
        .toSet();
    final now = DateTime.now().toUtc();
    final rows = data.results
        .where(
          (result) =>
              result.employee.isActive &&
              result.employee.hasSalary &&
              !existingIds.contains(result.employee.id),
        )
        .map(
          (result) =>
              _payrollRow(result, period, status: 'pending_approval', now: now),
        )
        .toList(growable: false);

    if (rows.isEmpty) return 0;
    final insertedRows = await client
        .from('tbl_penggajian')
        .upsert(
          rows,
          onConflict: 'id_karyawan,bulan,tahun',
          ignoreDuplicates: true,
        )
        .select('id_penggajian');
    return insertedRows.length;
  }

  static Future<int> approveManualPayrollRequest(int requestId) async {
    final client = Supabase.instance.client;
    final approverId = await _requireSuperAdminAccount();
    final request = await client
        .from('tbl_pengajuan_penggajian')
        .select('id_pengajuan_penggajian,id_karyawan,bulan,tahun,status')
        .eq('id_pengajuan_penggajian', requestId)
        .maybeSingle();
    if (request == null) {
      throw StateError('Pengajuan gaji karyawan tidak ditemukan.');
    }
    if (request['status'] != 'pending') {
      throw StateError('Pengajuan ini sudah diproses.');
    }

    final employeeId = _intValue(request['id_karyawan']);
    final month = _intValue(request['bulan']);
    final year = _intValue(request['tahun']);
    if (employeeId == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        year == null) {
      throw const FormatException('Periode pengajuan gaji tidak valid.');
    }

    final data = await load(month: DateTime(year, month));
    final savedRecord = data.savedPayrolls[employeeId];
    if (savedRecord != null) {
      if (savedRecord.status == 'approved' || savedRecord.status == 'paid') {
        await _decideManualPayrollRequest(
          requestId,
          status: 'approved',
          approverId: approverId,
        );
        return savedRecord.id;
      }
      if (savedRecord.status == 'pending_approval') {
        final now = DateTime.now().toUtc().toIso8601String();
        final updated = await client
            .from('tbl_penggajian')
            .update({
              'status': 'approved',
              'approved_by': approverId,
              'approved_at': now,
              'updated_at': now,
            })
            .eq('id_penggajian', savedRecord.id)
            .eq('status', 'pending_approval')
            .select('id_penggajian')
            .maybeSingle();
        if (updated == null) {
          throw StateError('Payroll berubah sebelum disetujui.');
        }
        await _decideManualPayrollRequest(
          requestId,
          status: 'approved',
          approverId: approverId,
        );
        return savedRecord.id;
      }
      throw StateError(
        'Payroll periode ini sudah ada dengan status ${savedRecord.status}.',
      );
    }

    final matchingResults = data.results
        .where((result) => result.employee.id == employeeId)
        .toList(growable: false);
    if (matchingResults.isEmpty) {
      throw StateError('Data karyawan untuk pengajuan ini tidak ditemukan.');
    }
    final result = matchingResults.single;
    if (!result.employee.isActive || !result.employee.hasSalary) {
      throw StateError(
        'Karyawan harus aktif dan memiliki gaji pokok di atas Rp0.',
      );
    }

    final now = DateTime.now().toUtc();
    final payrollRow = _payrollRow(
      result,
      data.period,
      status: 'approved',
      now: now,
      approvedBy: approverId,
    );
    final created = await client
        .from('tbl_penggajian')
        .insert(payrollRow)
        .select('id_penggajian')
        .single();
    final payrollId = _intValue(created['id_penggajian']);
    if (payrollId == null) {
      throw const FormatException('ID slip gaji yang dibuat tidak valid.');
    }

    await _decideManualPayrollRequest(
      requestId,
      status: 'approved',
      approverId: approverId,
    );
    return payrollId;
  }

  static Future<void> rejectManualPayrollRequest(
    int requestId, {
    required String reason,
  }) async {
    final approverId = await _requireSuperAdminAccount();
    await _decideManualPayrollRequest(
      requestId,
      status: 'rejected',
      approverId: approverId,
      reason: reason,
    );
  }

  static Future<void> _decideManualPayrollRequest(
    int requestId, {
    required String status,
    required int approverId,
    String? reason,
  }) async {
    final client = Supabase.instance.client;
    final now = DateTime.now().toUtc().toIso8601String();
    final updated = await client
        .from('tbl_pengajuan_penggajian')
        .update({
          'status': status,
          'diputuskan_oleh': approverId,
          'diputuskan_pada': now,
          'alasan_penolakan': reason,
        })
        .eq('id_pengajuan_penggajian', requestId)
        .eq('status', 'pending')
        .select('id_pengajuan_penggajian')
        .maybeSingle();
    if (updated == null) {
      throw StateError('Pengajuan gaji berubah atau sudah diproses.');
    }
  }

  static Map<String, dynamic> _payrollRow(
    PayrollResult result,
    PayrollPeriod period, {
    required String status,
    required DateTime now,
    int? approvedBy,
  }) {
    final earningComponents = result.earningComponents.fold<num>(
      0,
      (total, item) => total + item.amount,
    );
    final componentDeductions = result.deductionComponents.fold<num>(
      0,
      (total, item) => total + item.amount,
    );
    final payrollRow = <String, dynamic>{
      'id_karyawan': result.employee.id,
      'bulan': period.end.month,
      'tahun': period.end.year,
      'gaji_pokok': result.employee.baseSalary ?? 0,
      'tunjangan': result.mealAllowance + earningComponents,
      'potongan_absensi':
          result.absenceDeduction + result.mealDeductions + componentDeductions,
      'pph21': 0,
      'bpjs_tk': 0,
      'bpjs_kes': 0,
      'gaji_bersih': result.net,
      'component_details': {
        'period_start': _dateKey(period.start),
        'period_end': _dateKey(period.end),
        'pph21_configured': false,
        'bpjs_configured': false,
        'meal_allowance': result.mealAllowance,
        'meal_deductions': result.mealDeductions,
        'absence_deduction': result.absenceDeduction,
        'late_days': result.lateDays,
        'missing_punch_days': result.missingPunchDays,
        'half_day_days': result.halfDayDays,
        'absence_days': result.absenceDays,
        'approved_leave_days': result.approvedLeaveDays,
        'earning_components': result.earningComponents
            .map((item) => {'name': item.name, 'amount': item.amount})
            .toList(growable: false),
        'deduction_components': result.deductionComponents
            .map((item) => {'name': item.name, 'amount': item.amount})
            .toList(growable: false),
      },
      'status': status,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };
    if (approvedBy != null) {
      payrollRow['approved_by'] = approvedBy;
      payrollRow['approved_at'] = now.toIso8601String();
    }
    return payrollRow;
  }

  static Future<DateTime> markAsPaid(int payrollId) async {
    final client = Supabase.instance.client;
    await _requireSuperAdminAccount();
    final now = DateTime.now().toUtc();
    final updated = await client
        .from('tbl_penggajian')
        .update({
          'status': 'paid',
          'tanggal_bayar': _dateKey(now),
          'updated_at': now.toIso8601String(),
        })
        .eq('id_penggajian', payrollId)
        .eq('status', 'approved')
        .select('id_penggajian')
        .maybeSingle();
    if (updated == null) {
      throw StateError(
        'Slip harus berstatus disetujui sebelum ditandai sudah dibayar.',
      );
    }
    return now;
  }

  static Future<DateTime> sendSlipNotification(int payrollId) async {
    final client = Supabase.instance.client;
    await _requireSuperAdminAccount();
    final payroll = await client
        .from('tbl_penggajian')
        .select(
          'id_penggajian,id_karyawan,bulan,tahun,gaji_bersih,status,slip_sent_at',
        )
        .eq('id_penggajian', payrollId)
        .maybeSingle();
    if (payroll == null) {
      throw StateError('Slip gaji tidak ditemukan.');
    }
    final status = payroll['status']?.toString();
    if (status != 'approved' && status != 'paid') {
      throw StateError('Slip harus disetujui sebelum dapat dikirim.');
    }
    if (DateTime.tryParse(payroll['slip_sent_at']?.toString() ?? '') != null) {
      throw StateError('Slip gaji ini sudah dikirim ke karyawan.');
    }

    final employeeId = _intValue(payroll['id_karyawan']);
    final month = _intValue(payroll['bulan']);
    final year = _intValue(payroll['tahun']);
    if (employeeId == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        year == null) {
      throw const FormatException('Periode slip gaji tidak valid.');
    }

    final employee = await client
        .from('tbl_karyawan')
        .select('id_pengguna')
        .eq('id_karyawan', employeeId)
        .eq('status', 'aktif')
        .maybeSingle();
    final employeeUserId = _intValue(employee?['id_pengguna']);
    if (employeeUserId == null) {
      throw StateError('Akun aktif untuk karyawan ini tidak ditemukan.');
    }
    final notificationUrl = 'slip-gaji:$payrollId';
    final existingNotification = await client
        .from('tbl_notifikasi')
        .select('id_notifikasi')
        .eq('id_pengguna', employeeUserId)
        .eq('tipe', 'penggajian')
        .eq('url', notificationUrl)
        .maybeSingle();
    final sentAt = DateTime.now().toUtc();

    if (existingNotification == null) {
      await client.from('tbl_notifikasi').insert({
        'id_pengguna': employeeUserId,
        'judul': 'Slip Gaji ${_monthName(month)} $year',
        'pesan':
            'Slip gaji Anda telah diterbitkan. Gaji bersih '
            '${_formatPayrollCurrency(_numValue(payroll['gaji_bersih']) ?? 0)}. '
            'Buka menu Slip Gaji untuk melihat rinciannya.',
        'tipe': 'penggajian',
        'is_read': 0,
        'url': notificationUrl,
      });
    }

    final updated = await client
        .from('tbl_penggajian')
        .update({
          'slip_sent_at': sentAt.toIso8601String(),
          'updated_at': sentAt.toIso8601String(),
        })
        .eq('id_penggajian', payrollId)
        .inFilter('status', ['approved', 'paid'])
        .select('id_penggajian')
        .maybeSingle();
    if (updated == null) {
      throw StateError('Slip berubah sebelum status pengiriman tersimpan.');
    }
    return sentAt;
  }

  static Future<int> _requireSuperAdminAccount() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }
    final account = await client
        .from('tbl_pengguna')
        .select('id_pengguna,role,status,status_persetujuan')
        .eq('auth_id', user.id)
        .maybeSingle();
    if (account == null ||
        account['role'] != 'super_admin' ||
        account['status'] != 'aktif' ||
        account['status_persetujuan'] != 'approved') {
      throw StateError('Akun tidak memiliki akses penggajian.');
    }
    final id = _intValue(account['id_pengguna']);
    if (id == null) {
      throw StateError('ID superadmin tidak valid.');
    }
    return id;
  }

  static void _validateSettings(PayrollSettings settings) {
    if (settings.cutoffDay < 1 || settings.cutoffDay > 28) {
      throw const FormatException('Tanggal cutoff harus antara 1 dan 28.');
    }
    if (settings.leaveWorkdays < 1 || settings.leaveWorkdays > 31) {
      throw const FormatException(
        'Pembagi hari kerja cuti harus antara 1 dan 31.',
      );
    }
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static num? _numValue(Object? value) {
    if (value == null) return null;
    if (value is num && value >= 0) return value;
    final parsed = num.tryParse(value.toString());
    if (parsed != null && parsed >= 0) return parsed;
    throw const FormatException('Nilai gaji pokok tidak valid.');
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String _monthName(int month) => const [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ][month - 1];
}

class PayrollEmployee {
  const PayrollEmployee({
    required this.id,
    required this.name,
    required this.position,
    required this.department,
    required this.baseSalary,
    required this.status,
  });

  final int id;
  final String name;
  final String? position;
  final String? department;
  final num? baseSalary;
  final String status;

  bool get isActive => status == 'aktif';
  bool get hasSalary => baseSalary != null && baseSalary! > 0;
}

String _formatPayrollCurrency(num value) {
  final digits = value.round().toString();
  final buffer = StringBuffer('Rp');
  for (var index = 0; index < digits.length; index++) {
    buffer.write(digits[index]);
    final remaining = digits.length - index - 1;
    if (remaining > 0 && remaining % 3 == 0) buffer.write('.');
  }
  return buffer.toString();
}

class PayrollRequestRecord {
  const PayrollRequestRecord({
    required this.id,
    required this.employeeId,
    required this.month,
    required this.year,
    required this.submittedAt,
    this.note,
  });

  final int id;
  final int employeeId;
  final int month;
  final int year;
  final DateTime submittedAt;
  final String? note;

  factory PayrollRequestRecord.fromMap(Map<String, dynamic> row) {
    final id = PayrollData._intValue(row['id_pengajuan_penggajian']);
    final employeeId = PayrollData._intValue(row['id_karyawan']);
    final month = PayrollData._intValue(row['bulan']);
    final year = PayrollData._intValue(row['tahun']);
    final submittedAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    if (id == null ||
        employeeId == null ||
        month == null ||
        month < 1 ||
        month > 12 ||
        year == null ||
        submittedAt == null) {
      throw const FormatException('Data permintaan gaji tidak valid.');
    }
    return PayrollRequestRecord(
      id: id,
      employeeId: employeeId,
      month: month,
      year: year,
      submittedAt: submittedAt,
      note: row['catatan']?.toString(),
    );
  }
}

class PayrollSavedRecord {
  const PayrollSavedRecord({
    required this.id,
    required this.employeeId,
    required this.baseSalary,
    required this.allowances,
    required this.attendanceDeductions,
    required this.pph21,
    required this.bpjsTk,
    required this.bpjsKes,
    required this.netSalary,
    required this.status,
    this.paymentDate,
    this.slipSentAt,
  });

  final int id;
  final int employeeId;
  final num baseSalary;
  final num allowances;
  final num attendanceDeductions;
  final num pph21;
  final num bpjsTk;
  final num bpjsKes;
  final num netSalary;
  final String status;
  final DateTime? paymentDate;
  final DateTime? slipSentAt;

  num get grossSalary => baseSalary + allowances;

  num get totalDeductions => attendanceDeductions + pph21 + bpjsTk + bpjsKes;

  factory PayrollSavedRecord.fromMap(Map<String, dynamic> row) {
    final id = PayrollData._intValue(row['id_penggajian']);
    final employeeId = PayrollData._intValue(row['id_karyawan']);
    final status = row['status']?.toString();
    if (id == null || employeeId == null || status == null || status.isEmpty) {
      throw const FormatException('Data payroll tersimpan tidak valid.');
    }

    num requiredAmount(String column) {
      final amount = PayrollData._numValue(row[column]);
      if (amount == null) {
        throw FormatException('Kolom payroll $column tidak valid.');
      }
      return amount;
    }

    return PayrollSavedRecord(
      id: id,
      employeeId: employeeId,
      baseSalary: requiredAmount('gaji_pokok'),
      allowances: requiredAmount('tunjangan'),
      attendanceDeductions: requiredAmount('potongan_absensi'),
      pph21: requiredAmount('pph21'),
      bpjsTk: requiredAmount('bpjs_tk'),
      bpjsKes: requiredAmount('bpjs_kes'),
      netSalary: requiredAmount('gaji_bersih'),
      status: status,
      paymentDate: DateTime.tryParse(row['tanggal_bayar']?.toString() ?? ''),
      slipSentAt: DateTime.tryParse(row['slip_sent_at']?.toString() ?? ''),
    );
  }
}

class PayrollResult {
  const PayrollResult({
    required this.employee,
    required this.lateDays,
    required this.missingPunchDays,
    required this.halfDayDays,
    required this.absenceDays,
    required this.approvedLeaveDays,
    required this.mealAllowance,
    required this.mealDeductions,
    required this.absenceDeduction,
    required this.earningComponents,
    required this.deductionComponents,
    this.savedRecord,
  });

  final PayrollEmployee employee;
  final int lateDays;
  final int missingPunchDays;
  final int halfDayDays;
  final int absenceDays;
  final int approvedLeaveDays;
  final num mealAllowance;
  final num mealDeductions;
  final num absenceDeduction;
  final List<PayrollComponentAmount> earningComponents;
  final List<PayrollComponentAmount> deductionComponents;
  final PayrollSavedRecord? savedRecord;

  num get gross =>
      savedRecord?.grossSalary ??
      (!employee.isActive
          ? 0
          : (employee.baseSalary ?? 0) +
                mealAllowance +
                earningComponents.fold(
                  0,
                  (total, item) => total + item.amount,
                ));

  num get totalDeductions =>
      savedRecord?.totalDeductions ??
      (absenceDeduction +
          mealDeductions +
          deductionComponents.fold(0, (total, item) => total + item.amount));

  num get net => savedRecord?.netSalary ?? _calculatedNet;

  num get _calculatedNet {
    final result = gross - totalDeductions;
    return result < 0 ? 0 : result;
  }

  factory PayrollResult.calculate({
    required PayrollEmployee employee,
    required PayrollSettings settings,
    required PayrollPeriod period,
    required List<PayrollAttendance> attendance,
    PayrollSavedRecord? savedRecord,
  }) {
    if (!employee.isActive) {
      return PayrollResult(
        employee: employee,
        lateDays: 0,
        missingPunchDays: 0,
        halfDayDays: 0,
        absenceDays: 0,
        approvedLeaveDays: 0,
        mealAllowance: 0,
        mealDeductions: 0,
        absenceDeduction: 0,
        earningComponents: const [],
        deductionComponents: const [],
        savedRecord: savedRecord,
      );
    }

    final approvedAttendance = attendance
        .where((row) => row.isApproved)
        .toList(growable: false);
    final approvedLeaveDates = approvedAttendance
        .where((row) => row.isApprovedLeave)
        .map((row) => row.date)
        .toSet();
    int uniqueDays(bool Function(PayrollAttendance) predicate) =>
        approvedAttendance
            .where(predicate)
            .map((row) => row.date)
            .toSet()
            .length;
    final lateDays = uniqueDays((row) => row.isLate);
    final missingPunchDays = uniqueDays((row) => row.hasMissingPunch);
    final halfDayDays = uniqueDays((row) => row.isHalfDay);
    final absenceDays = uniqueDays(
      (row) => row.isAbsent && !approvedLeaveDates.contains(row.date),
    );
    final approvedLeaveDays = approvedLeaveDates.length;
    final mealAllowance = period.weekdays * settings.mealDailyAmount;
    final mealDeductions =
        lateDays * settings.mealLateDeduction +
        missingPunchDays * settings.mealMissingPunchDeduction +
        halfDayDays * settings.mealHalfDayDeduction +
        approvedLeaveDays * settings.mealLeaveDeduction;
    final absenceDeduction = employee.baseSalary == null
        ? 0
        : employee.baseSalary! / settings.leaveWorkdays * absenceDays;

    final componentAmounts = settings.components.map((component) {
      final amount = component.calculate(
        lateDays: lateDays,
        absenceDays: absenceDays,
      );
      return PayrollComponentAmount(
        name: component.name,
        category: component.category,
        amount: amount,
      );
    });

    return PayrollResult(
      employee: employee,
      lateDays: lateDays,
      missingPunchDays: missingPunchDays,
      halfDayDays: halfDayDays,
      absenceDays: absenceDays,
      approvedLeaveDays: approvedLeaveDays,
      mealAllowance: mealAllowance,
      mealDeductions: mealDeductions,
      absenceDeduction: absenceDeduction,
      earningComponents: componentAmounts
          .where((item) => item.category == PayrollCategory.earning)
          .toList(growable: false),
      deductionComponents: componentAmounts
          .where((item) => item.category == PayrollCategory.deduction)
          .toList(growable: false),
      savedRecord: savedRecord,
    );
  }
}

class PayrollComponentAmount {
  const PayrollComponentAmount({
    required this.name,
    required this.category,
    required this.amount,
  });

  final String name;
  final PayrollCategory category;
  final num amount;
}
