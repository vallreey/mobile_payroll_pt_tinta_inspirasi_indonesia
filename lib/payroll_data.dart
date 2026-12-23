import 'package:supabase_flutter/supabase_flutter.dart';

import 'payroll_rules.dart';

class PayrollData {
  const PayrollData({
    required this.employees,
    required this.settings,
    required this.period,
    required this.results,
    required this.rulesConfigured,
  });

  final List<PayrollEmployee> employees;
  final PayrollSettings settings;
  final PayrollPeriod period;
  final List<PayrollResult> results;
  final bool rulesConfigured;

  List<PayrollEmployee> get activeEmployees =>
      employees.where((employee) => employee.isActive).toList(growable: false);

  num get monthlyPayroll => results.fold(
    0,
    (total, result) => total + (result.employee.isActive ? result.net : 0),
  );

  num get grossPayroll => results.fold(
    0,
    (total, result) => total + (result.employee.isActive ? result.gross : 0),
  );

  num get totalDeductions => results.fold(
    0,
    (total, result) =>
        total + (result.employee.isActive ? result.totalDeductions : 0),
  );

  int get employeesWithSalary =>
      activeEmployees.where((employee) => employee.hasSalary).length;

  int get employeesWithoutSalary =>
      activeEmployees.length - employeesWithSalary;

  static Future<PayrollData> load({required DateTime month}) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final account = await client
        .from('tbl_pengguna')
        .select('role')
        .eq('auth_id', user.id)
        .maybeSingle();
    if (account?['role'] != 'super_admin') {
      throw StateError('Halaman penggajian hanya dapat diakses superadmin.');
    }

    PayrollSettings settings;
    var rulesConfigured = true;
    try {
      final settingsRow = await client
          .from('tbl_aturan_penggajian')
          .select('konfigurasi')
          .eq('id', 1)
          .maybeSingle();
      if (settingsRow == null) {
        rulesConfigured = false;
        settings = PayrollSettings.defaults;
      } else if (settingsRow['konfigurasi'] is Map) {
        settings = PayrollSettings.fromJson(
          Map<String, dynamic>.from(settingsRow['konfigurasi'] as Map),
        );
      } else {
        throw const FormatException(
          'Konfigurasi aturan penggajian tidak valid.',
        );
      }
    } on PostgrestException catch (error) {
      if (!isMissingRulesSchemaError(error)) rethrow;
      rulesConfigured = false;
      settings = PayrollSettings.defaults;
    }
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
    final List<Map<String, dynamic>> attendanceRows;
    if (employeeIds.isEmpty || !rulesConfigured) {
      attendanceRows = const [];
    } else {
      attendanceRows = await client
          .from('tbl_absensi')
          .select(
            'id_karyawan,tanggal,jam_masuk,jam_keluar,status,status_persetujuan',
          )
          .inFilter('id_karyawan', employeeIds)
          .gte('tanggal', _dateKey(period.start))
          .lte('tanggal', _dateKey(period.end));
    }

    final attendanceByEmployee = <int, List<PayrollAttendance>>{};
    for (final row in attendanceRows) {
      final id = _intValue(row['id_karyawan']);
      final date = row['tanggal']?.toString();
      if (id == null || date == null || date.isEmpty) {
        throw const FormatException(
          'Data absensi memiliki ID karyawan atau tanggal yang tidak valid.',
        );
      }
      if (row['status_persetujuan']?.toString().toLowerCase() == 'rejected') {
        continue;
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

    final results = employees
        .map(
          (employee) => PayrollResult.calculate(
            employee: employee,
            settings: settings,
            period: period,
            attendance: attendanceByEmployee[employee.id] ?? const [],
          ),
        )
        .toList(growable: false);

    return PayrollData(
      employees: employees,
      settings: settings,
      period: period,
      results: results,
      rulesConfigured: rulesConfigured,
    );
  }

  static bool isMissingRulesSchemaError(PostgrestException error) {
    final message = '${error.message} ${error.details}'.toLowerCase();
    final mentionsRulesTable = message.contains('tbl_aturan_penggajian');
    return error.code == 'PGRST205' ||
        error.code == '42P01' ||
        (mentionsRulesTable &&
            (error.code == '404' ||
                error.code == '42703' ||
                message.contains('pgrst205') ||
                message.contains('could not find the table')));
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
    if (value is num) return value;
    final parsed = num.tryParse(value.toString());
    if (parsed != null && parsed >= 0) return parsed;
    throw const FormatException('Nilai gaji pokok tidak valid.');
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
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

  num get gross => !employee.isActive
      ? 0
      : (employee.baseSalary ?? 0) +
            mealAllowance +
            earningComponents.fold(0, (total, item) => total + item.amount);

  num get totalDeductions =>
      absenceDeduction +
      mealDeductions +
      deductionComponents.fold(0, (total, item) => total + item.amount);

  num get net {
    final result = gross - totalDeductions;
    return result < 0 ? 0 : result;
  }

  factory PayrollResult.calculate({
    required PayrollEmployee employee,
    required PayrollSettings settings,
    required PayrollPeriod period,
    required List<PayrollAttendance> attendance,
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
      );
    }

    final approvedLeaveDates = attendance
        .where((row) => row.isApprovedLeave)
        .map((row) => row.date)
        .toSet();
    int uniqueDays(bool Function(PayrollAttendance) predicate) =>
        attendance.where(predicate).map((row) => row.date).toSet().length;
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
