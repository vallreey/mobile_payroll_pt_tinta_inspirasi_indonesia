import 'package:supabase_flutter/supabase_flutter.dart';

class AnnouncementData {
  const AnnouncementData({
    required this.isSuperAdmin,
    required this.items,
    required this.departments,
  });

  final bool isSuperAdmin;
  final List<AnnouncementRecord> items;
  final List<AnnouncementDepartment> departments;

  static Future<AnnouncementData> load({required bool isSuperAdmin}) async {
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
    if (account == null) {
      throw StateError('Profil akun Supabase tidak ditemukan.');
    }
    if (account['status'] != 'aktif' ||
        account['status_persetujuan'] != 'approved') {
      throw StateError('Akun belum aktif atau belum disetujui.');
    }

    final accountIsSuperAdmin = account['role'] == 'super_admin';
    if (isSuperAdmin != accountIsSuperAdmin) {
      throw StateError('Role akun tidak sesuai dengan halaman pengumuman.');
    }

    final rows = await client
        .from('tbl_pengumuman')
        .select(
          'id_pengumuman,judul,isi,target,id_departemen,dibuat_oleh,'
          'created_at,updated_at',
        )
        .order('created_at', ascending: false);

    final announcementIds = rows
        .map((row) => _intValue(row['id_pengumuman']))
        .whereType<int>()
        .toList(growable: false);
    final departmentLinks = announcementIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await client
              .from('tbl_pengumuman_departemen')
              .select('id_pengumuman,id_departemen')
              .inFilter('id_pengumuman', announcementIds);
    final departmentRows = await client
        .from('tbl_departemen')
        .select('id_departemen,nama_departemen')
        .order('nama_departemen');

    final departmentNames = <int, String>{};
    for (final row in departmentRows) {
      final id = _intValue(row['id_departemen']);
      final name = row['nama_departemen']?.toString();
      if (id != null && name != null) departmentNames[id] = name;
    }

    final linkedIds = <int, Set<int>>{};
    for (final row in departmentLinks) {
      final announcementId = _intValue(row['id_pengumuman']);
      final departmentId = _intValue(row['id_departemen']);
      if (announcementId != null && departmentId != null) {
        linkedIds.putIfAbsent(announcementId, () => <int>{}).add(departmentId);
      }
    }

    final items = rows
        .map(
          (row) => AnnouncementRecord.fromMap(
            row,
            departmentNames: departmentNames,
            linkedDepartmentIds:
                linkedIds[_intValue(row['id_pengumuman'])] ?? const {},
          ),
        )
        .toList(growable: false);

    return AnnouncementData(
      isSuperAdmin: isSuperAdmin,
      items: items,
      departments: departmentNames.entries
          .map(
            (entry) => AnnouncementDepartment(id: entry.key, name: entry.value),
          )
          .toList(growable: false),
    );
  }

  static Future<void> save({
    int? id,
    required String title,
    required String body,
    required String target,
    required List<int> departmentIds,
  }) async {
    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 150) {
      throw const FormatException('Judul harus berisi 1–150 karakter.');
    }
    if (cleanBody.isEmpty) {
      throw const FormatException('Isi pengumuman wajib diisi.');
    }
    if (target != allEmployeesTarget && target != departmentTarget) {
      throw const FormatException('Target pengumuman tidak valid.');
    }
    final cleanDepartmentIds = departmentIds.toSet().toList()..sort();
    if (target == departmentTarget && cleanDepartmentIds.isEmpty) {
      throw const FormatException('Pilih minimal satu departemen.');
    }

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }
    await client.rpc(
      'save_announcement',
      params: {
        'p_id_pengumuman': id,
        'p_judul': cleanTitle,
        'p_isi': cleanBody,
        'p_target': target,
        'p_department_ids': target == departmentTarget
            ? cleanDepartmentIds
            : <int>[],
      },
    );
  }

  static Future<void> delete(int id) async {
    final deleted = await Supabase.instance.client
        .from('tbl_pengumuman')
        .delete()
        .eq('id_pengumuman', id)
        .select('id_pengumuman')
        .maybeSingle();
    if (deleted == null) {
      throw StateError('Pengumuman tidak ditemukan atau akses ditolak.');
    }
  }
}

const allEmployeesTarget = 'semua';
const departmentTarget = 'departemen';

class AnnouncementDepartment {
  const AnnouncementDepartment({required this.id, required this.name});

  final int id;
  final String name;
}

class AnnouncementRecord {
  const AnnouncementRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.target,
    required this.departmentIds,
    required this.departmentNames,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String body;
  final String target;
  final List<int> departmentIds;
  final List<String> departmentNames;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isForAllEmployees =>
      const {'semua', 'all', 'everyone'}.contains(target.toLowerCase());

  String get audienceLabel => isForAllEmployees
      ? 'Semua karyawan'
      : departmentNames.isEmpty
      ? 'Departemen terpilih'
      : departmentNames.join(', ');

  factory AnnouncementRecord.fromMap(
    Map<String, dynamic> row, {
    Map<int, String> departmentNames = const {},
    Set<int> linkedDepartmentIds = const {},
  }) {
    final id = _intValue(row['id_pengumuman']);
    final title = row['judul']?.toString();
    final body = row['isi']?.toString();
    final target = row['target']?.toString();
    final createdAt = _dateValue(row['created_at']);
    final updatedAt = _dateValue(row['updated_at']);
    final primaryDepartmentId = _intValue(row['id_departemen']);
    if (id == null ||
        title == null ||
        body == null ||
        target == null ||
        target.isEmpty) {
      throw const FormatException('Data pengumuman dari server tidak valid.');
    }

    final ids = <int>{...linkedDepartmentIds, ?primaryDepartmentId}.toList()
      ..sort();

    return AnnouncementRecord(
      id: id,
      title: title,
      body: body,
      target: target,
      departmentIds: ids,
      departmentNames: ids
          .map((departmentId) => departmentNames[departmentId])
          .whereType<String>()
          .toList(growable: false),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

int? _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

DateTime? _dateValue(Object? value) {
  if (value == null) return null;
  final parsed = DateTime.tryParse(value.toString());
  if (parsed == null) {
    throw const FormatException('Tanggal pengumuman dari server tidak valid.');
  }
  return parsed;
}
