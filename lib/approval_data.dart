import 'package:supabase_flutter/supabase_flutter.dart';

enum ApprovalCategory {
  leave('Izin & Cuti'),
  attendance('Absensi'),
  payroll('Penggajian'),
  account('Akun Baru');

  const ApprovalCategory(this.label);
  final String label;
}

enum ApprovalStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  const ApprovalStatus(this.label);
  final String label;

  String get dbValue => name;

  static ApprovalStatus fromRaw(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'approved' || 'paid' || 'disetujui' || 'setuju' => ApprovalStatus.approved,
      'rejected' || 'ditolak' || 'tolak' => ApprovalStatus.rejected,
      _ => ApprovalStatus.pending,
    };
  }
}

class ApprovalRecord {
  const ApprovalRecord({
    required this.id,
    required this.sourceId,
    required this.category,
    required this.status,
    required this.employeeName,
    required this.title,
    required this.subtitle,
    required this.submittedAt,
    required this.canAct,
    this.employeeId,
    this.userId,
    this.employeeNik,
    this.employeePosition,
    this.departmentName,
    this.employeePhotoUrl,
    this.supervisorName,
    this.remainingLeaveQuota,
    this.startDate,
    this.endDate,
    this.durationDays,
    this.leaveTypeRaw,
    this.leaveSubType,
    this.leaveCategoryId,
    this.leaveCategoryName,
    this.deductsLeaveQuota,
    this.reason,
    this.attachmentUrl,
    this.checkIn,
    this.checkOut,
    this.attendanceLocation,
    this.attendanceStatus,
    this.attendancePhotoUrl,
    this.payrollMonth,
    this.payrollYear,
    this.payrollBaseSalary,
    this.payrollAllowance,
    this.payrollAttendanceDeduction,
    this.payrollPph21,
    this.payrollBpjsTk,
    this.payrollBpjsKes,
    this.payrollNetSalary,
    this.payrollRawStatus,
    this.payrollPayDate,
    this.accountUsername,
    this.accountEmail,
    this.accountRole,
    this.approverName,
    this.approvedAt,
    this.approvalNote,
  });

  final String id;
  final int sourceId;
  final ApprovalCategory category;
  final ApprovalStatus status;
  final String employeeName;
  final String title;
  final String subtitle;
  final DateTime submittedAt;
  final bool canAct;

  final int? employeeId;
  final int? userId;
  final String? employeeNik;
  final String? employeePosition;
  final String? departmentName;
  final String? employeePhotoUrl;
  final String? supervisorName;
  final int? remainingLeaveQuota;

  // Leave (tbl_izin_cuti + tbl_kategori_izin_cuti)
  final String? startDate;
  final String? endDate;
  final int? durationDays;
  final String? leaveTypeRaw;
  final String? leaveSubType;
  final int? leaveCategoryId;
  final String? leaveCategoryName;
  final bool? deductsLeaveQuota;
  final String? reason;
  final String? attachmentUrl;

  // Attendance (tbl_absensi)
  final String? checkIn;
  final String? checkOut;
  final String? attendanceLocation;
  final String? attendanceStatus;
  final String? attendancePhotoUrl;

  // Payroll (tbl_penggajian)
  final int? payrollMonth;
  final int? payrollYear;
  final num? payrollBaseSalary;
  final num? payrollAllowance;
  final num? payrollAttendanceDeduction;
  final num? payrollPph21;
  final num? payrollBpjsTk;
  final num? payrollBpjsKes;
  final num? payrollNetSalary;
  final String? payrollRawStatus;
  final String? payrollPayDate;

  // Account (tbl_pengguna)
  final String? accountUsername;
  final String? accountEmail;
  final String? accountRole;

  final String? approverName;
  final DateTime? approvedAt;
  final String? approvalNote;

  String get initials {
    final parts = employeeName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TI';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  ApprovalRecord copyWith({
    ApprovalStatus? status,
    bool? canAct,
    String? approverName,
    DateTime? approvedAt,
    String? approvalNote,
  }) {
    return ApprovalRecord(
      id: id,
      sourceId: sourceId,
      category: category,
      status: status ?? this.status,
      employeeName: employeeName,
      title: title,
      subtitle: subtitle,
      submittedAt: submittedAt,
      canAct: canAct ?? this.canAct,
      employeeId: employeeId,
      userId: userId,
      employeeNik: employeeNik,
      employeePosition: employeePosition,
      departmentName: departmentName,
      employeePhotoUrl: employeePhotoUrl,
      supervisorName: supervisorName,
      remainingLeaveQuota: remainingLeaveQuota,
      startDate: startDate,
      endDate: endDate,
      durationDays: durationDays,
      leaveTypeRaw: leaveTypeRaw,
      leaveSubType: leaveSubType,
      leaveCategoryId: leaveCategoryId,
      leaveCategoryName: leaveCategoryName,
      deductsLeaveQuota: deductsLeaveQuota,
      reason: reason,
      attachmentUrl: attachmentUrl,
      checkIn: checkIn,
      checkOut: checkOut,
      attendanceLocation: attendanceLocation,
      attendanceStatus: attendanceStatus,
      attendancePhotoUrl: attendancePhotoUrl,
      payrollMonth: payrollMonth,
      payrollYear: payrollYear,
      payrollBaseSalary: payrollBaseSalary,
      payrollAllowance: payrollAllowance,
      payrollAttendanceDeduction: payrollAttendanceDeduction,
      payrollPph21: payrollPph21,
      payrollBpjsTk: payrollBpjsTk,
      payrollBpjsKes: payrollBpjsKes,
      payrollNetSalary: payrollNetSalary,
      payrollRawStatus: payrollRawStatus,
      payrollPayDate: payrollPayDate,
      accountUsername: accountUsername,
      accountEmail: accountEmail,
      accountRole: accountRole,
      approverName: approverName ?? this.approverName,
      approvedAt: approvedAt ?? this.approvedAt,
      approvalNote: approvalNote ?? this.approvalNote,
    );
  }
}

