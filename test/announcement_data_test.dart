import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/announcement_data.dart';

void main() {
  test('announcement record parses publication timestamps and status', () {
    final announcement = AnnouncementRecord.fromMap({
      'id': 'e0cfed8d-aad5-4db4-b4b2-ed4595a2ea27',
      'title': 'Jadwal libur',
      'body': 'Kantor libur pada hari Senin.',
      'is_published': true,
      'created_at': '2026-12-20T08:00:00Z',
      'updated_at': '2026-12-20T09:00:00Z',
      'published_at': '2026-12-20T09:00:00Z',
    });

    expect(announcement.title, 'Jadwal libur');
    expect(announcement.isPublished, isTrue);
    expect(announcement.publishedAt, DateTime.utc(2026, 12, 20, 9));
  });

  test('announcement record rejects malformed server data', () {
    expect(
      () => AnnouncementRecord.fromMap({
        'id': 'announcement-id',
        'title': 'Info',
        'body': 'Pengumuman',
        'is_published': 'yes',
        'created_at': '2026-12-20T08:00:00Z',
        'updated_at': '2026-12-20T09:00:00Z',
      }),
      throwsFormatException,
    );
  });

  test('missing announcement columns enable preview mode', () {
    final error = PostgrestException(
      message: 'column tbl_pengumuman.id does not exist',
      code: '42703',
    );

    expect(AnnouncementData.isMissingAnnouncementsSchemaError(error), isTrue);
    expect(
      AnnouncementData.isMissingAnnouncementsSchemaError(
        PostgrestException(
          message: 'column tbl_karyawan.nama_lengkap does not exist',
          code: '42703',
        ),
      ),
      isFalse,
    );
  });
}
