import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

enum AttendanceAction {
  checkIn('Check-in'),
  checkOut('Check-out');

  const AttendanceAction(this.label);
  final String label;
}

class AttendanceDestination {
  const AttendanceDestination({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.idTujuan,
    this.description,
  });

  final int? idTujuan;
  final String name;
  final double latitude;
  final double longitude;
  final String? description;

  static const defaultOffice = AttendanceDestination(
    name: 'Kantor Pusat - Purwokerto',
    latitude: -7.4243,
    longitude: 109.2302,
    description: 'Lokasi default kantor pusat',
  );
}

class DailyAttendanceRecord {
  const DailyAttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.date,
    required this.checkIn,
    required this.status,
    required this.approvalStatus,
    this.destinationId,
    this.locationName,
    this.checkOut,
    this.photoIn,
    this.photoOut,
    this.latIn,
    this.longIn,
    this.latOut,
    this.longOut,
    this.note,
    this.employeeName,
  });

  final int id;
  final int employeeId;
  final int? destinationId;
  final String? locationName;
  final String date;
  final String checkIn;
  final String? checkOut;
  final String? photoIn;
  final String? photoOut;
  final double? latIn;
  final double? longIn;
  final double? latOut;
  final double? longOut;
  final String status; // 'hadir' | 'terlambat' | 'alpha'
  final String approvalStatus; // 'pending' | 'approved' | 'rejected'
  final String? note;
  final String? employeeName;

  bool get hasCheckedOut => checkOut != null && checkOut!.trim().isNotEmpty;

  String get formattedWorkDuration =>
      AttendanceDataService.computeWorkDurationLabel(checkIn, checkOut);

  String get statusLabel => switch (status.toLowerCase()) {
    'hadir' => 'On-Time',
    'terlambat' => 'Terlambat',
    'alpha' => 'Alpha',
    _ => status,
  };

  String get approvalLabel => switch (approvalStatus.toLowerCase()) {
    'approved' => 'Approved',
    'rejected' => 'Rejected',
    _ => 'Pending',
  };

  factory DailyAttendanceRecord.fromMap(
    Map<String, dynamic> row, {
    String? employeeName,
  }) {
    return DailyAttendanceRecord(
      id: AttendanceDataService.toInt(row['id_absensi']) ?? 0,
      employeeId: AttendanceDataService.toInt(row['id_karyawan']) ?? 0,
      destinationId: AttendanceDataService.toInt(row['id_tujuan']),
      locationName: AttendanceDataService.nonEmpty(
        row['nama_lokasi']?.toString(),
      ),
      date: row['tanggal']?.toString() ?? '',
      checkIn: AttendanceDataService.formatTimeShort(row['jam_masuk']?.toString()) ?? '—',
      checkOut: AttendanceDataService.formatTimeShort(row['jam_keluar']?.toString()),
      photoIn: AttendanceDataService.nonEmpty(row['foto_masuk']?.toString()),
      photoOut: AttendanceDataService.nonEmpty(row['foto_keluar']?.toString()),
      latIn: AttendanceDataService.toDouble(row['lat_masuk']),
      longIn: AttendanceDataService.toDouble(row['long_masuk']),
      latOut: AttendanceDataService.toDouble(row['lat_keluar']),
      longOut: AttendanceDataService.toDouble(row['long_keluar']),
      status: row['status']?.toString() ?? 'hadir',
      approvalStatus: row['status_persetujuan']?.toString() ?? 'pending',
      note: AttendanceDataService.nonEmpty(row['keterangan']?.toString()),
      employeeName: employeeName,
    );
  }
}

class WeeklyDayStat {
  const WeeklyDayStat({
    required this.shortLabel,
    required this.dateKey,
    required this.status,
    required this.fillRatio,
    required this.isWeekend,
    required this.isFuture,
  });

  final String shortLabel;
  final String dateKey;
  final String? status; // 'hadir' | 'terlambat' | 'alpha' | null
  final double fillRatio; // 0.0 .. 1.0
  final bool isWeekend;
  final bool isFuture;
}

