import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/location_tracking_page.dart';

void main() {
  group('TrackingData.latestRecordsFromRows', () {
    test('uses the newest attendance GPS when no tracking log exists', () {
      final records = TrackingData.latestRecordsFromRows(
        trackingRows: const [],
        attendanceRows: [
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'jam_masuk': '08:00:00',
            'lat_masuk': -7.4243,
            'long_masuk': 109.2302,
            'nama_lokasi': 'Kantor Pusat',
          },
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'jam_masuk': '08:15:00',
            'jam_keluar': '17:30:00',
            'lat_masuk': -7.4243,
            'long_masuk': 109.2302,
            'lat_keluar': -7.425,
            'long_keluar': 109.231,
            'nama_lokasi': 'Kantor Pusat',
          },
        ],
        employeeIds: {7},
      );

      expect(records, hasLength(1));
      expect(records.single.latitude, -7.425);
      expect(records.single.longitude, 109.231);
      expect(records.single.recordedAt, DateTime(2026, 12, 23, 17, 30));
      expect(records.single.locationDescription, 'Kantor Pusat');
    });

    test('keeps whichever tracking or attendance location is newest', () {
      final records = TrackingData.latestRecordsFromRows(
        trackingRows: [
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'waktu': '18:00:00',
            'latitude': -7.4,
            'longitude': 109.2,
            'keterangan': 'GPS terbaru',
          },
        ],
        attendanceRows: [
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'jam_masuk': '08:00:00',
            'lat_masuk': -7.5,
            'long_masuk': 109.3,
          },
          {
            'id_karyawan': 8,
            'tanggal': '2026-12-23',
            'jam_masuk': '09:00:00',
            'lat_masuk': 91,
            'long_masuk': 109.3,
          },
        ],
        employeeIds: {7},
      );

      expect(records, hasLength(1));
      expect(records.single.latitude, -7.4);
      expect(records.single.locationDescription, 'GPS terbaru');
    });
  });
}
