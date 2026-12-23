import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/location_tracking_page.dart';

void main() {
  group('TrackingData.latestRecordsFromRows', () {
    test('uses the newest live tracking point and ignores invalid points', () {
      final records = TrackingData.latestRecordsFromRows(
        trackingRows: [
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'waktu': '18:00:00',
            'latitude': -7.4,
            'longitude': 109.2,
            'keterangan': 'Lokasi real-time',
          },
          {
            'id_karyawan': 8,
            'tanggal': '2026-12-23',
            'waktu': '18:05:00',
            'latitude': 91,
            'longitude': 109.2,
            'keterangan': 'Koordinat tidak valid',
          },
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'waktu': '18:06:00',
            'latitude': -7.5,
            'longitude': 109.3,
            'keterangan': 'Check-in di Kantor Pusat',
          },
        ],
        employeeIds: {7},
      );

      expect(records, hasLength(1));
      expect(records.single.employeeId, 7);
      expect(records.single.latitude, -7.4);
      expect(records.single.longitude, 109.2);
    });

    test('returns no records when every row is invalid or out of scope', () {
      final records = TrackingData.latestRecordsFromRows(
        trackingRows: [
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'waktu': '18:00:00',
            'latitude': 'not-a-number',
            'longitude': 109.2,
            'keterangan': 'Invalid latitude',
          },
          {
            'id_karyawan': 8,
            'tanggal': '2026-12-23',
            'waktu': '18:05:00',
            'latitude': -7.4,
            'longitude': 109.2,
            'keterangan': 'Outside employee scope',
          },
          {
            'id_karyawan': 7,
            'tanggal': '2026-12-23',
            'waktu': '18:06:00',
            'latitude': 91,
            'longitude': 109.2,
            'keterangan': 'Outside coordinate range',
          },
        ],
        employeeIds: {7},
      );

      expect(records, isEmpty);
    });
  });

  group('TrackingData.simulatedRoute', () {
    test('creates an ordered, tagged route ready for the tracking table', () {
      final start = DateTime(2026, 12, 23, 12);
      final route = TrackingData.simulatedRoute(
        employeeId: 7,
        startLatitude: -7.4243,
        startLongitude: 109.2302,
        simulationId: 'demo1',
        now: start,
      );

      expect(route, hasLength(10));
      expect(
        route.first.recordedAt,
        start.subtract(const Duration(minutes: 27)),
      );
      expect(route.last.recordedAt, start);
      expect(route.every((record) => record.isSimulation), isTrue);
      expect(route.first.displayDescription, 'Titik 1');
      expect(route.first.toInsertMap(), {
        'id_karyawan': 7,
        'tanggal': '2026-12-23',
        'waktu': '11:33:00',
        'latitude': -7.4243,
        'longitude': 109.2302,
        'keterangan': '[SIMULASI:demo1] Titik 1',
      });
    });

    test('recognizes simulation markers from Supabase tracking rows', () {
      final record = TrackingRecord.fromMap({
        'id_karyawan': 7,
        'tanggal': '2026-12-23',
        'waktu': '12:00:00',
        'latitude': -7.4243,
        'longitude': 109.2302,
        'keterangan': '[SIMULASI:demo1] Titik 1',
      });

      expect(record.isSimulation, isTrue);
      expect(record.displayDescription, 'Titik 1');
    });
  });
}
