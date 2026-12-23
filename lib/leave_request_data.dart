import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'approval_data.dart';

class LeaveTypeOption {
  const LeaveTypeOption({
    required this.kode,
    required this.nama,
    required this.subtitle,
    this.idJenis,
    this.kategoriWajib = false,
  });

  final int? idJenis;
  final String kode;
  final String nama;
  final String subtitle;
  final bool kategoriWajib;

  static const defaults = [
    LeaveTypeOption(
      kode: 'cuti',
      nama: 'Cuti',
      subtitle: 'Ajukan cuti tahunan atau khusus',
    ),
    LeaveTypeOption(
      kode: 'izin',
      nama: 'Izin',
      subtitle: 'Ajukan izin keperluan pribadi',
    ),
    LeaveTypeOption(
      kode: 'sakit',
      nama: 'Sakit',
      subtitle: 'Ajukan izin karena sakit',
    ),
  ];
}

class LeaveCategoryOption {
  const LeaveCategoryOption({
    required this.idKategori,
    required this.idJenis,
    required this.nama,
    required this.potongKuota,
    this.wajibDokumenSetelahHari,
  });

  final int idKategori;
  final int idJenis;
  final String nama;
  final bool potongKuota;
  final int? wajibDokumenSetelahHari;
}

class LeaveSettings {
  const LeaveSettings({
    this.kuotaTahunanDefault = 12,
    this.batasHariMundur = 7,
    this.batasRentangHari = 90,
    this.ukuranDokumenMaksKb = 4096,
  });

  final int kuotaTahunanDefault;
  final int batasHariMundur;
  final int batasRentangHari;
  final int ukuranDokumenMaksKb;

  int get maxDocumentBytes => ukuranDokumenMaksKb * 1024;
}

class LeaveAttachmentDraft {
  const LeaveAttachmentDraft({
    required this.fileName,
    required this.extension,
    required this.bytes,
  });

  final String fileName;
  final String extension;
  final Uint8List bytes;

  int get sizeBytes => bytes.length;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class LeaveRequestRecord {
  const LeaveRequestRecord({
    required this.id,
    required this.employeeId,
    required this.jenis,
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.totalHari,
    required this.alasan,
    required this.status,
    required this.submittedAt,
    this.subJenis,
    this.idKategori,
    this.dokumen,
    this.approverName,
    this.approvedAt,
    this.catatanApproval,
    this.employeeName,
  });

  final int id;
  final int employeeId;
  final String jenis;
  final String title;
  final String? subJenis;
  final int? idKategori;
  final String startDate;
  final String endDate;
  final int totalHari;
  final String alasan;
  final String? dokumen;
  final ApprovalStatus status;
  final DateTime submittedAt;
  final String? approverName;
  final DateTime? approvedAt;
  final String? catatanApproval;
  final String? employeeName;

  bool get isPending => status == ApprovalStatus.pending;

  String get formattedDateRange =>
      ApprovalCenterData.formatDateRange(startDate, endDate);
}

class LeaveHubData {
  const LeaveHubData({
    required this.currentUserId,
    required this.currentUserName,
    required this.role,
    required this.canApprove,
    required this.leaveBalance,
    required this.annualQuota,
    required this.types,
    required this.categories,
    required this.settings,
    required this.requests,
    this.employeeId,
    this.supervisorName,
    this.supervisorUserId,
  });

  final int currentUserId;
  final int? employeeId;
  final String currentUserName;
  final String role;
  final bool canApprove;
  final int leaveBalance;
  final int annualQuota;
  final String? supervisorName;
  final int? supervisorUserId;
  final List<LeaveTypeOption> types;
  final List<LeaveCategoryOption> categories;
  final LeaveSettings settings;
  final List<LeaveRequestRecord> requests;

  bool get canSubmit => employeeId != null;

  int get pendingCount =>
      requests.where((item) => item.status == ApprovalStatus.pending).length;