class AttendanceLocationResult {
  const AttendanceLocationResult({
    required this.latitude,
    required this.longitude,
    required this.locationName,
    this.destinationId,
    this.accuracyMeters,
    this.usedFallback = false,
  });

  final double latitude;
  final double longitude;
  final String locationName;
  final int? destinationId;
  final double? accuracyMeters;
  final bool usedFallback;
}

class AttendanceSubmissionResult {
  const AttendanceSubmissionResult({
    required this.action,
    required this.record,
    required this.timestamp,
    required this.locationName,
    required this.statusLabel,
  });

  final AttendanceAction action;
  final DailyAttendanceRecord record;
  final DateTime timestamp;
  final String locationName;
  final String statusLabel;
}

class AttendanceOverviewData {
  const AttendanceOverviewData({
    required this.currentUserId,
    required this.employeeName,
    required this.role,
    required this.isSuperAdmin,
    required this.weeklyStats,
    required this.weeklyPresentCount,
    required this.weeklyLateCount,
    required this.weeklyAbsentCount,
    required this.leaveBalance,
    required this.monthlyPermitCount,
    required this.monthlySickCount,
    required this.recentRecords,
    required this.destinations,
    this.employeeId,
    this.todayRecord,
    this.workStartHour = 9,
    this.workStartMinute = 0,
    this.todayTeamPresentCount = 0,
  });

  final int currentUserId;
  final int? employeeId;
  final String employeeName;
  final String role;
  final bool isSuperAdmin;
  final DailyAttendanceRecord? todayRecord;
  final List<WeeklyDayStat> weeklyStats;
  final int weeklyPresentCount;
  final int weeklyLateCount;
  final int weeklyAbsentCount;
  final int leaveBalance;
  final int monthlyPermitCount;
  final int monthlySickCount;
  final List<DailyAttendanceRecord> recentRecords;
  final List<AttendanceDestination> destinations;
  final int workStartHour;
  final int workStartMinute;
  final int todayTeamPresentCount;

  bool get canRecordAttendance => employeeId != null;

  AttendanceAction? get nextAction {
    if (!canRecordAttendance) return null;
    if (todayRecord == null) return AttendanceAction.checkIn;
    if (!todayRecord!.hasCheckedOut) return AttendanceAction.checkOut;
    return null;
  }

  AttendanceDestination get primaryDestination => destinations.isNotEmpty
      ? destinations.first
      : AttendanceDestination.defaultOffice;
}

class AttendanceDataService {
  static const String primaryPhotoBucket = 'attendance-photos';
  static const String fallbackPhotoBucket = 'profile-photos';

