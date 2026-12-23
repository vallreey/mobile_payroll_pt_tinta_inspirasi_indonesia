import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/attendance_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/attendance_page.dart';

void main() {
  Uint8List makeSamplePng() {
    final picture = img.Image(width: 120, height: 120);
    return Uint8List.fromList(img.encodePng(picture));
  }

  AttendanceOverviewData buildOverview({
    DailyAttendanceRecord? todayRecord,
    List<DailyAttendanceRecord>? recentRecords,
  }) {
    final now = DateTime(2026, 12, 23, 8, 45);
    final records =
        recentRecords ??
        [
          ?todayRecord,
          const DailyAttendanceRecord(
            id: 101,
            employeeId: 7,
            date: '2026-12-22',
            checkIn: '08:50',
            checkOut: '17:15',
            locationName: 'Kantor Pusat - Purwokerto',
            status: 'hadir',
            approvalStatus: 'approved',
            employeeName: 'Ageng Saputro',
          ),
          const DailyAttendanceRecord(
            id: 100,
            employeeId: 7,
            date: '2026-12-21',
            checkIn: '09:15',
            checkOut: '17:30',
            locationName: 'Kantor Pusat - Purwokerto',
            status: 'terlambat',
            approvalStatus: 'pending',
            employeeName: 'Ageng Saputro',
          ),
        ];

    return AttendanceOverviewData(
      currentUserId: 10,
      employeeId: 7,
      employeeName: 'Ageng Saputro',
      role: 'karyawan',
      isSuperAdmin: false,
      todayRecord: todayRecord,
      weeklyStats: AttendanceDataService.buildWeeklyStats(records, now: now),
      weeklyPresentCount: records.length,
      weeklyLateCount: 1,
      weeklyAbsentCount: 0,
      leaveBalance: 12,
      monthlyPermitCount: 3,
      monthlySickCount: 1,
      recentRecords: records,
      destinations: const [AttendanceDestination.defaultOffice],
    );
  }

  group('AttendanceDataService helpers', () {
    test('computes attendance status, work duration, and weekly bars', () {
      expect(
        AttendanceDataService.computeAttendanceStatus(
          DateTime(2026, 12, 23, 8, 59),
        ),
        'hadir',
      );
      expect(
        AttendanceDataService.computeAttendanceStatus(
          DateTime(2026, 12, 23, 9, 1),
        ),
        'terlambat',
      );
      expect(
        AttendanceDataService.computeWorkDurationLabel('08:50', '17:15'),
        '8j 25m',
      );
      expect(
        AttendanceDataService.formatIndonesianFullDate(DateTime(2026, 12, 23)),
        'Rabu, 23 Desember 2026',
      );

      final distance = AttendanceDataService.distanceMeters(
        -7.4243,
        109.2302,
        -7.4243,
        109.2302,
      );
      expect(distance, closeTo(0, 0.01));

      final compressed = AttendanceDataService.compressSelfieJpeg(
        makeSamplePng(),
      );
      expect(img.decodeJpg(compressed), isNotNull);
    });
  });

  group('AttendancePage & Scan flow', () {
    testWidgets('shows load failure and recovers after retry', (
      WidgetTester tester,
    ) async {
      var loadAttempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttendancePage(
              onLoadData: () async {
                loadAttempts++;
                if (loadAttempts == 1) {
                  throw StateError('attendance backend unavailable');
                }
                return buildOverview();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data absensi tidak dapat dimuat'), findsOneWidget);
      expect(
        find.textContaining('attendance backend unavailable'),
        findsOneWidget,
      );
      expect(loadAttempts, 1);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(loadAttempts, 2);
      expect(find.text('Status Kehadiran'), findsOneWidget);
    });

    testWidgets(
      'renders Absensi hub and completes Check-in -> Detect -> Success flow',
      (WidgetTester tester) async {
        AttendanceAction? submittedAction;
        final samplePhoto = makeSamplePng();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AttendancePage(
                initialData: buildOverview(),
                skipLiveCamera: true,
                fallbackCapturePhoto: () async => samplePhoto,
                onCaptureLocation: ({
                  required destinations,
                  preferredDestination,
                }) async {
                  return const AttendanceLocationResult(
                    latitude: -7.4243,
                    longitude: 109.2302,
                    locationName: 'Kantor Pusat - Purwokerto',
                  );
                },
                onSubmitAttendance: ({
                  required overview,
                  required action,
                  required photoBytes,
                  required location,
                  note,
                }) async {
                  submittedAction = action;
                  return AttendanceSubmissionResult(
                    action: action,
                    record: const DailyAttendanceRecord(
                      id: 202,
                      employeeId: 7,
                      date: '2026-12-23',
                      checkIn: '08:55',
                      locationName: 'Kantor Pusat - Purwokerto',
                      status: 'hadir',
                      approvalStatus: 'pending',
                    ),
                    timestamp: DateTime(2026, 12, 23, 8, 55),
                    locationName: location.locationName,
                    statusLabel: 'On-Time',
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Absensi'), findsOneWidget);
        expect(find.text('Status Kehadiran'), findsOneWidget);
        expect(find.text('Riwayat Mingguan'), findsOneWidget);
        expect(find.text('Saldo Kehadiran'), findsOneWidget);
        expect(find.text('Check-in Sekarang'), findsOneWidget);

        // Tap Check-in CTA to open scan flow
        await tester.tap(find.byKey(const Key('attendance-camera-cta')));
        await tester.pumpAndSettle();

        expect(find.text('Arahkan wajahmu ke kamera'), findsOneWidget);

        // Trigger fallback photo capture (live camera skipped in test mode)
        final fallbackBtn = find.byKey(
          const Key('attendance-fallback-camera-button'),
        );
        await tester.ensureVisible(fallbackBtn);
        await tester.tap(fallbackBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();

        expect(submittedAction, AttendanceAction.checkIn);
        expect(find.text('Check-in Berhasil!'), findsOneWidget);
        expect(find.text('Kehadiranmu telah tercatat'), findsOneWidget);
        expect(find.text('08:55 WIB'), findsOneWidget);

        // Return to Absensi page via Selesai button
        await tester.tap(find.byKey(const Key('attendance-success-done-button')));
        await tester.pumpAndSettle();
        expect(find.text('Status Kehadiran'), findsOneWidget);
      },
    );

    testWidgets('shows Check-out CTA when already checked in today', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttendancePage(
              initialData: buildOverview(
                todayRecord: const DailyAttendanceRecord(
                  id: 202,
                  employeeId: 7,
                  date: '2026-12-23',
                  checkIn: '08:55',
                  locationName: 'Kantor Pusat - Purwokerto',
                  status: 'hadir',
                  approvalStatus: 'pending',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kehadiran Tercatat'), findsOneWidget);
      expect(find.text('08:55'), findsWidgets);
      expect(find.text('Check-out Sekarang'), findsOneWidget);
    });

    testWidgets('shows GPS coordinates in attendance details', (
      WidgetTester tester,
    ) async {
      const record = DailyAttendanceRecord(
        id: 202,
        employeeId: 7,
        date: '2026-12-23',
        checkIn: '08:55',
        checkOut: '17:10',
        locationName: 'Kantor Pusat - Purwokerto',
        latIn: -7.4243,
        longIn: 109.2302,
        latOut: -7.425,
        longOut: 109.231,
        status: 'hadir',
        approvalStatus: 'approved',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttendancePage(
              initialData: buildOverview(recentRecords: [record]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lihat Semua').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Detail absensi').first);
      await tester.pumpAndSettle();

      expect(find.text('-7.424300, 109.230200'), findsOneWidget);
      expect(find.text('-7.425000, 109.231000'), findsOneWidget);
    });
  });
}