  List<LeaveCategoryOption> categoriesForType(LeaveTypeOption type) {
    if (type.idJenis == null) return const [];
    return categories
        .where((category) => category.idJenis == type.idJenis)
        .toList(growable: false);
  }
}

class LeaveRequestService {
  static const primaryBucket = 'leave-documents';
  static const fallbackBucket = 'employee-documents';
  static const allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  static Future<LeaveHubData> load() async {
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
    if (account['status'] != 'aktif' ||
        account['status_persetujuan'] != 'approved') {
      throw StateError('Akun belum aktif atau belum disetujui.');
    }

    final currentUserId = _toInt(account['id_pengguna']);
    if (currentUserId == null) {
      throw StateError('ID pengguna tidak valid pada tbl_pengguna.');
    }

    final role = account['role']?.toString() ?? 'karyawan';
    final canApprove = ApprovalCenterData.isApproverRole(role);

    // Load leave settings (tbl_pengaturan_izin_cuti)
    var settings = const LeaveSettings();
    try {
      final row = await client
          .from('tbl_pengaturan_izin_cuti')
          .select(
            'kuota_tahunan_default,batas_hari_mundur,batas_rentang_hari,'
            'ukuran_dokumen_maks_kb',
          )
          .limit(1)
          .maybeSingle();
      if (row != null) {
        settings = LeaveSettings(
          kuotaTahunanDefault: _toInt(row['kuota_tahunan_default']) ?? 12,
          batasHariMundur: _toInt(row['batas_hari_mundur']) ?? 7,
          batasRentangHari: _toInt(row['batas_rentang_hari']) ?? 90,
          ukuranDokumenMaksKb: _toInt(row['ukuran_dokumen_maks_kb']) ?? 4096,
        );
      }
    } on PostgrestException {
      // Optional lookup; use defaults.
    }

    // Load active leave types (tbl_jenis_izin_cuti)
    final types = <LeaveTypeOption>[];
    try {
      final typeRows = await client
          .from('tbl_jenis_izin_cuti')
          .select('id_jenis,kode,nama,kategori_wajib,aktif')
          .eq('aktif', 1)
          .order('id_jenis', ascending: true);
      for (final row in typeRows) {
        final kode = _nonEmpty(row['kode']?.toString())?.toLowerCase();
        final nama = _nonEmpty(row['nama']?.toString());
        if (kode == null || nama == null) continue;
        types.add(
          LeaveTypeOption(
            idJenis: _toInt(row['id_jenis']),
            kode: kode,
            nama: nama,
            subtitle: _defaultSubtitleForCode(kode, nama),
            kategoriWajib: (_toInt(row['kategori_wajib']) ?? 0) == 1,
          ),
        );
      }
    } on PostgrestException {
      // Fallback to defaults below.
    }
    if (types.isEmpty) {
      types.addAll(LeaveTypeOption.defaults);
    }

    // Load active leave categories (tbl_kategori_izin_cuti)
    final categories = <LeaveCategoryOption>[];
    final categoriesById = <int, LeaveCategoryOption>{};
    try {
      final categoryRows = await client
          .from('tbl_kategori_izin_cuti')
          .select(
            'id_kategori,id_jenis,nama,potong_kuota,'
            'wajib_dokumen_setelah_hari,aktif',
          )
          .eq('aktif', 1)
          .order('id_kategori', ascending: true);
      for (final row in categoryRows) {
        final idKategori = _toInt(row['id_kategori']);
        final idJenis = _toInt(row['id_jenis']);
        final nama = _nonEmpty(row['nama']?.toString());
        if (idKategori == null || idJenis == null || nama == null) continue;
        final item = LeaveCategoryOption(
          idKategori: idKategori,
          idJenis: idJenis,
          nama: nama,
          potongKuota: (_toInt(row['potong_kuota']) ?? 0) == 1,
          wajibDokumenSetelahHari: _toInt(row['wajib_dokumen_setelah_hari']),
        );
        categories.add(item);
        categoriesById[idKategori] = item;
      }
    } on PostgrestException {
      // Optional lookup.
    }

    // Load own employee record
    Map<String, dynamic>? ownEmployee;
    try {
      ownEmployee = await client
          .from('tbl_karyawan')
          .select(
            'id_karyawan,id_pengguna,id_atasan,nama_lengkap,'
            'sisa_cuti,kuota_cuti_tahunan,status',
          )
          .eq('id_pengguna', currentUserId)
          .maybeSingle();
    } on PostgrestException {
      ownEmployee = null;
    }

    final employeeId = _toInt(ownEmployee?['id_karyawan']);
    final currentUserName =
        _nonEmpty(ownEmployee?['nama_lengkap']?.toString()) ??
        _nonEmpty(account['username']?.toString()) ??
        'Karyawan';
    final leaveBalance = _toInt(ownEmployee?['sisa_cuti']) ?? 0;
    final annualQuota =
        _toInt(ownEmployee?['kuota_cuti_tahunan']) ??
        settings.kuotaTahunanDefault;

    String? supervisorName;
    int? supervisorUserId;
    final supervisorId = _toInt(ownEmployee?['id_atasan']);
    if (supervisorId != null) {
      try {
        final supRow = await client
            .from('tbl_karyawan')
            .select('nama_lengkap,id_pengguna')
            .eq('id_karyawan', supervisorId)
            .maybeSingle();
        supervisorName = _nonEmpty(supRow?['nama_lengkap']?.toString());
        supervisorUserId = _toInt(supRow?['id_pengguna']);
      } on PostgrestException {
        // Optional lookup.
      }
    }

    // Load leave requests
    final requests = <LeaveRequestRecord>[];
    if (employeeId != null) {
      final rows = await client
          .from('tbl_izin_cuti')
          .select(
            'id_izin,id_karyawan,jenis,sub_jenis,id_kategori,tanggal_mulai,'
            'tanggal_selesai,total_hari,alasan,dokumen,status,approved_by,'
            'approved_at,catatan_approval,created_at',
          )
          .eq('id_karyawan', employeeId)
          .order('created_at', ascending: false)
          .limit(100);

      for (final row in rows) {
        final id = _toInt(row['id_izin']);
        if (id == null) continue;
        final jenis = row['jenis']?.toString() ?? 'izin';
        final subJenis = _nonEmpty(row['sub_jenis']?.toString());
        final idKategori = _toInt(row['id_kategori']);
        final categoryName = idKategori == null
            ? null
            : categoriesById[idKategori]?.nama;
        final startDate = row['tanggal_mulai']?.toString() ?? '';
        final endDate = row['tanggal_selesai']?.toString() ?? startDate;
        final totalHari =
            _toInt(row['total_hari']) ??
            ApprovalCenterData.computeDurationDays(startDate, endDate) ??
            1;

        requests.add(
          LeaveRequestRecord(
            id: id,
            employeeId: employeeId,
            jenis: jenis,
            title:
                categoryName ??
                subJenis ??
                ApprovalCenterData.leaveTypeLabel(jenis),
            subJenis: subJenis,
            idKategori: idKategori,
            startDate: startDate,
            endDate: endDate,
            totalHari: totalHari,
            alasan: row['alasan']?.toString() ?? '',
            dokumen: _nonEmpty(row['dokumen']?.toString()),
            status: ApprovalStatus.fromRaw(row['status']?.toString()),
            submittedAt:
                DateTime.tryParse(row['created_at']?.toString() ?? '') ??
                DateTime.tryParse(startDate) ??
                DateTime.now(),
            approvedAt: DateTime.tryParse(row['approved_at']?.toString() ?? ''),
            catatanApproval: _nonEmpty(row['catatan_approval']?.toString()),
            employeeName: currentUserName,
          ),
        );
      }
    } else if (ApprovalCenterData.isGlobalApproverRole(role)) {
      // Super admin without employee record: show recent company requests for overview
      final empNames = <int, String>{};
      try {
        final empRows = await client
            .from('tbl_karyawan')
            .select('id_karyawan,nama_lengkap');
        for (final row in empRows) {
          final id = _toInt(row['id_karyawan']);
          final name = _nonEmpty(row['nama_lengkap']?.toString());
          if (id != null && name != null) empNames[id] = name;
        }
      } on PostgrestException {
        // Optional lookup.
      }

      final rows = await client
          .from('tbl_izin_cuti')
          .select(
            'id_izin,id_karyawan,jenis,sub_jenis,id_kategori,tanggal_mulai,'
            'tanggal_selesai,total_hari,alasan,dokumen,status,approved_by,'
            'approved_at,catatan_approval,created_at',
          )
          .order('created_at', ascending: false)
          .limit(50);

      for (final row in rows) {
        final id = _toInt(row['id_izin']);
        final empId = _toInt(row['id_karyawan']);
        if (id == null || empId == null) continue;
        final jenis = row['jenis']?.toString() ?? 'izin';
        final subJenis = _nonEmpty(row['sub_jenis']?.toString());
        final idKategori = _toInt(row['id_kategori']);
        final categoryName = idKategori == null
            ? null
            : categoriesById[idKategori]?.nama;
        final startDate = row['tanggal_mulai']?.toString() ?? '';
        final endDate = row['tanggal_selesai']?.toString() ?? startDate;
        final totalHari =
            _toInt(row['total_hari']) ??
            ApprovalCenterData.computeDurationDays(startDate, endDate) ??
            1;

        requests.add(
          LeaveRequestRecord(
            id: id,
            employeeId: empId,
            jenis: jenis,
            title:
                categoryName ??
                subJenis ??
                ApprovalCenterData.leaveTypeLabel(jenis),
            subJenis: subJenis,
            idKategori: idKategori,
            startDate: startDate,
            endDate: endDate,
            totalHari: totalHari,
            alasan: row['alasan']?.toString() ?? '',
            dokumen: _nonEmpty(row['dokumen']?.toString()),
            status: ApprovalStatus.fromRaw(row['status']?.toString()),
            submittedAt:
                DateTime.tryParse(row['created_at']?.toString() ?? '') ??
                DateTime.tryParse(startDate) ??
                DateTime.now(),
            approvedAt: DateTime.tryParse(row['approved_at']?.toString() ?? ''),
            catatanApproval: _nonEmpty(row['catatan_approval']?.toString()),
            employeeName: empNames[empId] ?? 'Karyawan #$empId',
          ),
        );
      }
    }

    return LeaveHubData(
      currentUserId: currentUserId,
      employeeId: employeeId,
      currentUserName: currentUserName,
      role: role,
      canApprove: canApprove,
      leaveBalance: leaveBalance,
      annualQuota: annualQuota,
      supervisorName: supervisorName,
      supervisorUserId: supervisorUserId,
      types: types,
      categories: categories,
      settings: settings,
      requests: requests,
    );
  }