class ApprovalCenterData {
  const ApprovalCenterData({
    required this.currentUserId,
    required this.currentUserName,
    required this.currentUserRole,
    required this.canApprove,
    required this.items,
    required this.departments,
    this.warnings = const [],
  });

  final int currentUserId;
  final String currentUserName;
  final String currentUserRole;
  final bool canApprove;
  final List<ApprovalRecord> items;
  final List<String> departments;
  final List<String> warnings;

  int get pendingCount =>
      items.where((item) => item.status == ApprovalStatus.pending).length;

  int get approvedCount =>
      items.where((item) => item.status == ApprovalStatus.approved).length;

  int get rejectedCount =>
      items.where((item) => item.status == ApprovalStatus.rejected).length;

  int pendingCountForCategory(ApprovalCategory category) => items
      .where(
        (item) =>
            item.category == category && item.status == ApprovalStatus.pending,
      )
      .length;

  static bool isApproverRole(String role) => const {
    'super_admin',
    'hrd',
    'direktur',
    'supervisor',
  }.contains(role.toLowerCase());

  static bool isGlobalApproverRole(String role) => const {
    'super_admin',
    'hrd',
    'direktur',
  }.contains(role.toLowerCase());

  static Future<ApprovalCenterData> load() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final account = await client
        .from('tbl_pengguna')
        .select(
          'id_pengguna,username,email,role,status,status_persetujuan,foto_profil',
        )
        .eq('auth_id', user.id)
        .maybeSingle();

    if (account == null) {
      throw StateError('Profil akun Supabase tidak ditemukan di tbl_pengguna.');
    }
    if (account['status'] != 'aktif' ||
        account['status_persetujuan'] != 'approved') {
      throw StateError('Akun belum aktif atau belum disetujui.');
    }

    final currentUserId = _intValue(account['id_pengguna']);
    if (currentUserId == null) {
      throw StateError('ID pengguna tidak valid pada tbl_pengguna.');
    }

    final role = account['role']?.toString() ?? 'karyawan';
    final isGlobalApprover = isGlobalApproverRole(role);
    final isSupervisor = role == 'supervisor';
    final canApprove = isApproverRole(role);

    final warnings = <String>[];

    // Load departments
    final departmentNames = <int, String>{};
    try {
      final departmentRows = await client
          .from('tbl_departemen')
          .select('id_departemen,nama_departemen');
      for (final row in departmentRows) {
        final id = _intValue(row['id_departemen']);
        final name = row['nama_departemen']?.toString();
        if (id != null && name != null && name.isNotEmpty) {
          departmentNames[id] = name;
        }
      }
    } on PostgrestException {
      // Optional lookup; continue gracefully if restricted.
    }

    // Load leave categories & types (tbl_kategori_izin_cuti & tbl_jenis_izin_cuti)
    final leaveCategoriesById = <int, Map<String, dynamic>>{};
    final leaveTypesByCode = <String, String>{};
    try {
      final typeRows = await client
          .from('tbl_jenis_izin_cuti')
          .select('id_jenis,kode,nama');
      for (final row in typeRows) {
        final code = row['kode']?.toString().trim().toLowerCase();
        final name = row['nama']?.toString().trim();
        if (code != null && code.isNotEmpty && name != null && name.isNotEmpty) {
          leaveTypesByCode[code] = name;
        }
      }
    } on PostgrestException {
      // Optional lookup.
    }

    try {
      final categoryRows = await client
          .from('tbl_kategori_izin_cuti')
          .select('id_kategori,id_jenis,nama,potong_kuota');
      for (final row in categoryRows) {
        final id = _intValue(row['id_kategori']);
        if (id != null) leaveCategoriesById[id] = row;
      }
    } on PostgrestException {
      // Optional lookup.
    }

    // Load users map for photos & approver names
    final usersById = <int, Map<String, dynamic>>{currentUserId: account};
    List<Map<String, dynamic>> allUserRows = const [];
    try {
      allUserRows = await client
          .from('tbl_pengguna')
          .select(
            'id_pengguna,username,email,role,status,status_persetujuan,'
            'foto_profil,approved_by,approved_at,created_at',
          )
          .order('created_at', ascending: false);
      for (final row in allUserRows) {
        final id = _intValue(row['id_pengguna']);
        if (id != null) usersById[id] = row;
      }
    } on PostgrestException {
      // Non-admin roles may only see their own row; keep currentUserId entry.
    }

