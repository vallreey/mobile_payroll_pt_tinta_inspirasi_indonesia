import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileData {
  static const String photoBucket = 'profile-photos';
  static const int maxPhotoBytes = 2 * 1024 * 1024;
  static const Set<String> allowedPhotoExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  const ProfileData({
    required this.userId,
    required this.username,
    required this.email,
    required this.role,
    required this.accountStatus,
    this.photoUrl,
    this.lastActive,
    this.employeeId,
    this.nik,
    this.fullName,
    this.jobTitle,
    this.departmentName,
    this.joinDate,
    this.phone,
    this.address,
    this.gender,
    this.birthDate,
    this.employmentStatus,
    this.leaveBalance,
    this.annualLeaveQuota,
    this.bankName,
    this.bankAccountNumber,
    this.bankAccountHolder,
  });

  final int userId;
  final String username;
  final String email;
  final String role;
  final String accountStatus;
  final String? photoUrl;
  final DateTime? lastActive;

  // Optional tbl_karyawan fields (null for accounts without employee record)
  final int? employeeId;
  final String? nik;
  final String? fullName;
  final String? jobTitle;
  final String? departmentName;
  final String? joinDate;
  final String? phone;
  final String? address;
  final String? gender; // 'L' or 'P'
  final String? birthDate;
  final String? employmentStatus; // 'tetap', 'kontrak', 'percobaan'
  final int? leaveBalance;
  final int? annualLeaveQuota;
  final String? bankName;
  final String? bankAccountNumber;
  final String? bankAccountHolder;

  bool get hasEmployeeData => employeeId != null;
  bool get isActive => accountStatus.toLowerCase() == 'aktif';

  String get displayName {
    final trimmedFull = fullName?.trim();
    if (trimmedFull != null && trimmedFull.isNotEmpty) return trimmedFull;
    if (username.trim().isNotEmpty) return username.trim();
    return roleLabel;
  }

  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TI';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get roleLabel => switch (role) {
    'super_admin' => 'Super Admin',
    'hrd' => 'HRD',
    'supervisor' => 'Supervisor',
    'direktur' => 'Direktur',
    'karyawan' => 'Karyawan',
    _ => role,
  };

  String get employmentStatusLabel => switch (employmentStatus) {
    'tetap' => 'Tetap',
    'kontrak' => 'Kontrak',
    'percobaan' => 'Percobaan',
    _ => employmentStatus ?? '—',
  };

  String get genderLabel => switch (gender) {
    'L' => 'Laki-laki',
    'P' => 'Perempuan',
    _ => '—',
  };

  ProfileData copyWith({
    String? username,
    String? email,
    String? photoUrl,
    String? fullName,
    String? phone,
    String? address,
    String? gender,
    String? birthDate,
  }) {
    return ProfileData(
      userId: userId,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role,
      accountStatus: accountStatus,
      photoUrl: photoUrl ?? this.photoUrl,
      lastActive: lastActive,
      employeeId: employeeId,
      nik: nik,
      fullName: fullName ?? this.fullName,
      jobTitle: jobTitle,
      departmentName: departmentName,
      joinDate: joinDate,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      employmentStatus: employmentStatus,
      leaveBalance: leaveBalance,
      annualLeaveQuota: annualLeaveQuota,
      bankName: bankName,
      bankAccountNumber: bankAccountNumber,
      bankAccountHolder: bankAccountHolder,
    );
  }

  static Future<ProfileData> load() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final account = await client
        .from('tbl_pengguna')
        .select(
          'id_pengguna,username,email,role,status,status_persetujuan,'
          'foto_profil,terakhir_aktif',
        )
        .eq('auth_id', user.id)
        .maybeSingle();

    if (account == null) {
      throw StateError('Profil akun Supabase tidak ditemukan di tbl_pengguna.');
    }

    final userId = _intValue(account['id_pengguna']);
    if (userId == null) {
      throw StateError('ID pengguna tidak valid pada tbl_pengguna.');
    }

    final employee = await client
        .from('tbl_karyawan')
        .select(
          'id_karyawan,id_departemen,nik,nama_lengkap,jabatan,tanggal_masuk,'
          'no_telepon,alamat,jenis_kelamin,tanggal_lahir,status_kepegawaian,'
          'sisa_cuti,kuota_cuti_tahunan,nama_bank,no_rekening,'
          'nama_pemilik_rekening',
        )
        .eq('id_pengguna', userId)
        .maybeSingle();

    String? departmentName;
    final departmentId = _intValue(employee?['id_departemen']);
    if (departmentId != null) {
      final department = await client
          .from('tbl_departemen')
          .select('nama_departemen')
          .eq('id_departemen', departmentId)
          .maybeSingle();
      departmentName = department?['nama_departemen']?.toString();
    }

    final photoRaw = account['foto_profil']?.toString();
    final photoUrl = (photoRaw != null && photoRaw.isNotEmpty)
        ? photoRaw
        : null;

    return ProfileData(
      userId: userId,
      username: account['username']?.toString() ?? '',
      email: account['email']?.toString() ?? user.email ?? '',
      role: account['role']?.toString() ?? 'karyawan',
      accountStatus: account['status']?.toString() ?? 'aktif',
      photoUrl: photoUrl,
      lastActive: DateTime.tryParse(account['terakhir_aktif']?.toString() ?? ''),
      employeeId: _intValue(employee?['id_karyawan']),
      nik: employee?['nik']?.toString(),
      fullName: employee?['nama_lengkap']?.toString(),
      jobTitle: employee?['jabatan']?.toString(),
      departmentName: departmentName,
      joinDate: employee?['tanggal_masuk']?.toString(),
      phone: employee?['no_telepon']?.toString(),
      address: employee?['alamat']?.toString(),
      gender: employee?['jenis_kelamin']?.toString(),
      birthDate: employee?['tanggal_lahir']?.toString(),
      employmentStatus: employee?['status_kepegawaian']?.toString(),
      leaveBalance: _intValue(employee?['sisa_cuti']),
      annualLeaveQuota: _intValue(employee?['kuota_cuti_tahunan']),
      bankName: employee?['nama_bank']?.toString(),
      bankAccountNumber: employee?['no_rekening']?.toString(),
      bankAccountHolder: employee?['nama_pemilik_rekening']?.toString(),
    );
  }

  static Future<ProfileSaveResult> saveChanges({
    required ProfileData original,
    required String username,
    required String email,
    String? fullName,
    String? phone,
    String? address,
    String? gender,
    String? birthDate,
  }) async {
    final client = Supabase.instance.client;
    final trimmedUsername = username.trim();
    final trimmedEmail = email.trim();

    await client
        .from('tbl_pengguna')
        .update({
          'username': trimmedUsername,
          'email': trimmedEmail,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id_pengguna', original.userId);

    var emailConfirmationPending = false;
    final currentAuthEmail = client.auth.currentUser?.email?.trim();
    if (trimmedEmail.isNotEmpty &&
        trimmedEmail.toLowerCase() != (currentAuthEmail ?? '').toLowerCase()) {
      await client.auth.updateUser(UserAttributes(email: trimmedEmail));
      emailConfirmationPending = true;
    }

    if (original.hasEmployeeData) {
      await client
          .from('tbl_karyawan')
          .update({
            if (fullName != null && fullName.trim().isNotEmpty)
              'nama_lengkap': fullName.trim(),
            'no_telepon': _emptyToNull(phone),
            'alamat': _emptyToNull(address),
            'jenis_kelamin': _emptyToNull(gender),
            'tanggal_lahir': _emptyToNull(birthDate),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id_karyawan', original.employeeId!);
    }

    return ProfileSaveResult(
      profile: original.copyWith(
        username: trimmedUsername,
        email: trimmedEmail,
        fullName: fullName?.trim().isNotEmpty == true ? fullName!.trim() : null,
        phone: _emptyToNull(phone),
        address: _emptyToNull(address),
        gender: _emptyToNull(gender),
        birthDate: _emptyToNull(birthDate),
      ),
      emailConfirmationPending: emailConfirmationPending,
    );
  }

  static Uint8List cropToSquareJpeg(Uint8List rawBytes, {int maxSize = 512}) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      throw const FormatException('File gambar tidak valid atau rusak.');
    }

    final oriented = img.bakeOrientation(decoded);
    final side = oriented.width < oriented.height
        ? oriented.width
        : oriented.height;
    final offsetX = (oriented.width - side) ~/ 2;
    final offsetY = (oriented.height - side) ~/ 2;

    var square = img.copyCrop(
      oriented,
      x: offsetX,
      y: offsetY,
      width: side,
      height: side,
    );

    if (side > maxSize) {
      square = img.copyResize(
        square,
        width: maxSize,
        height: maxSize,
        interpolation: img.Interpolation.linear,
      );
    }

    return Uint8List.fromList(img.encodeJpg(square, quality: 85));
  }

  static Future<String> uploadProfilePhoto({
    required ProfileData original,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final dotIndex = fileName.lastIndexOf('.');
    final extension = dotIndex >= 0
        ? fileName.substring(dotIndex + 1).toLowerCase()
        : '';
    if (!allowedPhotoExtensions.contains(extension)) {
      throw const FormatException(
        'Format foto harus JPG, JPEG, PNG, atau WEBP.',
      );
    }
    if (bytes.length > maxPhotoBytes) {
      throw const FormatException('Ukuran foto maksimal 2 MB.');
    }

    final croppedBytes = cropToSquareJpeg(bytes);
    final client = Supabase.instance.client;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath = 'avatars/${original.userId}_$timestamp.jpg';

    await client.storage
        .from(photoBucket)
        .uploadBinary(
          storagePath,
          croppedBytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );

    final publicUrl = client.storage
        .from(photoBucket)
        .getPublicUrl(storagePath);

    await client
        .from('tbl_pengguna')
        .update({
          'foto_profil': publicUrl,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id_pengguna', original.userId);

    return publicUrl;
  }

  static Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    // Re-authenticate to verify the current password before changing it.
    await client.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );

    await client.auth.updateUser(UserAttributes(password: newPassword));
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }
}

class ProfileSaveResult {
  const ProfileSaveResult({
    required this.profile,
    this.emailConfirmationPending = false,
  });

  final ProfileData profile;
  final bool emailConfirmationPending;
}
