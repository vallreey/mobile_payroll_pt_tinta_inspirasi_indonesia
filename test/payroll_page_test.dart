import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_rules.dart';

Finder _payrollList() => find.byWidgetPredicate(
  (widget) => widget is ListView && widget.scrollDirection == Axis.vertical,
);

void main() {
  testWidgets('Superadmin approves an employee request and creates a slip', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = [
      PayrollRequestRecord(
        id: 21,
        employeeId: 10,
        month: DateTime.now().month,
        year: DateTime.now().year,
        submittedAt: DateTime.now(),
        note: 'Mohon diproses.',
      ),
    ];
    final payroll = PayrollData(
      employees: const [],
      settings: PayrollSettings.defaults,
      period: PayrollPeriod(
        start: DateTime(DateTime.now().year, DateTime.now().month, 1),
        end: DateTime(DateTime.now().year, DateTime.now().month, 28),
      ),
      results: const [],
      savedPayrolls: const {},
      requests: requests,
    );
    var approvedRequestId = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PayrollManagementPage(
            onBack: () {},
            onLoadPayroll: ({required month}) async => payroll,
            onApproveRequest: (requestId) async {
              approvedRequestId = requestId;
              requests.clear();
              return 37;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Pengajuan Gaji Manual dari Karyawan (1)'),
      findsOneWidget,
    );
    expect(find.text('Mohon diproses.'), findsOneWidget);
    await tester.tap(find.text('Setujui & Buat Slip'));
    await tester.pumpAndSettle();

    expect(approvedRequestId, 21);
    expect(
      find.textContaining('Pengajuan disetujui. Slip #37 sudah dibuat'),
      findsOneWidget,
    );
    expect(find.text('Pengajuan Gaji Manual dari Karyawan (1)'), findsNothing);
  });

  testWidgets('Superadmin can manually send a slip and mark it paid', (
    tester,
  ) async {
    final employee = PayrollEmployee(
      id: 10,
      name: 'Ayu Test',
      position: 'Staff',
      department: 'Operasional',
      baseSalary: 4000000,
      status: 'aktif',
    );
    final savedRecord = PayrollSavedRecord(
      id: 11,
      employeeId: employee.id,
      baseSalary: 4000000,
      allowances: 250000,
      attendanceDeductions: 50000,
      pph21: 0,
      bpjsTk: 80000,
      bpjsKes: 40000,
      netSalary: 4080000,
      status: 'approved',
    );
    final payroll = PayrollData(
      employees: [employee],
      settings: PayrollSettings.defaults,
      period: PayrollPeriod(
        start: DateTime(2026, 11, 29),
        end: DateTime(2026, 12, 28),
      ),
      results: [
        PayrollResult.calculate(
          employee: employee,
          settings: PayrollSettings.defaults,
          period: PayrollPeriod(
            start: DateTime(2026, 11, 29),
            end: DateTime(2026, 12, 28),
          ),
          attendance: const [],
          savedRecord: savedRecord,
        ),
      ],
      savedPayrolls: {employee.id: savedRecord},
    );
    final sentIds = <int>[];
    final paidIds = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PayrollManagementPage(
            onBack: () {},
            onLoadPayroll: ({required month}) async => payroll,
            onSendSlip: (id) async {
              sentIds.add(id);
              return DateTime(2026, 12, 23);
            },
            onMarkPaid: (id) async {
              paidIds.add(id);
              return DateTime(2026, 12, 23);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daftar Penggajian'), findsOneWidget);
    expect(find.text('Data penggajian tidak dapat dimuat'), findsNothing);
    await tester.drag(_payrollList(), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Ayu Test'), findsOneWidget);
    await tester.tap(find.text('Ayu Test').first);
    await tester.pumpAndSettle();

    expect(find.text('Slip belum dikirim'), findsOneWidget);
    await tester.tap(find.text('Kirim Slip'));
    await tester.pumpAndSettle();
    expect(sentIds, [11]);
    expect(
      find.text('Slip gaji berhasil dikirim ke karyawan.'),
      findsOneWidget,
    );

    await tester.drag(_payrollList(), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayu Test').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai Dibayar'));
    await tester.pumpAndSettle();

    expect(paidIds, [11]);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(
      find.text('Penggajian berhasil ditandai sudah dibayar.'),
      findsOneWidget,
    );
  });
}