    // Load employees
    List<Map<String, dynamic>> employeeRows = const [];
    try {
      employeeRows = await client
          .from('tbl_karyawan')
          .select(
            'id_karyawan,id_pengguna,id_atasan,id_departemen,nik,'
            'nama_lengkap,jabatan,sisa_cuti,status',
          );
    } on PostgrestException {
      final own = await client
          .from('tbl_karyawan')
          .select(
            'id_karyawan,id_pengguna,id_atasan,id_departemen,nik,'
            'nama_lengkap,jabatan,sisa_cuti,status',
          )
          .eq('id_pengguna', currentUserId)
          .maybeSingle();
      if (own != null) employeeRows = [own];
    }

    final employeesById = <int, Map<String, dynamic>>{};
    final employeeByUserId = <int, Map<String, dynamic>>{};
    Map<String, dynamic>? currentEmployee;
    for (final row in employeeRows) {
      final empId = _intValue(row['id_karyawan']);
      final empUserId = _intValue(row['id_pengguna']);
      if (empId != null) employeesById[empId] = row;
      if (empUserId != null) employeeByUserId[empUserId] = row;
      if (empUserId == currentUserId) currentEmployee = row;
    }

    final currentEmployeeId = _intValue(currentEmployee?['id_karyawan']);
    final currentUserName =
        currentEmployee?['nama_lengkap']?.toString().trim().isNotEmpty == true
        ? currentEmployee!['nama_lengkap'].toString().trim()
        : account['username']?.toString() ?? 'Admin';

    // Resolve subordinates via both tbl_karyawan.id_atasan and tbl_departemen_supervisor
    final supervisedDepartmentIds = <int>{};
    if (isSupervisor && currentEmployeeId != null) {
      try {
        final deptSupRows = await client
            .from('tbl_departemen_supervisor')
            .select('id_departemen')
            .eq('id_karyawan', currentEmployeeId);
        for (final row in deptSupRows) {
          final deptId = _intValue(row['id_departemen']);
          if (deptId != null) supervisedDepartmentIds.add(deptId);
        }
      } on PostgrestException {
        // Fallback to id_atasan only if restricted.
      }
    }

    final subordinateEmployeeIds = <int>{};
    if (isSupervisor && currentEmployeeId != null) {
      for (final row in employeeRows) {
        final empId = _intValue(row['id_karyawan']);
        if (empId == null || empId == currentEmployeeId) continue;
        final isDirectReport = _intValue(row['id_atasan']) == currentEmployeeId;
        final empDeptId = _intValue(row['id_departemen']);
        final isInSupervisedDept =
            empDeptId != null && supervisedDepartmentIds.contains(empDeptId);
        if (isDirectReport || isInSupervisedDept) {
          subordinateEmployeeIds.add(empId);
        }
      }
    }

    final visibleEmployeeIds = <int>{
      ?currentEmployeeId,
      ...subordinateEmployeeIds,
    };

    String? resolveApproverName(Object? approvedByRaw) {
      final approverId = _intValue(approvedByRaw);
      if (approverId == null) return null;
      final emp = employeeByUserId[approverId];
      final empName = emp?['nama_lengkap']?.toString().trim();
      if (empName != null && empName.isNotEmpty) return empName;
      final usr = usersById[approverId];
      final username = usr?['username']?.toString().trim();
      if (username != null && username.isNotEmpty) return username;
      return 'Admin #$approverId';
    }

    final records = <ApprovalRecord>[];

