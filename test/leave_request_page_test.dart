import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/approval_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/leave_request_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/leave_request_page.dart';

void main() {
  final sampleHub = LeaveHubData(
    currentUserId: 10,
    employeeId: 7,
    currentUserName: 'Ageng Saputro',
    role: 'karyawan',
    canApprove: false,
    leaveBalance: 5,
    annualQuota: 12,
    supervisorName: 'Revalsa Putra',
    supervisorUserId: 3,
    types: const [
      LeaveTypeOption(
        idJenis: 1,
        kode: 'cuti',
        nama: 'Cuti',
        subtitle: 'Ajukan cuti',
        kategoriWajib: true,
      ),
      LeaveTypeOption(
        idJenis: 2,
        kode: 'izin',
        nama: 'Izin',
        subtitle: 'Ajukan izin pribadi',
      ),
      LeaveTypeOption(
        idJenis: 3,
        kode: 'sakit',
        nama: 'Sakit',
        subtitle: 'Ajukan izin sakit',
      ),
    ],
    categories: const [
      LeaveCategoryOption(
        idKategori: 10,
        idJenis: 1,
        nama: 'Cuti Tahunan',
        potongKuota: true,
      ),
      LeaveCategoryOption(
        idKategori: 11,
        idJenis: 1,
        nama: 'Cuti Menikah',
        potongKuota: false,
        wajibDokumenSetelahHari: 2,
      ),
    ],
    settings: const LeaveSettings(
      kuotaTahunanDefault: 12,
      batasHariMundur: 7,
      batasRentangHari: 30,
      ukuranDokumenMaksKb: 4096,
    ),
    requests: [
      LeaveRequestRecord(
        id: 501,
        employeeId: 7,
        jenis: 'cuti',
        title: 'Cuti Menikah',
        subJenis: 'Cuti Menikah',
        startDate: '2026-06-29',
        endDate: '2026-07-01',
        totalHari: 3,
        alasan: 'Acara pernikahan keluarga',
        status: ApprovalStatus.pending,
        submittedAt: DateTime(2026, 12, 21, 9),
      ),
      LeaveRequestRecord(
        id: 502,
        employeeId: 7,
        jenis: 'sakit',
        title: 'Sakit',
        startDate: '2026-06-10',
        endDate: '2026-06-10',
        totalHari: 1,
        alasan: 'Demam tinggi',
        status: ApprovalStatus.approved,
        submittedAt: DateTime(2026, 12, 18, 8),
        catatanApproval: 'Semoga lekas sembuh',
      ),
    ],
  );

  group('LeaveRequestService validation', () {
    test('enforces quota, date bounds, overlap, and required attachment', () {
      final cutiType = sampleHub.types.first;
      final annualCat = sampleHub.categories.first;
      final weddingCat = sampleHub.categories.last;
      final now = DateTime(2026, 12, 23);

      // Quota exceeded (6 days > 5 remaining)
      expect(
        LeaveRequestService.validateSubmission(
          hub: sampleHub,
          type: cutiType,
          category: annualCat,
          startDate: DateTime(2026, 12, 25),
          endDate: DateTime(2026, 12, 30),
          reason: 'Liburan akhir tahun bersama keluarga',
          nowOverride: now,
        ),
        contains('melebihi sisa cuti'),
      );

      // Required document after 2 days without attachment
      expect(
        LeaveRequestService.validateSubmission(
          hub: sampleHub,
          type: cutiType,
          category: weddingCat,
          startDate: DateTime(2026, 12, 25),
          endDate: DateTime(2026, 12, 27),
          reason: 'Acara pernikahan keluarga',
          nowOverride: now,
        ),
        contains('Lampiran pendukung wajib'),
      );

      // Overlap with existing pending request 2026-06-29..2026-07-01
      expect(
        LeaveRequestService.validateSubmission(
          hub: sampleHub,
          type: sampleHub.types[1],
          startDate: DateTime(2026, 6, 30),
          endDate: DateTime(2026, 6, 30),
          reason: 'Keperluan pribadi mendadak',
          nowOverride: DateTime(2026, 6, 28),
        ),
        contains('bertabrakan'),
      );

      // Valid submission
      expect(
        LeaveRequestService.validateSubmission(
          hub: sampleHub,
          type: cutiType,
          category: annualCat,
          startDate: DateTime(2026, 12, 25),
          endDate: DateTime(2026, 12, 27),
          reason: 'Liburan keluarga akhir tahun',
          nowOverride: now,
        ),
        isNull,
      );
    });
  });

  group('LeaveRequestPage & Wizard', () {
    testWidgets('renders hub, filters requests, and submits 3-step wizard', (
      WidgetTester tester,
    ) async {
      String? submittedKode;
      String? submittedReason;
      String? submittedFile;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LeaveRequestPage(
              initialData: sampleHub,
              onPickAttachment: ({required settings}) async =>
                  LeaveAttachmentDraft(
                    fileName: 'Surat_Pengajuan.pdf',
                    extension: 'pdf',
                    bytes: Uint8List.fromList([1, 2, 3, 4]),
                  ),
              onSubmit: ({
                required hub,
                required type,
                required startDate,
                required endDate,
                required reason,
                category,
                customSubJenis,
                attachment,
              }) async {
                submittedKode = type.kode;
                submittedReason = reason;
                submittedFile = attachment?.fileName;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Izin & Cuti'), findsOneWidget);
      expect(find.text('5 / 12 Hari'), findsOneWidget);
      expect(find.text('Cuti Menikah'), findsOneWidget);

      // Tap quick tile "Cuti" -> opens Wizard at Step 2 (Detail)
      await tester.tap(find.byKey(const Key('leave-type-cuti')));
      await tester.pumpAndSettle();

      expect(find.text('Ajukan Cuti'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('leave-reason-input')),
        'Keperluan keluarga di akhir bulan',
      );
      await tester.ensureVisible(find.byKey(const Key('leave-pick-attachment')));
      await tester.tap(find.byKey(const Key('leave-pick-attachment')));
      await tester.pumpAndSettle();
      expect(find.text('Surat_Pengajuan.pdf'), findsOneWidget);

      // Continue to Step 3 (Review)
      final continueBtn = find.byKey(const Key('leave-continue-button'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.text('Detail Pengajuan'), findsOneWidget);
      expect(find.text('Alur Persetujuan'), findsOneWidget);
      expect(find.text('Revalsa Putra'), findsOneWidget);

      // Submit request
      final submitBtn = find.byKey(const Key('leave-submit-button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(submittedKode, 'cuti');
      expect(submittedReason, 'Keperluan keluarga di akhir bulan');
      expect(submittedFile, 'Surat_Pengajuan.pdf');
    });

    testWidgets('cancels pending leave request from detail sheet', (
      WidgetTester tester,
    ) async {
      int? cancelledId;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LeaveRequestPage(
              initialData: sampleHub,
              onCancelPending: (id) async {
                cancelledId = id;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final pendingCard = find.text('Cuti Menikah');
      await tester.ensureVisible(pendingCard);
      await tester.tap(pendingCard);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('leave-cancel-pending-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Batalkan'));
      await tester.pumpAndSettle();

      expect(cancelledId, 501);
    });

    testWidgets('shows submit failure and keeps the request review available', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LeaveRequestPage(
              initialData: sampleHub,
              onSubmit:
                  ({
                    required hub,
                    required type,
                    required startDate,
                    required endDate,
                    required reason,
                    category,
                    customSubJenis,
                    attachment,
                  }) async {
                    throw StateError('leave request write failed');
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('leave-type-izin')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('leave-reason-input')),
        'Keperluan keluarga mendadak',
      );
      final continueButton = find.byKey(const Key('leave-continue-button'));
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      final submitButton = find.byKey(const Key('leave-submit-button'));
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.textContaining('leave request write failed'), findsOneWidget);
      expect(find.text('Detail Pengajuan'), findsOneWidget);
    });
  });
}