  static Future<LeaveAttachmentDraft?> pickAttachment({
    required LeaveSettings settings,
  }) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      dialogTitle: 'Pilih lampiran pengajuan',
    );
    if (file == null) return null;

    final extension = file.extension?.toLowerCase();
    if (extension == null || !allowedExtensions.contains(extension)) {
      throw const FormatException('Format lampiran harus PDF, JPG, atau PNG.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const FormatException('File kosong atau tidak dapat dibaca.');
    }
    if (bytes.length > settings.maxDocumentBytes) {
      final maxMb = (settings.ukuranDokumenMaksKb / 1024).toStringAsFixed(1);
      throw FormatException('Ukuran lampiran maksimal $maxMb MB.');
    }

    return LeaveAttachmentDraft(
      fileName: file.name,
      extension: extension,
      bytes: bytes,
    );
  }

  static String? validateSubmission({
    required LeaveHubData hub,
    required LeaveTypeOption type,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    LeaveCategoryOption? category,
    LeaveAttachmentDraft? attachment,
    DateTime? nowOverride,
  }) {
    if (!hub.canSubmit) {
      return 'Akun ini belum terhubung ke data karyawan.';
    }

    final cleanStart = DateTime(startDate.year, startDate.month, startDate.day);
    final cleanEnd = DateTime(endDate.year, endDate.month, endDate.day);
    if (cleanEnd.isBefore(cleanStart)) {
      return 'Tanggal selesai tidak boleh sebelum tanggal mulai.';
    }

    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final earliestAllowed = today.subtract(
      Duration(days: hub.settings.batasHariMundur),
    );
    if (cleanStart.isBefore(earliestAllowed)) {
      return 'Pengajuan mundur maksimal ${hub.settings.batasHariMundur} hari dari hari ini.';
    }

    final duration = cleanEnd.difference(cleanStart).inDays + 1;
    if (duration > hub.settings.batasRentangHari) {
      return 'Rentang pengajuan maksimal ${hub.settings.batasRentangHari} hari.';
    }

    if (type.kategoriWajib && category == null) {
      return 'Kategori wajib dipilih untuk jenis ${type.nama}.';
    }

    final deductsQuota =
        category?.potongKuota ?? ApprovalCenterData.shouldDeductLeaveQuota(type.kode);
    if (deductsQuota && duration > hub.leaveBalance) {
      return 'Durasi ($duration hari) melebihi sisa cuti Anda (${hub.leaveBalance} hari).';
    }

    final trimmedReason = reason.trim();
    if (trimmedReason.length < 5) {
      return 'Alasan pengajuan minimal 5 karakter.';
    }

    final requiredAfter = category?.wajibDokumenSetelahHari;
    if (requiredAfter != null && duration >= requiredAfter && attachment == null) {
      return 'Lampiran pendukung wajib diunggah untuk durasi minimal $requiredAfter hari.';
    }

    if (attachment != null &&
        attachment.sizeBytes > hub.settings.maxDocumentBytes) {
      final maxMb = (hub.settings.ukuranDokumenMaksKb / 1024).toStringAsFixed(1);
      return 'Ukuran lampiran melebihi batas $maxMb MB.';
    }

    // Overlap check against existing pending/approved requests
    for (final existing in hub.requests) {
      if (existing.status == ApprovalStatus.rejected) continue;
      final existingStart = DateTime.tryParse(existing.startDate);
      final existingEnd = DateTime.tryParse(existing.endDate);
      if (existingStart == null || existingEnd == null) continue;
      final overlaps =
          !cleanEnd.isBefore(existingStart) && !cleanStart.isAfter(existingEnd);
      if (overlaps) {
        return 'Tanggal bertabrakan dengan pengajuan "${existing.title}" (${existing.formattedDateRange}).';
      }
    }

    return null;
  }