    // 1. Izin & Cuti (tbl_izin_cuti)
    try {
      final List<Map<String, dynamic>> leaveRows;
      if (isGlobalApprover) {
        leaveRows = await client
            .from('tbl_izin_cuti')
            .select(
              'id_izin,id_karyawan,jenis,sub_jenis,id_kategori,tanggal_mulai,'
              'tanggal_selesai,total_hari,alasan,dokumen,status,approved_by,'
              'approved_at,catatan_approval,created_at,updated_at',
            )
            .order('created_at', ascending: false)
            .limit(150);
      } else if (visibleEmployeeIds.isNotEmpty) {
        leaveRows = await client
            .from('tbl_izin_cuti')
            .select(
              'id_izin,id_karyawan,jenis,sub_jenis,id_kategori,tanggal_mulai,'
              'tanggal_selesai,total_hari,alasan,dokumen,status,approved_by,'
              'approved_at,catatan_approval,created_at,updated_at',
            )
            .inFilter('id_karyawan', visibleEmployeeIds.toList())
            .order('created_at', ascending: false)
            .limit(150);
      } else {
        leaveRows = const [];
      }

      for (final row in leaveRows) {
        final id = _intValue(row['id_izin']);
        if (id == null) continue;
        final empId = _intValue(row['id_karyawan']);
        final emp = empId == null ? null : employeesById[empId];
        final empUserId = _intValue(emp?['id_pengguna']);
        final empUser = empUserId == null ? null : usersById[empUserId];
        final deptId = _intValue(emp?['id_departemen']);
        final supervisorId = _intValue(emp?['id_atasan']);
        final supervisor = supervisorId == null
            ? null
            : employeesById[supervisorId];

        final status = ApprovalStatus.fromRaw(row['status']?.toString());
        final rawType = row['jenis']?.toString();
        final subType = _nonEmpty(row['sub_jenis']?.toString());
        final categoryId = _intValue(row['id_kategori']);
        final categoryRow = categoryId == null
            ? null
            : leaveCategoriesById[categoryId];
        final categoryName = _nonEmpty(categoryRow?['nama']?.toString());
        final deductsQuota = categoryRow != null
            ? (_intValue(categoryRow['potong_kuota']) ?? 0) == 1
            : shouldDeductLeaveQuota(rawType);

        final baseTypeLabel =
            leaveTypesByCode[rawType?.trim().toLowerCase() ?? ''] ??
            leaveTypeLabel(rawType);
        final displayTitle = categoryName ?? subType ?? baseTypeLabel;

        final startDate = row['tanggal_mulai']?.toString();
        final endDate = row['tanggal_selesai']?.toString();
        final durationDays =
            _intValue(row['total_hari']) ??
            computeDurationDays(startDate, endDate);
        final submittedAt =
            DateTime.tryParse(row['created_at']?.toString() ?? '') ??
            DateTime.tryParse(startDate ?? '') ??
            DateTime.now();

        final canActOnLeave =
            status == ApprovalStatus.pending &&
            ((isGlobalApprover && empUserId != currentUserId) ||
                (isSupervisor &&
                    empId != null &&
                    subordinateEmployeeIds.contains(empId)));

        final dateRange = formatDateRange(startDate, endDate);
        final durationText = durationDays != null && durationDays > 0
            ? ' • $durationDays Hari'
            : '';

        records.add(
          ApprovalRecord(
            id: 'leave:$id',
            sourceId: id,
            category: ApprovalCategory.leave,
            status: status,
            employeeId: empId,
            userId: empUserId,
            employeeName:
                emp?['nama_lengkap']?.toString() ??
                empUser?['username']?.toString() ??
                'Karyawan #$empId',
            employeeNik: emp?['nik']?.toString(),
            employeePosition: emp?['jabatan']?.toString(),
            departmentName: deptId == null ? null : departmentNames[deptId],
            employeePhotoUrl: _nonEmpty(empUser?['foto_profil']?.toString()),
            supervisorName: _nonEmpty(supervisor?['nama_lengkap']?.toString()),
            remainingLeaveQuota: _intValue(emp?['sisa_cuti']),
            title: displayTitle,
            subtitle: dateRange.isNotEmpty
                ? '$dateRange$durationText'
                : baseTypeLabel,
            submittedAt: submittedAt,
            startDate: startDate,
            endDate: endDate,
            durationDays: durationDays,
            leaveTypeRaw: rawType,
            leaveSubType: subType,
            leaveCategoryId: categoryId,
            leaveCategoryName: categoryName ?? baseTypeLabel,
            deductsLeaveQuota: deductsQuota,
            reason: _nonEmpty(row['alasan']?.toString()),
            attachmentUrl: _nonEmpty(row['dokumen']?.toString()),
            approverName: resolveApproverName(row['approved_by']),
            approvedAt: DateTime.tryParse(row['approved_at']?.toString() ?? ''),
            approvalNote: _nonEmpty(row['catatan_approval']?.toString()),
            canAct: canActOnLeave,
          ),
        );
      }
    } on PostgrestException catch (error) {
      warnings.add('Data izin & cuti belum dapat dimuat (${error.message}).');
    }

    // 2. Absensi (tbl_absensi)
    try {
      final List<Map<String, dynamic>> attendanceRows;
      if (isGlobalApprover) {
        attendanceRows = await client
            .from('tbl_absensi')
            .select(
              'id_absensi,id_karyawan,tanggal,jam_masuk,jam_keluar,status,'
              'status_persetujuan,nama_lokasi,foto_masuk,keterangan,'
              'approved_by,approved_at,created_at',
            )
            .order('created_at', ascending: false)
            .limit(100);
      } else if (visibleEmployeeIds.isNotEmpty) {
        attendanceRows = await client
            .from('tbl_absensi')
            .select(
              'id_absensi,id_karyawan,tanggal,jam_masuk,jam_keluar,status,'
              'status_persetujuan,nama_lokasi,foto_masuk,keterangan,'
              'approved_by,approved_at,created_at',
            )
            .inFilter('id_karyawan', visibleEmployeeIds.toList())
            .order('created_at', ascending: false)
            .limit(100);
      } else {
        attendanceRows = const [];
      }

      for (final row in attendanceRows) {
        final id = _intValue(row['id_absensi']);
        final rawApprovalStatus = row['status_persetujuan']?.toString();
        if (id == null ||
            rawApprovalStatus == null ||
            rawApprovalStatus.trim().isEmpty) {
          continue;
        }
        final empId = _intValue(row['id_karyawan']);
        final emp = empId == null ? null : employeesById[empId];
        final empUserId = _intValue(emp?['id_pengguna']);
        final empUser = empUserId == null ? null : usersById[empUserId];
        final deptId = _intValue(emp?['id_departemen']);
        final supervisorId = _intValue(emp?['id_atasan']);
        final supervisor = supervisorId == null
            ? null
            : employeesById[supervisorId];

        final approvalStatus = ApprovalStatus.fromRaw(rawApprovalStatus);
        final attendanceStatus = row['status']?.toString() ?? 'hadir';
        final dateStr = row['tanggal']?.toString();
        final checkIn = formatTime(row['jam_masuk']?.toString());
        final checkOut = formatTime(row['jam_keluar']?.toString());
        final location = _nonEmpty(row['nama_lokasi']?.toString());
        final submittedAt =
            DateTime.tryParse(row['created_at']?.toString() ?? '') ??
            DateTime.tryParse(dateStr ?? '') ??
            DateTime.now();

        final canActOnAttendance =
            approvalStatus == ApprovalStatus.pending &&
            ((isGlobalApprover && empUserId != currentUserId) ||
                (isSupervisor &&
                    empId != null &&
                    subordinateEmployeeIds.contains(empId)));

        final statusLabel = attendanceStatusLabel(attendanceStatus);
        final timePart = checkIn != null ? ' • $checkIn WIB' : '';

        records.add(
          ApprovalRecord(
            id: 'attendance:$id',
            sourceId: id,
            category: ApprovalCategory.attendance,
            status: approvalStatus,
            employeeId: empId,
            userId: empUserId,
            employeeName:
                emp?['nama_lengkap']?.toString() ??
                empUser?['username']?.toString() ??
                'Karyawan #$empId',
            employeeNik: emp?['nik']?.toString(),
            employeePosition: emp?['jabatan']?.toString(),
            departmentName: deptId == null ? null : departmentNames[deptId],
            employeePhotoUrl: _nonEmpty(empUser?['foto_profil']?.toString()),
            supervisorName: _nonEmpty(supervisor?['nama_lengkap']?.toString()),
            title: 'Absensi ($statusLabel)',
            subtitle:
                '${formatSingleDate(dateStr)}$timePart${location != null ? ' • $location' : ''}',
            submittedAt: submittedAt,
            startDate: dateStr,
            endDate: dateStr,
            checkIn: checkIn,
            checkOut: checkOut,
            attendanceLocation: location,
            attendanceStatus: attendanceStatus,
            attendancePhotoUrl: _nonEmpty(row['foto_masuk']?.toString()),
            reason: _nonEmpty(row['keterangan']?.toString()),
            approverName: resolveApproverName(row['approved_by']),
            approvedAt: DateTime.tryParse(row['approved_at']?.toString() ?? ''),
            canAct: canActOnAttendance,
          ),
        );
      }
    } on PostgrestException catch (error) {
      warnings.add('Data absensi belum dapat dimuat (${error.message}).');
    }

