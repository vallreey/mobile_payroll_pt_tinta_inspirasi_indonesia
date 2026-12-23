import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/employee_payroll_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/employee_payroll_page.dart';

Map<String, dynamic> payrollRow({
  String status = 'paid',
  Object baseSalary = 4000000,
}) => {
  'id_penggajian': 12,
  'bulan': 11,
  'tahun': 2026,
  'gaji_pokok': baseSalary,
  'tunjangan': 250000,
  'potongan_absensi': 50000,
  'pph21': 0,
  'bpjs_tk': 80000,
  'bpjs_kes': 40000,
  'gaji_bersih': 4080000,
  'status': status,
  'tanggal_bayar': '2026-11-28',
  'slip_sent_at': '2026-12-01T10:00:00Z',
};

void main() {
  test('payroll slip parser rejects pending and malformed salary data', () {
    expect(
      () => EmployeePayrollSlip.fromMap(payrollRow(status: 'pending_approval')),
      throwsFormatException,
    );
    expect(
      () => EmployeePayrollSlip.fromMap(payrollRow(baseSalary: -1)),
      throwsFormatException,
    );
  });

  testWidgets('employee sees their approved slip breakdown', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmployeePayrollPage(
            onBack: () {},
            onLoadSlips: () async => [
              EmployeePayrollSlip.fromMap(payrollRow()),
            ],
            onLoadRequest: () async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Slip Gaji'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Sudah Dibayar'), findsOneWidget);
    expect(find.text('Gaji Pokok'), findsOneWidget);
    expect(find.text('Rp4.000.000'), findsOneWidget);
    expect(find.text('Gaji Bersih'), findsOneWidget);
    expect(find.text('Rp4.080.000'), findsOneWidget);
    expect(find.text('Tanggal dibayar: 28 November 2026'), findsOneWidget);
    expect(find.text('Slip dikirim: 1 Desember 2026'), findsOneWidget);
  });

  testWidgets('employee can retry after slip loading fails', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmployeePayrollPage(
            onBack: () {},
            onLoadRequest: () async => null,
            onLoadSlips: () async {
              attempts++;
              if (attempts == 1) {
                throw StateError('payroll service unavailable');
              }
              return [EmployeePayrollSlip.fromMap(payrollRow())];
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Slip gaji tidak dapat dimuat'), findsOneWidget);
    expect(find.textContaining('payroll service unavailable'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('November 2026'), findsOneWidget);
  });

  testWidgets('employee can submit a manual monthly payroll request', (
    tester,
  ) async {
    EmployeePayrollRequest? request;
    String? submittedNote;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmployeePayrollPage(
            onBack: () {},
            onLoadSlips: () async => const [],
            onLoadRequest: () async => request,
            onSubmitRequest: ({required note}) async {
              submittedNote = note;
              request = EmployeePayrollRequest(
                id: 21,
                month: DateTime.now().month,
                year: DateTime.now().year,
                status: 'pending',
                createdAt: DateTime.now(),
              );
              return request!;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ajukan Penggajian'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'Mohon diproses untuk periode ini.',
    );
    await tester.tap(find.text('Ajukan Penggajian'));
    await tester.pumpAndSettle();

    expect(submittedNote, 'Mohon diproses untuk periode ini.');
    expect(find.text('Menunggu persetujuan superadmin.'), findsOneWidget);
    expect(find.text('Ajukan Penggajian'), findsNothing);
  });
}