  static Future<String?> uploadAttachment({
    required int employeeId,
    required LeaveAttachmentDraft attachment,
  }) async {
    final client = Supabase.instance.client;
    final safeName = attachment.fileName
        .replaceAll(RegExp(r'\.[^.]*$'), '')
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final clipped = safeName.length > 60 ? safeName.substring(0, 60) : safeName;
    final path =
        'leave/$employeeId/${DateTime.now().millisecondsSinceEpoch}_$clipped.${attachment.extension}';
    final contentType = switch (attachment.extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      _ => 'image/jpeg',
    };

    for (final bucket in [primaryBucket, fallbackBucket]) {
      try {
        await client.storage
            .from(bucket)
            .uploadBinary(
              path,
              attachment.bytes,
              fileOptions: FileOptions(contentType: contentType, upsert: false),
            );
        return client.storage.from(bucket).getPublicUrl(path);
      } on StorageException {
        continue;
      } catch (_) {
        continue;
      }
    }

    return path;
  }

  static Future<void> submit({
    required LeaveHubData hub,
    required LeaveTypeOption type,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    LeaveCategoryOption? category,
    String? customSubJenis,
    LeaveAttachmentDraft? attachment,
  }) async {
    final validationError = validateSubmission(
      hub: hub,
      type: type,
      startDate: startDate,
      endDate: endDate,
      reason: reason,
      category: category,
      attachment: attachment,
    );
    if (validationError != null) {
      throw FormatException(validationError);
    }

    final employeeId = hub.employeeId!;
    final client = Supabase.instance.client;
    final cleanStart = DateTime(startDate.year, startDate.month, startDate.day);
    final cleanEnd = DateTime(endDate.year, endDate.month, endDate.day);
    final totalHari = cleanEnd.difference(cleanStart).inDays + 1;
    final nowIso = DateTime.now().toIso8601String();

    String? uploadedUrl;
    if (attachment != null) {
      uploadedUrl = await uploadAttachment(
        employeeId: employeeId,
        attachment: attachment,
      );
    }

    final resolvedSubJenis =
        category?.nama ?? _nonEmpty(customSubJenis) ?? type.nama;

    await client
        .from('tbl_izin_cuti')
        .insert({
          'id_karyawan': employeeId,
          'jenis': type.kode,
          'sub_jenis': resolvedSubJenis,
          'id_kategori': category?.idKategori,
          'tanggal_mulai': _dateKey(cleanStart),
          'tanggal_selesai': _dateKey(cleanEnd),
          'total_hari': totalHari,
          'alasan': reason.trim(),
          'dokumen': uploadedUrl,
          'status': 'pending',
          'created_at': nowIso,
          'updated_at': nowIso,
        })
        .select('id_izin')
        .single();

    // Best-effort notification to direct supervisor
    if (hub.supervisorUserId != null) {
      try {
        await client.from('tbl_notifikasi').insert({
          'id_pengguna': hub.supervisorUserId!,
          'judul': 'Pengajuan ${type.nama} Baru',
          'pesan':
              '${hub.currentUserName} mengajukan $resolvedSubJenis ($totalHari hari).',
          'tipe': 'izin_cuti',
          'is_read': 0,
        });
      } on PostgrestException {
        // Ignore if RLS restricts direct notification inserts.
      }
    }
  }