    // 3. Persetujuan Penggajian (tbl_penggajian) — for Global Approvers (super_admin, hrd, direktur)
    if (isGlobalApprover) {
      try {
        final payrollRows = await client
            .from('tbl_penggajian')
            .select(
              'id_penggajian,id_karyawan,bulan,tahun,gaji_pokok,tunjangan,'
              'potongan_absensi,pph21,bpjs_tk,bpjs_kes,gaji_bersih,status,'
              'tanggal_bayar,approved_by,approved_at,created_at',
            )
            .neq('status', 'draft')
            .order('created_at', ascending: false)
            .limit(100);

        for (final row in payrollRows) {
          final id = _intValue(row['id_penggajian']);
          final rawStatus = row['status']?.toString().trim().toLowerCase();
          if (id == null || rawStatus == null || rawStatus == 'draft') continue;

          final empId = _intValue(row['id_karyawan']);
          final emp = empId == null ? null : employeesById[empId];
          final empUserId = _intValue(emp?['id_pengguna']);
          final empUser = empUserId == null ? null : usersById[empUserId];
          final deptId = _intValue(emp?['id_departemen']);

          final approvalStatus = switch (rawStatus) {
            'pending_approval' => ApprovalStatus.pending,
            'approved' || 'paid' => ApprovalStatus.approved,
            'rejected' => ApprovalStatus.rejected,
            _ => ApprovalStatus.pending,
          };

          final month = _intValue(row['bulan']);
          final year = _intValue(row['tahun']);
          final netSalary = _numValue(row['gaji_bersih']) ?? 0;
          final periodLabel = (month != null && year != null)
              ? '${_monthName(month)} $year'
              : 'Periode Gaji';
          final submittedAt =
              DateTime.tryParse(row['created_at']?.toString() ?? '') ??
              DateTime.now();

          records.add(
            ApprovalRecord(
              id: 'payroll:$id',
              sourceId: id,
              category: ApprovalCategory.payroll,
              status: approvalStatus,
              employeeId: empId,
              userId: empUserId,
              employeeName:
                  emp?['nama_lengkap']?.toString() ??
                  empUser?['username']?.toString() ??
                  'Karyawan #$empId',
              employeeNik: emp?['nik']?.toString(),
              employeePosition: emp?['jabatan']?.toString(),
              departmentName: deptId == null ? null : departmentNames[deptId],
              employeePhotoUrl: _nonEmpty(empUser?['foto_profil']?.toString()),
              title: 'Gaji $periodLabel',
              subtitle: formatRupiah(netSalary),
              submittedAt: submittedAt,
              payrollMonth: month,
              payrollYear: year,
              payrollBaseSalary: _numValue(row['gaji_pokok']),
              payrollAllowance: _numValue(row['tunjangan']),
              payrollAttendanceDeduction: _numValue(row['potongan_absensi']),
              payrollPph21: _numValue(row['pph21']),
              payrollBpjsTk: _numValue(row['bpjs_tk']),
              payrollBpjsKes: _numValue(row['bpjs_kes']),
              payrollNetSalary: netSalary,
              payrollRawStatus: rawStatus,
              payrollPayDate: _nonEmpty(row['tanggal_bayar']?.toString()),
              approverName: resolveApproverName(row['approved_by']),
              approvedAt: DateTime.tryParse(
                row['approved_at']?.toString() ?? '',
              ),
              canAct: approvalStatus == ApprovalStatus.pending,
            ),
          );
        }
      } on PostgrestException catch (error) {
        warnings.add('Data penggajian belum dapat dimuat (${error.message}).');
      }
    }