  static Future<AttendanceOverviewData> load({DateTime? nowOverride}) async {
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

    final currentUserId = toInt(account['id_pengguna']);
    if (currentUserId == null) {
      throw StateError('ID pengguna tidak valid pada tbl_pengguna.');
    }

    final role = account['role']?.toString() ?? 'karyawan';
    final isSuperAdmin = role == 'super_admin';

    // Load own employee record (even super_admin might have one)
    Map<String, dynamic>? ownEmployee;
    try {
      ownEmployee = await client
          .from('tbl_karyawan')
          .select('id_karyawan,nama_lengkap,jabatan,sisa_cuti,status')
          .eq('id_pengguna', currentUserId)
          .maybeSingle();
    } on PostgrestException {
      ownEmployee = null;
    }

    final employeeId = toInt(ownEmployee?['id_karyawan']);
    final employeeName =
        nonEmpty(ownEmployee?['nama_lengkap']?.toString()) ??
        nonEmpty(account['username']?.toString()) ??
        (isSuperAdmin ? 'Super Admin' : 'Karyawan');
    final leaveBalance = toInt(ownEmployee?['sisa_cuti']) ?? 0;

    // Optional work-start time setting from tbl_pengaturan_aplikasi
    var workStartHour = 9;
    var workStartMinute = 0;
    AttendanceDestination officeDestination =
        AttendanceDestination.defaultOffice;
    try {
      final settingsRows = await client
          .from('tbl_pengaturan_aplikasi')
          .select('kunci,nilai')
          .limit(30);
      for (final row in settingsRows) {
        final key = row['kunci']?.toString().toLowerCase() ?? '';
        final value = row['nilai'];
        if (key.contains('jam_masuk') || key.contains('work_start')) {
          final parsed = _parseTimeParts(value);
          if (parsed != null) {
            workStartHour = parsed.$1;
            workStartMinute = parsed.$2;
          }
        } else if (key.contains('kantor') || key.contains('office')) {
          if (value is Map) {
            final lat = toDouble(value['latitude'] ?? value['lat']);
            final lng = toDouble(value['longitude'] ?? value['lng'] ?? value['long']);
            final name = nonEmpty(value['nama']?.toString() ?? value['name']?.toString());
            if (lat != null && lng != null) {
              officeDestination = AttendanceDestination(
                name: name ?? AttendanceDestination.defaultOffice.name,
                latitude: lat,
                longitude: lng,
              );
            }
          }
        }
      }
    } on PostgrestException {
      // Optional settings lookup.
    }

    // Load assigned & saved destinations
    final destinations = <AttendanceDestination>[];
    if (employeeId != null) {
      try {
        final goalRows = await client
            .from('tbl_penugasan_lokasi_tujuan')
            .select('id_tujuan,nama_lokasi,keterangan,latitude,longitude')
            .eq('id_karyawan', employeeId)
            .order('created_at', ascending: false);
        for (final row in goalRows) {
          final lat = toDouble(row['latitude']);
          final lng = toDouble(row['longitude']);
          final name = nonEmpty(row['nama_lokasi']?.toString());
          if (lat != null && lng != null && name != null) {
            destinations.add(
              AttendanceDestination(
                idTujuan: toInt(row['id_tujuan']),
                name: name,
                latitude: lat,
                longitude: lng,
                description: nonEmpty(row['keterangan']?.toString()),
              ),
            );
          }
        }
      } on PostgrestException {
        // Optional lookup.
      }
    }

    try {
      final customRows = await client
          .from('tbl_lokasi_kustom')
          .select('nama_lokasi,keterangan,latitude,longitude')
          .order('nama_lokasi');
      for (final row in customRows) {
        final lat = toDouble(row['latitude']);
        final lng = toDouble(row['longitude']);
        final name = nonEmpty(row['nama_lokasi']?.toString());
        if (lat != null && lng != null && name != null) {
          final exists = destinations.any(
            (item) => item.name.toLowerCase() == name.toLowerCase(),
          );
          if (!exists) {
            destinations.add(
              AttendanceDestination(
                name: name,
                latitude: lat,
                longitude: lng,
                description: nonEmpty(row['keterangan']?.toString()),
              ),
            );
          }
        }
      }
    } on PostgrestException {
      // Optional lookup.
    }

    if (!destinations.any(
      (item) =>
          item.name.toLowerCase() == officeDestination.name.toLowerCase(),
    )) {
      destinations.add(officeDestination);
    }

    final now = nowOverride ?? DateTime.now();
    final todayKey = dateKey(now);
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));

    // Fetch attendance records
    List<DailyAttendanceRecord> recentRecords = const [];
    DailyAttendanceRecord? todayRecord;
    List<DailyAttendanceRecord> weekRecords = const [];
    var todayTeamPresentCount = 0;

    if (employeeId != null) {
      final rows = await client
          .from('tbl_absensi')
          .select(
            'id_absensi,id_karyawan,id_tujuan,nama_lokasi,tanggal,jam_masuk,'
            'jam_keluar,foto_masuk,foto_keluar,lat_masuk,long_masuk,'
            'lat_keluar,long_keluar,status,status_persetujuan,keterangan',
          )
          .eq('id_karyawan', employeeId)
          .order('tanggal', ascending: false)
          .limit(31);

      recentRecords = rows
          .map(
            (row) => DailyAttendanceRecord.fromMap(
              row,
              employeeName: employeeName,
            ),
          )
          .toList(growable: false);

      for (final record in recentRecords) {
        if (record.date == todayKey) {
          todayRecord = record;
          break;
        }
      }

      final startKey = dateKey(monday);
      final endKey = dateKey(sunday);
      weekRecords = recentRecords
          .where(
            (record) =>
                record.date.compareTo(startKey) >= 0 &&
                record.date.compareTo(endKey) <= 0,
          )
          .toList(growable: false);
    } else if (isSuperAdmin) {
      // Super admin without tbl_karyawan row: show recent company attendance
      final employeeNames = <int, String>{};
      try {
        final empRows = await client
            .from('tbl_karyawan')
            .select('id_karyawan,nama_lengkap');
        for (final row in empRows) {
          final id = toInt(row['id_karyawan']);
          final name = nonEmpty(row['nama_lengkap']?.toString());
          if (id != null && name != null) employeeNames[id] = name;
        }
      } on PostgrestException {
        // Optional lookup.
      }

      final rows = await client
          .from('tbl_absensi')
          .select(
            'id_absensi,id_karyawan,id_tujuan,nama_lokasi,tanggal,jam_masuk,'
            'jam_keluar,foto_masuk,foto_keluar,lat_masuk,long_masuk,'
            'lat_keluar,long_keluar,status,status_persetujuan,keterangan',
          )
          .order('tanggal', ascending: false)
          .order('jam_masuk', ascending: false)
          .limit(30);

      recentRecords = rows
          .map(
            (row) => DailyAttendanceRecord.fromMap(
              row,
              employeeName: employeeNames[toInt(row['id_karyawan'])],
            ),
          )
          .toList(growable: false);

      todayTeamPresentCount = recentRecords
          .where(
            (record) =>
                record.date == todayKey &&
                record.approvalStatus != 'rejected' &&
                (record.status == 'hadir' || record.status == 'terlambat'),
          )
          .length;

      final startKey = dateKey(monday);
      final endKey = dateKey(sunday);
      weekRecords = recentRecords
          .where(
            (record) =>
                record.date.compareTo(startKey) >= 0 &&
                record.date.compareTo(endKey) <= 0,
          )
          .toList(growable: false);
    }

    // Monthly permit & sick summary from v_rekap_absensi
    var monthlyPermitCount = 0;
    var monthlySickCount = 0;
    try {
      final List<Map<String, dynamic>> recapRows;
      if (employeeId != null) {
        recapRows = await client
            .from('v_rekap_absensi')
            .select('total_izin,total_sakit')
            .eq('id_karyawan', employeeId)
            .eq('tahun', now.year)
            .eq('bulan', now.month);
      } else {
        recapRows = await client
            .from('v_rekap_absensi')
            .select('total_izin,total_sakit')
            .eq('tahun', now.year)
            .eq('bulan', now.month);
      }
      for (final row in recapRows) {
        monthlyPermitCount += toInt(row['total_izin']) ?? 0;
        monthlySickCount += toInt(row['total_sakit']) ?? 0;
      }
    } on PostgrestException {
      // Optional view lookup.
    }

    final weeklyStats = buildWeeklyStats(weekRecords, now: now);
    final weeklyPresentCount = weekRecords
        .where(
          (record) =>
              record.approvalStatus != 'rejected' &&
              (record.status == 'hadir' || record.status == 'terlambat'),
        )
        .length;
    final weeklyLateCount = weekRecords
        .where(
          (record) =>
              record.approvalStatus != 'rejected' &&
              record.status == 'terlambat',
        )
        .length;
    final weeklyAbsentCount = weekRecords
        .where(
          (record) =>
              record.approvalStatus != 'rejected' && record.status == 'alpha',
        )
        .length;

    return AttendanceOverviewData(
      currentUserId: currentUserId,
      employeeId: employeeId,
      employeeName: employeeName,
      role: role,
      isSuperAdmin: isSuperAdmin,
      todayRecord: todayRecord,
      weeklyStats: weeklyStats,
      weeklyPresentCount: weeklyPresentCount,
      weeklyLateCount: weeklyLateCount,
      weeklyAbsentCount: weeklyAbsentCount,
      leaveBalance: leaveBalance,
      monthlyPermitCount: monthlyPermitCount,
      monthlySickCount: monthlySickCount,
      recentRecords: recentRecords,
      destinations: destinations,
      workStartHour: workStartHour,
      workStartMinute: workStartMinute,
      todayTeamPresentCount: todayTeamPresentCount,
    );
  }

  static Future<AttendanceLocationResult> captureCurrentLocation({
    required List<AttendanceDestination> destinations,
    AttendanceDestination? preferredDestination,
  }) async {
    final fallbackTarget =
        preferredDestination ??
        (destinations.isNotEmpty
            ? destinations.first
            : AttendanceDestination.defaultOffice);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return AttendanceLocationResult(
          latitude: fallbackTarget.latitude,
          longitude: fallbackTarget.longitude,
          locationName: fallbackTarget.name,
          destinationId: fallbackTarget.idTujuan,
          usedFallback: true,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return AttendanceLocationResult(
          latitude: fallbackTarget.latitude,
          longitude: fallbackTarget.longitude,
          locationName: fallbackTarget.name,
          destinationId: fallbackTarget.idTujuan,
          usedFallback: true,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      // Match nearest known destination within 350m, else use preferred name or GPS coordinates
      AttendanceDestination? matched;
      double minDistance = double.infinity;
      for (final destination in destinations) {
        final distance = distanceMeters(
          position.latitude,
          position.longitude,
          destination.latitude,
          destination.longitude,
        );
        if (distance < minDistance) {
          minDistance = distance;
          matched = destination;
        }
      }

      if (matched != null && minDistance <= 350) {
        return AttendanceLocationResult(
          latitude: position.latitude,
          longitude: position.longitude,
          locationName: matched.name,
          destinationId: matched.idTujuan,
          accuracyMeters: position.accuracy,
        );
      }

      return AttendanceLocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
        locationName: preferredDestination?.name ??
            'Lokasi GPS (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})',
        destinationId: preferredDestination?.idTujuan,
        accuracyMeters: position.accuracy,
      );
    } catch (_) {
      return AttendanceLocationResult(
        latitude: fallbackTarget.latitude,
        longitude: fallbackTarget.longitude,
        locationName: fallbackTarget.name,
        destinationId: fallbackTarget.idTujuan,
        usedFallback: true,
      );
    }
  }

  static Uint8List compressSelfieJpeg(
    Uint8List rawBytes, {
    int maxDimension = 900,
    int quality = 82,
  }) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      return rawBytes;
    }
    final resized =
        (decoded.width > maxDimension || decoded.height > maxDimension)
        ? img.copyResize(
            decoded,
            width: decoded.width >= decoded.height ? maxDimension : null,
            height: decoded.height > decoded.width ? maxDimension : null,
            interpolation: img.Interpolation.linear,
          )
        : decoded;
    return Uint8List.fromList(img.encodeJpg(resized, quality: quality));
  }

  static Future<String> uploadAttendancePhoto({
    required int employeeId,
    required AttendanceAction action,
    required Uint8List jpegBytes,
    required DateTime timestamp,
  }) async {
    final client = Supabase.instance.client;
    final datePart = dateKey(timestamp);
    final actionSlug = action == AttendanceAction.checkIn
        ? 'checkin'
        : 'checkout';
    final filePath =
        'attendance/$employeeId/${datePart}_${actionSlug}_${timestamp.millisecondsSinceEpoch}.jpg';

    for (final bucket in [primaryPhotoBucket, fallbackPhotoBucket]) {
      try {
        await client.storage
            .from(bucket)
            .uploadBinary(
              filePath,
              jpegBytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );
        return client.storage.from(bucket).getPublicUrl(filePath);
      } on StorageException {
        continue;
      } catch (_) {
        continue;
      }
    }

    // Fallback reference path if storage bucket/RLS is not yet provisioned
    return filePath;
  }

  static Future<AttendanceSubmissionResult> submitAttendance({
    required AttendanceOverviewData overview,
    required AttendanceAction action,
    required Uint8List photoBytes,
    required AttendanceLocationResult location,
    String? note,
    DateTime? nowOverride,
  }) async {
    final employeeId = overview.employeeId;
    if (employeeId == null) {
      throw StateError(
        'Akun ini belum terhubung ke data karyawan pada tbl_karyawan.',
      );
    }

    final client = Supabase.instance.client;
    final now = nowOverride ?? DateTime.now();
    final today = dateKey(now);
    final timeValue = formatTimeSql(now);
    final nowIso = now.toIso8601String();
    final cleanNote = nonEmpty(note);

    final compressed = compressSelfieJpeg(photoBytes);
    final photoUrl = await uploadAttendancePhoto(
      employeeId: employeeId,
      action: action,
      jpegBytes: compressed,
      timestamp: now,
    );

    final DailyAttendanceRecord savedRecord;

    if (action == AttendanceAction.checkIn) {
      final status = computeAttendanceStatus(
        now,
        workStartHour: overview.workStartHour,
        workStartMinute: overview.workStartMinute,
      );

      final inserted = await client
          .from('tbl_absensi')
          .insert({
            'id_karyawan': employeeId,
            'id_tujuan': location.destinationId,
            'nama_lokasi': location.locationName,
            'tanggal': today,
            'jam_masuk': timeValue,
            'foto_masuk': photoUrl,
            'lat_masuk': double.parse(location.latitude.toStringAsFixed(7)),
            'long_masuk': double.parse(location.longitude.toStringAsFixed(7)),
            'status': status,
            'status_persetujuan': 'pending',
            'keterangan': ?cleanNote,
            'created_at': nowIso,
            'updated_at': nowIso,
          })
          .select(
            'id_absensi,id_karyawan,id_tujuan,nama_lokasi,tanggal,jam_masuk,'
            'jam_keluar,foto_masuk,foto_keluar,lat_masuk,long_masuk,'
            'lat_keluar,long_keluar,status,status_persetujuan,keterangan',
          )
          .single();

      savedRecord = DailyAttendanceRecord.fromMap(
        inserted,
        employeeName: overview.employeeName,
      );
    } else {
      final existing = overview.todayRecord;
      if (existing == null || existing.id == 0) {
        throw StateError(
          'Data check-in hari ini tidak ditemukan. Lakukan check-in terlebih dahulu.',
        );
      }

      final updated = await client
          .from('tbl_absensi')
          .update({
            'jam_keluar': timeValue,
            'foto_keluar': photoUrl,
            'lat_keluar': double.parse(location.latitude.toStringAsFixed(7)),
            'long_keluar': double.parse(location.longitude.toStringAsFixed(7)),
            if (cleanNote != null)
              'keterangan': existing.note != null
                  ? '${existing.note} | Pulang: $cleanNote'
                  : cleanNote,
            'updated_at': nowIso,
          })
          .eq('id_absensi', existing.id)
          .select(
            'id_absensi,id_karyawan,id_tujuan,nama_lokasi,tanggal,jam_masuk,'
            'jam_keluar,foto_masuk,foto_keluar,lat_masuk,long_masuk,'
            'lat_keluar,long_keluar,status,status_persetujuan,keterangan',
          )
          .maybeSingle();

      if (updated == null) {
        throw StateError(
          'Data absensi tidak dapat diperbarui atau akses ditolak.',
        );
      }

      savedRecord = DailyAttendanceRecord.fromMap(
        updated,
        employeeName: overview.employeeName,
      );
    }

    // Best-effort tracking log breadcrumb into tbl_tracking_lokasi
    try {
      await client.from('tbl_tracking_lokasi').insert({
        'id_karyawan': employeeId,
        'tanggal': today,
        'waktu': timeValue,
        'latitude': double.parse(location.latitude.toStringAsFixed(7)),
        'longitude': double.parse(location.longitude.toStringAsFixed(7)),
        'keterangan': '${action.label} di ${location.locationName}',
      });
    } on PostgrestException {
      // Ignore if RLS restricts direct tracking inserts.
    }

    return AttendanceSubmissionResult(
      action: action,
      record: savedRecord,
      timestamp: now,
      locationName: location.locationName,
      statusLabel: savedRecord.statusLabel,
    );
  }

  static String computeAttendanceStatus(
    DateTime checkInTime, {
    int workStartHour = 9,
    int workStartMinute = 0,
  }) {
    final currentMinutes = checkInTime.hour * 60 + checkInTime.minute;
    final cutoffMinutes = workStartHour * 60 + workStartMinute;
    return currentMinutes > cutoffMinutes ? 'terlambat' : 'hadir';
  }

  static List<WeeklyDayStat> buildWeeklyStats(
    List<DailyAttendanceRecord> records, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    const labels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    final byDate = <String, DailyAttendanceRecord>{};
    for (final record in records) {
      if (record.approvalStatus != 'rejected') {
        byDate.putIfAbsent(record.date, () => record);
      }
    }

    return List.generate(7, (index) {
      final day = monday.add(Duration(days: index));
      final key = dateKey(day);
      final record = byDate[key];
      final isWeekend = index >= 5;
      final isFuture = day.isAfter(today);

      double fillRatio = 0;
      if (record != null) {
        if (record.status == 'alpha') {
          fillRatio = 0.25;
        } else if (record.hasCheckedOut) {
          final minutes = _durationMinutes(record.checkIn, record.checkOut);
          fillRatio = minutes == null
              ? 0.85
              : (minutes / 480.0).clamp(0.35, 1.0);
        } else {
          fillRatio = record.status == 'terlambat' ? 0.55 : 0.72;
        }
      }

      return WeeklyDayStat(
        shortLabel: labels[index],
        dateKey: key,
        status: record?.status,
        fillRatio: fillRatio,
        isWeekend: isWeekend,
        isFuture: isFuture,
      );
    });
  }

  static String computeWorkDurationLabel(String? checkIn, String? checkOut) {
    final minutes = _durationMinutes(checkIn, checkOut);
    if (minutes == null) return '—';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours == 0) return '${mins}m';
    return '${hours}j ${mins}m';
  }

  static int? _durationMinutes(String? checkIn, String? checkOut) {
    if (checkIn == null || checkOut == null) return null;
    final inParts = checkIn.split(':');
    final outParts = checkOut.split(':');
    if (inParts.length < 2 || outParts.length < 2) return null;
    final inHour = int.tryParse(inParts[0]);
    final inMin = int.tryParse(inParts[1]);
    final outHour = int.tryParse(outParts[0]);
    final outMin = int.tryParse(outParts[1]);
    if (inHour == null || inMin == null || outHour == null || outMin == null) {
      return null;
    }
    final diff = (outHour * 60 + outMin) - (inHour * 60 + inMin);
    return diff >= 0 ? diff : null;
  }

  static double distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _toRadians(double deg) => deg * math.pi / 180.0;

  static String formatIndonesianFullDate(DateTime date) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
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
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String formatShortDate(String rawDate) {
    final date = DateTime.tryParse(rawDate);
    if (date == null) return rawDate;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String formatTimeSql(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}:'
      '${date.second.toString().padLeft(2, '0')}';

  static String? formatTimeShort(String? value) {
    final clean = nonEmpty(value);
    if (clean == null) return null;
    return clean.length >= 5 ? clean.substring(0, 5) : clean;
  }

  static (int, int)? _parseTimeParts(Object? value) {
    final raw = value is Map
        ? (value['jam'] ?? value['time'] ?? value['value'])?.toString()
        : value?.toString();
    if (raw == null) return null;
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw);
    if (match == null) return null;
    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null || hour > 23 || minute > 59) return null;
    return (hour, minute);
  }

  static int? toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static double? toDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  static String? nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
