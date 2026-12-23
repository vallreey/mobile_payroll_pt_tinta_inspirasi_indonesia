import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/approval_center_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/approval_data.dart';

void main() {
  final sampleRecords = [
    ApprovalRecord(
      id: 'leave:1',
      sourceId: 1,
      category: ApprovalCategory.leave,
      status: ApprovalStatus.pending,
      employeeId: 10,
      userId: 20,
      employeeName: 'Ageng Saputro',
      employeeNik: 'TII-001',
      employeePosition: 'Staff Operasional',
      departmentName: 'Operasional',
      supervisorName: 'Revalsa Putra',
      remainingLeaveQuota: 9,
      title: 'Sakit',
      subtitle: '29 Jun – 1 Jul 2026 • 3 Hari',
      submittedAt: DateTime(2026, 12, 21, 9),
      startDate: '2026-06-29',
      endDate: '2026-07-01',
      durationDays: 3,
      leaveTypeRaw: 'sakit',
      reason: 'Demam tinggi dan perlu istirahat sesuai anjuran dokter.',
      attachmentUrl: 'https://example.com/surat_dokter.pdf',
      canAct: true,
    ),
    ApprovalRecord(
      id: 'leave:2',
      sourceId: 2,
      category: ApprovalCategory.leave,
      status: ApprovalStatus.approved,
      employeeId: 11,
      userId: 21,
      employeeName: 'Eka Bayu Wiguna',
      employeeNik: 'TII-002',
      employeePosition: 'Designer',
      departmentName: 'Kreatif',
      title: 'Cuti Menikah',
      subtitle: '29 Jun – 1 Jul 2026 • 3 Hari',
      submittedAt: DateTime(2026, 12, 20, 8),
      startDate: '2026-06-29',
      endDate: '2026-07-01',
      durationDays: 3,
      leaveTypeRaw: 'cuti_menikah',
      approverName: 'Adhi Puspito',
      approvedAt: DateTime(2026, 12, 20, 12),
      canAct: false,
    ),
    ApprovalRecord(
      id: 'attendance:3',
      sourceId: 3,
      category: ApprovalCategory.attendance,
      status: ApprovalStatus.rejected,
      employeeId: 12,
      userId: 22,
      employeeName: 'Joko Mulia',
      employeeNik: 'TII-003',
      employeePosition: 'Teknisi',
      departmentName: 'Operasional',
      title: 'Absensi (Terlambat)',
      subtitle: '22 Desember 2026 • 09:35 WIB • Kantor Pusat',
      submittedAt: DateTime(2026, 12, 18, 9),
      startDate: '2026-12-22',
      checkIn: '09:35',
      attendanceLocation: 'Kantor Pusat',
      attendanceStatus: 'terlambat',
      approverName: 'Adhi Puspito',
      approvedAt: DateTime(2026, 12, 18, 15),
      canAct: false,
    ),
    ApprovalRecord(
      id: 'payroll:4',
      sourceId: 4,
      category: ApprovalCategory.payroll,
      status: ApprovalStatus.pending,
      employeeId: 13,
      userId: 23,
      employeeName: 'Budi Santoso',
      employeeNik: 'TII-004',
      employeePosition: 'Finance',
      departmentName: 'Keuangan',
      title: 'Gaji Desember 2026',
      subtitle: 'Rp8.500.000',
      submittedAt: DateTime(2026, 12, 22, 10),
      payrollMonth: 12,
      payrollYear: 2026,
      payrollBaseSalary: 8000000,
      payrollAllowance: 1000000,
      payrollAttendanceDeduction: 100000,
      payrollPph21: 200000,
      payrollBpjsTk: 120000,
      payrollBpjsKes: 80000,
      payrollNetSalary: 8500000,
      payrollRawStatus: 'pending_approval',
      canAct: true,
    ),
  ];

  final sampleData = ApprovalCenterData(
    currentUserId: 1,
    currentUserName: 'Adhi Puspito',
    currentUserRole: 'super_admin',
    canApprove: true,
    items: sampleRecords,
    departments: const ['Keuangan', 'Kreatif', 'Operasional'],
  );

  group('ApprovalCenterData helpers', () {
    test('parses statuses, date ranges, and relative times cleanly', () {
      expect(ApprovalStatus.fromRaw('pending'), ApprovalStatus.pending);
      expect(ApprovalStatus.fromRaw('APPROVED'), ApprovalStatus.approved);
      expect(ApprovalStatus.fromRaw('ditolak'), ApprovalStatus.rejected);

      expect(
        ApprovalCenterData.formatDateRange('2026-06-29', '2026-07-01'),
        '29 Jun – 1 Jul 2026',
      );
      expect(
        ApprovalCenterData.formatDateRange('2026-06-10', '2026-06-12'),
        '10 – 12 Juni 2026',
      );
      expect(
        ApprovalCenterData.computeDurationDays('2026-06-29', '2026-07-01'),
        3,
      );
      expect(
        ApprovalCenterData.formatRelativeTime(
          DateTime(2026, 12, 21, 9),
          now: DateTime(2026, 12, 23, 9),
        ),
        'Diajukan 2 hari yang lalu',
      );
      expect(ApprovalCenterData.leaveTypeLabel('cuti_menikah'), 'Cuti Menikah');
      expect(ApprovalCenterData.shouldDeductLeaveQuota('cuti'), isTrue);
      expect(ApprovalCenterData.shouldDeductLeaveQuota('sakit'), isFalse);
      expect(ApprovalCenterData.formatRupiah(8500000), 'Rp8.500.000');
      expect(ApprovalStatus.fromRaw('paid'), ApprovalStatus.approved);
    });

    test('filters by status, category, department, and search query', () {
      final onlyPending = ApprovalCenterData.filterRecords(
        records: sampleRecords,
        status: ApprovalStatus.pending,
      );
      expect(onlyPending.map((e) => e.id), ['payroll:4', 'leave:1']);

      final onlyAttendance = ApprovalCenterData.filterRecords(
        records: sampleRecords,
        category: ApprovalCategory.attendance,
      );
      expect(onlyAttendance.map((e) => e.id), ['attendance:3']);

      final bySearch = ApprovalCenterData.filterRecords(
        records: sampleRecords,
        search: 'menikah',
      );
      expect(bySearch.map((e) => e.id), ['leave:2']);

      final byDept = ApprovalCenterData.filterRecords(
        records: sampleRecords,
        department: 'Operasional',
        newestFirst: false,
      );
      expect(byDept.map((e) => e.id), ['attendance:3', 'leave:1']);
    });
  });

  group('ApprovalCenterPage & ApprovalDetailPage', () {
    testWidgets('shows load failure and recovers after retry', (
      WidgetTester tester,
    ) async {
      var loadAttempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ApprovalCenterPage(
              onLoadData: () async {
                loadAttempts++;
                if (loadAttempts == 1) {
                  throw StateError('approval backend unavailable');
                }
                return sampleData;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data persetujuan tidak dapat dimuat'), findsOneWidget);
      expect(
        find.textContaining('approval backend unavailable'),
        findsOneWidget,
      );
      expect(loadAttempts, 1);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(loadAttempts, 2);
      expect(find.text('Pusat Persetujuan'), findsOneWidget);
    });

    testWidgets('renders list, filters by status & search, and approves item', (
      WidgetTester tester,
    ) async {
      ApprovalRecord? decidedRecord;
      ApprovalStatus? decidedStatus;
      String? decidedNote;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ApprovalCenterPage(
              initialData: sampleData,
              onDecide: ({required record, required decision, note}) async {
                decidedRecord = record;
                decidedStatus = decision;
                decidedNote = note;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pusat Persetujuan'), findsOneWidget);
      expect(find.text('Ageng Saputro'), findsOneWidget);
      expect(find.text('Eka Bayu Wiguna'), findsOneWidget);
      expect(find.text('Joko Mulia'), findsOneWidget);

      // Filter by Pending status tab
      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();
      expect(find.text('Ageng Saputro'), findsOneWidget);
      expect(find.text('Eka Bayu Wiguna'), findsNothing);
      expect(find.text('Joko Mulia'), findsNothing);

      // Open detail page for Ageng Saputro
      await tester.tap(find.text('Ageng Saputro'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Persetujuan'), findsOneWidget);
      expect(find.text('Detail Pengajuan'), findsOneWidget);
      expect(find.text('Alur Persetujuan'), findsOneWidget);
      expect(find.text('Revalsa Putra'), findsOneWidget);
      expect(find.text('surat_dokter.pdf'), findsOneWidget);

      // Add optional approval note and approve
      await tester.enterText(
        find.byKey(const Key('approval-note-input')),
        'Semoga lekas sembuh',
      );
      await tester.tap(find.byKey(const Key('approval-approve-button')));
      await tester.pumpAndSettle();

      expect(find.text('Setujui Pengajuan?'), findsOneWidget);
      await tester.tap(find.text('Ya, Setujui'));
      await tester.pumpAndSettle();

      expect(decidedRecord?.id, 'leave:1');
      expect(decidedStatus, ApprovalStatus.approved);
      expect(decidedNote, 'Semoga lekas sembuh');
    });

    testWidgets('requires rejection reason when rejecting without note', (
      WidgetTester tester,
    ) async {
      ApprovalStatus? decidedStatus;
      String? decidedNote;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ApprovalCenterPage(
              initialData: sampleData,
              onDecide: ({required record, required decision, note}) async {
                decidedStatus = decision;
                decidedNote = note;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ageng Saputro'));
      await tester.pumpAndSettle();

      // Tap reject without typing note -> prompts reason dialog
      await tester.tap(find.byKey(const Key('approval-reject-button')));
      await tester.pumpAndSettle();

      expect(find.text('Alasan Penolakan'), findsOneWidget);

      // Submitting empty reason shows validation error
      await tester.tap(find.text('Tolak Pengajuan'));
      await tester.pumpAndSettle();
      expect(find.text('Alasan penolakan wajib diisi.'), findsOneWidget);

      // Fill reason and submit
      await tester.enterText(
        find.byKey(const Key('reject-reason-dialog-input')),
        'Lampiran surat dokter belum terbaca',
      );
      await tester.tap(find.text('Tolak Pengajuan'));
      await tester.pumpAndSettle();

      expect(decidedStatus, ApprovalStatus.rejected);
      expect(decidedNote, 'Lampiran surat dokter belum terbaca');
    });

    testWidgets('shows error when saving an approval fails', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ApprovalCenterPage(
              initialData: sampleData,
              onDecide: ({required record, required decision, note}) async {
                throw StateError('approval write failed');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ageng Saputro'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('approval-approve-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Setujui'));
      await tester.pumpAndSettle();

      expect(find.textContaining('approval write failed'), findsOneWidget);
      expect(find.text('Detail Persetujuan'), findsOneWidget);
    });

    testWidgets('shows payroll approval category and slip breakdown', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ApprovalCenterPage(initialData: sampleData),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Penggajian').first);
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Ageng Saputro'), findsNothing);

      await tester.tap(find.text('Budi Santoso'));
      await tester.pumpAndSettle();

      expect(find.text('Gaji Desember 2026'), findsOneWidget);
      expect(find.text('Gaji Bersih'), findsOneWidget);
      expect(find.text('Rp8.500.000'), findsOneWidget);
      expect(find.text('Rp8.000.000'), findsOneWidget);
    });
  });
}