    // 4. Persetujuan Akun Baru (tbl_pengguna) — for Global Approvers
    if (isGlobalApprover && allUserRows.isNotEmpty) {
      for (final row in allUserRows) {
        final targetUserId = _intValue(row['id_pengguna']);
        if (targetUserId == null || targetUserId == currentUserId) continue;

        final rawStatus = row['status_persetujuan']?.toString();
        if (rawStatus == null || rawStatus.trim().isEmpty) continue;
        final approvalStatus = ApprovalStatus.fromRaw(rawStatus);

        final approvedAt = DateTime.tryParse(
          row['approved_at']?.toString() ?? '',
        );
        final createdAt =
            DateTime.tryParse(row['created_at']?.toString() ?? '') ??
            DateTime.now();
        final isRecentApproved =
            approvalStatus == ApprovalStatus.approved && approvedAt != null;
        if (approvalStatus == ApprovalStatus.approved && !isRecentApproved) {
          continue;
        }

        final emp = employeeByUserId[targetUserId];
        final empId = _intValue(emp?['id_karyawan']);
        final deptId = _intValue(emp?['id_departemen']);
        final username = row['username']?.toString() ?? 'Pengguna';
        final email = row['email']?.toString() ?? '';
        final targetRole = row['role']?.toString() ?? 'karyawan';

        records.add(
          ApprovalRecord(
            id: 'account:$targetUserId',
            sourceId: targetUserId,
            category: ApprovalCategory.account,
            status: approvalStatus,
            employeeId: empId,
            userId: targetUserId,
            employeeName:
                _nonEmpty(emp?['nama_lengkap']?.toString()) ?? username,
            employeeNik: emp?['nik']?.toString(),
            employeePosition: emp?['jabatan']?.toString(),
            departmentName: deptId == null ? null : departmentNames[deptId],
            employeePhotoUrl: _nonEmpty(row['foto_profil']?.toString()),
            title: 'Aktivasi Akun (${roleLabel(targetRole)})',
            subtitle: email.isNotEmpty ? email : '@$username',
            submittedAt: createdAt,
            accountUsername: username,
            accountEmail: email,
            accountRole: targetRole,
            approverName: resolveApproverName(row['approved_by']),
            approvedAt: approvedAt,
            canAct: approvalStatus == ApprovalStatus.pending,
          ),
        );
      }
    }

    records.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

    final uniqueDepartments =
        records
            .map((record) => record.departmentName)
            .whereType<String>()
            .where((dept) => dept.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    return ApprovalCenterData(
      currentUserId: currentUserId,
      currentUserName: currentUserName,
      currentUserRole: role,
      canApprove: canApprove,
      items: records,
      departments: uniqueDepartments,
      warnings: warnings,
    );
  }

  static Future<void> decide({
    required ApprovalRecord record,
    required ApprovalStatus decision,
    String? note,
  }) async {
    if (decision == ApprovalStatus.pending) {
      throw ArgumentError('Keputusan harus disetujui atau ditolak.');
    }

    final cleanNote = note?.trim();
    if (decision == ApprovalStatus.rejected &&
        (cleanNote == null || cleanNote.isEmpty)) {
      throw const FormatException('Alasan penolakan wajib diisi.');
    }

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
        account['status'] != 'aktif' ||
        account['status_persetujuan'] != 'approved') {
      throw StateError('Akun tidak memiliki izin untuk memproses persetujuan.');
    }

    final approverUserId = _intValue(account['id_pengguna']);
    final role = account['role']?.toString() ?? 'karyawan';
    if (approverUserId == null || !isApproverRole(role)) {
      throw StateError('Role akun Anda tidak memiliki akses persetujuan.');
    }

    final nowIso = DateTime.now().toIso8601String();
    final decisionValue = decision.dbValue;