  static Future<void> cancelPending(int idIzin) async {
    final deleted = await Supabase.instance.client
        .from('tbl_izin_cuti')
        .delete()
        .eq('id_izin', idIzin)
        .eq('status', 'pending')
        .select('id_izin')
        .maybeSingle();

    if (deleted == null) {
      throw StateError(
        'Pengajuan tidak dapat dibatalkan (mungkin sudah diproses atau akses ditolak).',
      );
    }
  }

  static List<LeaveRequestRecord> filterRequests({
    required List<LeaveRequestRecord> requests,
    ApprovalStatus? status,
    String? jenisKode,
    String search = '',
  }) {
    final query = search.trim().toLowerCase();
    return requests
        .where((item) {
          if (status != null && item.status != status) return false;
          if (jenisKode != null &&
              jenisKode.isNotEmpty &&
              item.jenis.toLowerCase() != jenisKode.toLowerCase()) {
            return false;
          }
          if (query.isNotEmpty) {
            final haystack = [
              item.title,
              item.jenis,
              item.subJenis ?? '',
              item.alasan,
              item.employeeName ?? '',
              item.formattedDateRange,
            ].join(' ').toLowerCase();
            if (!haystack.contains(query)) return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  static String _defaultSubtitleForCode(String kode, String nama) =>
      switch (kode) {
        'cuti' => 'Ajukan cuti tahunan atau khusus',
        'izin' => 'Ajukan izin keperluan pribadi',
        'sakit' => 'Ajukan izin karena sakit',
        'dinas' || 'dinas_luar' => 'Ajukan perjalanan dinas',
        _ => 'Ajukan $nama',
      };

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
