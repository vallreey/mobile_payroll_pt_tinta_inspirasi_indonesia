import 'package:supabase_flutter/supabase_flutter.dart';

class AnnouncementData {
  const AnnouncementData({
    required this.isSuperAdmin,
    required this.items,
    this.migrationPending = false,
  });

  final bool isSuperAdmin;
  final List<AnnouncementRecord> items;
  final bool migrationPending;

  static Future<AnnouncementData> load({required bool isSuperAdmin}) async {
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

    try {
      final List<Map<String, dynamic>> rows;
      if (isSuperAdmin) {
        rows = await client
            .from('tbl_pengumuman')
            .select(
              'id,title,body,is_published,created_at,updated_at,published_at',
            )
            .order('created_at', ascending: false);
      } else {
        rows = await client
            .from('tbl_pengumuman')
            .select(
              'id,title,body,is_published,created_at,updated_at,published_at',
            )
            .eq('is_published', true)
            .order('published_at', ascending: false);
      }

      return AnnouncementData(
        isSuperAdmin: isSuperAdmin,
        items: rows.map(AnnouncementRecord.fromMap).toList(growable: false),
      );
    } on PostgrestException catch (error) {
      if (!isMissingAnnouncementsSchemaError(error)) rethrow;
      return AnnouncementData(
        isSuperAdmin: isSuperAdmin,
        items: const [],
        migrationPending: true,
      );
    }
  }

  static bool isMissingAnnouncementsSchemaError(PostgrestException error) {
    final message = '${error.message} ${error.details}'.toLowerCase();
    final mentionsAnnouncementsTable = message.contains('tbl_pengumuman');
    final expectedColumnIsMissing =
        [
          'id',
          'title',
          'body',
          'is_published',
          'created_at',
          'updated_at',
          'published_at',
        ].any(
          (column) =>
              message.contains('tbl_pengumuman.$column') ||
              message.contains('tbl_pengumuman"."$column'),
        );
    return error.code == 'PGRST205' ||
        error.code == '42P01' ||
        (mentionsAnnouncementsTable &&
            (error.code == '404' ||
                error.code == '42703' ||
                message.contains('pgrst205') ||
                message.contains('could not find the table') ||
                (expectedColumnIsMissing &&
                    (message.contains('does not exist') ||
                        message.contains('could not find')))));
  }

  static Future<void> save({
    String? id,
    required String title,
    required String body,
    required bool isPublished,
    DateTime? existingPublishedAt,
  }) async {
    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 120) {
      throw const FormatException('Judul harus berisi 1–120 karakter.');
    }
    if (cleanBody.isEmpty || cleanBody.length > 5000) {
      throw const FormatException('Isi harus berisi 1–5000 karakter.');
    }

    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final now = DateTime.now();
    final publishedAt = isPublished
        ? (existingPublishedAt ?? now).toIso8601String()
        : null;
    final values = {
      'title': cleanTitle,
      'body': cleanBody,
      'is_published': isPublished,
      'updated_at': now.toIso8601String(),
      'published_at': publishedAt,
    };

    if (id == null) {
      await client
          .from('tbl_pengumuman')
          .insert({...values, 'created_by': userId})
          .select('id')
          .single();
      return;
    }

    final updated = await client
        .from('tbl_pengumuman')
        .update(values)
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw StateError('Pengumuman tidak ditemukan atau akses ditolak.');
    }
  }

  static Future<void> delete(String id) async {
    final deleted = await Supabase.instance.client
        .from('tbl_pengumuman')
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (deleted == null) {
      throw StateError('Pengumuman tidak ditemukan atau akses ditolak.');
    }
  }
}

class AnnouncementRecord {
  const AnnouncementRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.isPublished,
    required this.createdAt,
    required this.updatedAt,
    required this.publishedAt,
  });

  final String id;
  final String title;
  final String body;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? publishedAt;

  factory AnnouncementRecord.fromMap(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    final title = row['title']?.toString();
    final body = row['body']?.toString();
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    final updatedAt = DateTime.tryParse(row['updated_at']?.toString() ?? '');
    if (id == null ||
        title == null ||
        body == null ||
        createdAt == null ||
        updatedAt == null ||
        row['is_published'] is! bool) {
      throw const FormatException('Data pengumuman dari server tidak valid.');
    }

    final publishedAtValue = row['published_at']?.toString();
    final publishedAt = publishedAtValue == null
        ? null
        : DateTime.tryParse(publishedAtValue);
    if (publishedAtValue != null && publishedAt == null) {
      throw const FormatException('Tanggal publikasi tidak valid.');
    }

    return AnnouncementRecord(
      id: id,
      title: title,
      body: body,
      isPublished: row['is_published'] as bool,
      createdAt: createdAt,
      updatedAt: updatedAt,
      publishedAt: publishedAt,
    );
  }
}