    switch (record.category) {
      case ApprovalCategory.leave:
        final updated = await client
            .from('tbl_izin_cuti')
            .update({
              'status': decisionValue,
              'approved_by': approverUserId,
              'approved_at': nowIso,
              if (cleanNote != null && cleanNote.isNotEmpty)
                'catatan_approval': cleanNote,
              'updated_at': nowIso,
            })
            .eq('id_izin', record.sourceId)
            .select('id_izin')
            .maybeSingle();

        if (updated == null) {
          throw StateError(
            'Pengajuan izin/cuti tidak ditemukan atau akses ditolak.',
          );
        }

        // Deduct leave balance if category potong_kuota == 1 (or fallback leave type)
        final shouldDeduct =
            record.deductsLeaveQuota ??
            shouldDeductLeaveQuota(record.leaveTypeRaw);
        if (decision == ApprovalStatus.approved &&
            shouldDeduct &&
            record.employeeId != null &&
            (record.durationDays ?? 0) > 0) {
          try {
            final empRow = await client
                .from('tbl_karyawan')
                .select('sisa_cuti')
                .eq('id_karyawan', record.employeeId!)
                .maybeSingle();
            final currentQuota = _intValue(empRow?['sisa_cuti']);
            if (currentQuota != null) {
              final nextQuota = currentQuota - record.durationDays!;
              await client
                  .from('tbl_karyawan')
                  .update({
                    'sisa_cuti': nextQuota < 0 ? 0 : nextQuota,
                    'updated_at': nowIso,
                  })
                  .eq('id_karyawan', record.employeeId!);
            }
          } on PostgrestException {
            // Leave status is already saved; ignore if quota update is restricted by RLS.
          }
        }
        break;

      case ApprovalCategory.attendance:
        final updated = await client
            .from('tbl_absensi')
            .update({
              'status_persetujuan': decisionValue,
              'approved_by': approverUserId,
              'approved_at': nowIso,
              'updated_at': nowIso,
            })
            .eq('id_absensi', record.sourceId)
            .select('id_absensi')
            .maybeSingle();

        if (updated == null) {
          throw StateError('Data absensi tidak ditemukan atau akses ditolak.');
        }
        break;

      case ApprovalCategory.payroll:
        final updated = await client
            .from('tbl_penggajian')
            .update({
              'status': decisionValue,
              'approved_by': approverUserId,
              'approved_at': nowIso,
              'updated_at': nowIso,
            })
            .eq('id_penggajian', record.sourceId)
            .select('id_penggajian')
            .maybeSingle();

        if (updated == null) {
          throw StateError(
            'Data penggajian tidak ditemukan atau akses ditolak.',
          );
        }
        break;

      case ApprovalCategory.account:
        final updated = await client
            .from('tbl_pengguna')
            .update({
              'status_persetujuan': decisionValue,
              'status': decision == ApprovalStatus.approved
                  ? 'aktif'
                  : 'nonaktif',
              'approved_by': approverUserId,
              'approved_at': nowIso,
              'updated_at': nowIso,
            })
            .eq('id_pengguna', record.sourceId)
            .select('id_pengguna')
            .maybeSingle();

        if (updated == null) {
          throw StateError(
            'Data akun pengguna tidak ditemukan atau akses ditolak.',
          );
        }
        break;
    }

