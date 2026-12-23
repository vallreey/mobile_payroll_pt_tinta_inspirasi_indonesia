import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/announcement_data.dart';

void main() {
  test(
    'announcement record parses existing schema columns and departments',
    () {
      final announcement = AnnouncementRecord.fromMap(
        {
          'id_pengumuman': 42,
          'judul': 'Jadwal libur',
          'isi': 'Kantor libur pada hari Senin.',
          'target': 'departemen',
          'id_departemen': 3,
          'dibuat_oleh': 7,
          'created_at': '2026-12-20T08:00:00Z',
          'updated_at': '2026-12-20T09:00:00Z',
        },
        departmentNames: const {3: 'HR'},
        linkedDepartmentIds: const {4},
      );

      expect(announcement.id, 42);
      expect(announcement.title, 'Jadwal libur');
      expect(announcement.departmentIds, [3, 4]);
      expect(announcement.audienceLabel, 'HR');
      expect(announcement.createdAt, DateTime.utc(2026, 12, 20, 8));
    },
  );

  test('announcement record rejects malformed server data', () {
    expect(
      () => AnnouncementRecord.fromMap({
        'id_pengumuman': 'not-an-id',
        'judul': 'Info',
        'isi': 'Pengumuman',
        'target': 'semua',
      }),
      throwsFormatException,
    );
  });

  test('announcement record recognizes existing all-employee targets', () {
    final announcement = AnnouncementRecord.fromMap({
      'id_pengumuman': 8,
      'judul': 'Informasi',
      'isi': 'Untuk semua.',
      'target': 'everyone',
    });

    expect(announcement.audienceLabel, 'Semua karyawan');
  });

  test(
    'announcement save rejects invalid input before contacting Supabase',
    () {
      expect(
        AnnouncementData.save(
          title: ' ',
          body: 'Isi',
          target: allEmployeesTarget,
          departmentIds: const [],
        ),
        throwsFormatException,
      );
      expect(
        AnnouncementData.save(
          title: 'Judul',
          body: ' ',
          target: allEmployeesTarget,
          departmentIds: const [],
        ),
        throwsFormatException,
      );
      expect(
        AnnouncementData.save(
          title: 'Judul',
          body: 'Isi',
          target: departmentTarget,
          departmentIds: const [],
        ),
        throwsFormatException,
      );
      expect(
        AnnouncementData.save(
          title: 'Judul',
          body: 'Isi',
          target: 'invalid',
          departmentIds: const [],
        ),
        throwsFormatException,
      );
    },
  );
}