    // Best-effort notification to applicant in tbl_notifikasi
    if (record.userId != null) {
      final decisionLabel = decision == ApprovalStatus.approved
          ? 'Disetujui'
          : 'Ditolak';
      final noteSuffix = (cleanNote != null && cleanNote.isNotEmpty)
          ? ' Catatan: $cleanNote'
          : '';
      try {
        await client.from('tbl_notifikasi').insert({
          'id_pengguna': record.userId!,
          'judul': '${record.category.label} $decisionLabel',
          'pesan':
              'Pengajuan ${record.title} Anda telah ${decisionLabel.toLowerCase()}.$noteSuffix',
          'tipe': switch (record.category) {
            ApprovalCategory.leave => 'izin_cuti',
            ApprovalCategory.attendance => 'absensi',
            ApprovalCategory.payroll => 'penggajian',
            ApprovalCategory.account => 'akun',
          },
          'is_read': 0,
        });
      } on PostgrestException {
        // Ignore if RLS restricts direct notification inserts.
      }
    }
  }

  static List<ApprovalRecord> filterRecords({
    required List<ApprovalRecord> records,
    ApprovalStatus? status,
    ApprovalCategory? category,
    String? department,
    String search = '',
    bool newestFirst = true,
  }) {
    final query = search.trim().toLowerCase();
    final filtered = records
        .where((record) {
          if (status != null && record.status != status) return false;
          if (category != null && record.category != category) return false;
          if (department != null &&
              department.isNotEmpty &&
              record.departmentName != department) {
            return false;
          }
          if (query.isNotEmpty) {
            final haystack = [
              record.employeeName,
              record.title,
              record.subtitle,
              record.category.label,
              record.departmentName ?? '',
              record.employeeNik ?? '',
              record.leaveSubType ?? '',
              record.leaveCategoryName ?? '',
              record.reason ?? '',
            ].join(' ').toLowerCase();
            if (!haystack.contains(query)) return false;
          }
          return true;
        })
        .toList(growable: false);

    final sorted = List<ApprovalRecord>.from(filtered);
    sorted.sort(
      (a, b) => newestFirst
          ? b.submittedAt.compareTo(a.submittedAt)
          : a.submittedAt.compareTo(b.submittedAt),
    );
    return sorted;
  }

  static bool shouldDeductLeaveQuota(String? rawType) {
    final normalized = rawType?.trim().toLowerCase() ?? '';
    return normalized == 'cuti' ||
        normalized == 'cuti_tahunan' ||
        normalized == 'annual_leave';
  }

  static String leaveTypeLabel(String? rawType) {
    final normalized = rawType?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'cuti' || 'cuti_tahunan' || 'annual_leave' => 'Cuti Tahunan',
      'cuti_menikah' || 'menikah' => 'Cuti Menikah',
      'cuti_melahirkan' || 'melahirkan' => 'Cuti Melahirkan',
      'cuti_khusus' => 'Cuti Khusus',
      'sakit' || 'izin_sakit' => 'Sakit',
      'izin' || 'izin_pribadi' => 'Izin',
      'dinas' || 'dinas_luar' => 'Dinas Luar',
      '' => 'Izin & Cuti',
      _ => normalized
          .split('_')
          .where((part) => part.isNotEmpty)
          .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
          .join(' '),
    };
  }

  static String attendanceStatusLabel(String? rawStatus) {
    return switch (rawStatus?.trim().toLowerCase()) {
      'hadir' => 'Hadir',
      'terlambat' => 'Terlambat',
      'alpha' => 'Alpha',
      'izin' => 'Izin',
      'sakit' => 'Sakit',
      'cuti' => 'Cuti',
      'wfh' => 'WFH',
      _ => rawStatus ?? 'Absensi',
    };
  }

  static String payrollStatusLabel(String? rawStatus) {
    return switch (rawStatus?.trim().toLowerCase()) {
      'pending_approval' => 'Menunggu Persetujuan',
      'approved' => 'Disetujui',
      'paid' => 'Sudah Dibayar',
      'rejected' => 'Ditolak',
      'draft' => 'Draft',
      _ => rawStatus ?? 'Penggajian',
    };
  }

  static String roleLabel(String? role) {
    return switch (role?.trim().toLowerCase()) {
      'super_admin' => 'Super Admin',
      'hrd' => 'HRD',
      'supervisor' => 'Supervisor',
      'direktur' => 'Direktur',
      'karyawan' => 'Karyawan',
      _ => role ?? 'Pengguna',
    };
  }

  static String formatRupiah(num value) {
    final isNegative = value < 0;
    final rounded = value.abs().round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < rounded.length; i++) {
      final reverseIdx = rounded.length - i;
      buffer.write(rounded[i]);
      if (reverseIdx > 1 && reverseIdx % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${isNegative ? '-Rp' : 'Rp'}${buffer.toString()}';
  }

  static int? computeDurationDays(String? start, String? end) {
    final startDate = DateTime.tryParse(start ?? '');
    if (startDate == null) return null;
    final endDate = DateTime.tryParse(end ?? '') ?? startDate;
    final diff = endDate.difference(startDate).inDays + 1;
    return diff > 0 ? diff : 1;
  }

  static String formatDateRange(String? start, String? end) {
    final startDate = DateTime.tryParse(start ?? '');
    if (startDate == null) return '';
    final endDate = DateTime.tryParse(end ?? '');
    if (endDate == null ||
        (startDate.year == endDate.year &&
            startDate.month == endDate.month &&
            startDate.day == endDate.day)) {
      return _formatIndonesianDate(startDate);
    }
    if (startDate.year == endDate.year) {
      if (startDate.month == endDate.month) {
        return '${startDate.day} – ${endDate.day} ${_monthName(endDate.month)} ${endDate.year}';
      }
      return '${startDate.day} ${_monthShort(startDate.month)} – ${endDate.day} ${_monthShort(endDate.month)} ${endDate.year}';
    }
    return '${_formatIndonesianDate(startDate)} – ${_formatIndonesianDate(endDate)}';
  }

  static String formatSingleDate(String? raw) {
    final date = DateTime.tryParse(raw ?? '');
    if (date == null) return raw ?? '—';
    return _formatIndonesianDate(date);
  }

  static String formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${_formatIndonesianDate(local)}, $hour:$minute WIB';
  }

  static String formatRelativeTime(DateTime dateTime, {DateTime? now}) {
    final reference = (now ?? DateTime.now()).toLocal();
    final target = dateTime.toLocal();
    final diff = reference.difference(target);
    if (diff.isNegative || diff.inMinutes < 1) return 'Diajukan baru saja';
    if (diff.inMinutes < 60) {
      return 'Diajukan ${diff.inMinutes} menit yang lalu';
    }
    if (diff.inHours < 24) {
      return 'Diajukan ${diff.inHours} jam yang lalu';
    }
    if (diff.inDays < 30) {
      return 'Diajukan ${diff.inDays} hari yang lalu';
    }
    final months = diff.inDays ~/ 30;
    if (months < 12) {
      return 'Diajukan $months bulan yang lalu';
    }
    return 'Diajukan pada ${_formatIndonesianDate(target)}';
  }

  static String? formatTime(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final clean = value.trim();
    return clean.length >= 5 ? clean.substring(0, 5) : clean;
  }

  static String _formatIndonesianDate(DateTime date) =>
      '${date.day} ${_monthName(date.month)} ${date.year}';

  static String _monthName(int month) => switch (month) {
    1 => 'Januari',
    2 => 'Februari',
    3 => 'Maret',
    4 => 'April',
    5 => 'Mei',
    6 => 'Juni',
    7 => 'Juli',
    8 => 'Agustus',
    9 => 'September',
    10 => 'Oktober',
    11 => 'November',
    12 => 'Desember',
    _ => '',
  };

  static String _monthShort(int month) => switch (month) {
    1 => 'Jan',
    2 => 'Feb',
    3 => 'Mar',
    4 => 'Apr',
    5 => 'Mei',
    6 => 'Jun',
    7 => 'Jul',
    8 => 'Agu',
    9 => 'Sep',
    10 => 'Okt',
    11 => 'Nov',
    12 => 'Des',
    _ => '',
  };

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static num? _numValue(Object? value) {
    if (value == null) return null;
    if (value is num) return value;
    return num.tryParse(value.toString());
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
