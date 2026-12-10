import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/screens/absensi/absensi_tab.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/screens/home/main_shell.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/screens/payroll_screen.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/screens/request_wizard_screen.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/screens/requests_screen.dart';

void main() {
  testWidgets('Dashboard navigation opens the attendance tab', (
    WidgetTester tester,
  ) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pumpAndSettle();

    expect(find.text('Data tidak tersedia 👋'), findsOneWidget);
    expect(find.textContaining('Gagal memuat data:'), findsOneWidget);
    await tester.tap(find.byKey(const Key('quick-absensi')));
    await tester.pump();

    expect(find.byType(AbsensiTab), findsOneWidget);
    expect(find.textContaining('Gagal memuat absensi:'), findsOneWidget);
  });

  testWidgets('Quick menu opens request and payroll workflows', (
    WidgetTester tester,
  ) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick-pengajuan')));
    await tester.pump();
    expect(find.byType(RequestsScreen), findsOneWidget);
    expect(find.text('Status Pengajuan'), findsOneWidget);

    await tester.tap(find.text('Beranda'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('quick-penggajian')));
    await tester.pumpAndSettle();
    expect(find.byType(PayrollScreen), findsOneWidget);
    expect(find.text('Gaji Saya'), findsOneWidget);
    expect(find.text('Ambil Gaji'), findsOneWidget);
  });

  testWidgets('Request wizard validates the selected request details', (
    WidgetTester tester,
  ) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(const MaterialApp(home: RequestWizardScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cuti').first);
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    expect(find.text('Tanggal Mulai'), findsOneWidget);
    await tester.tap(find.text('Lihat Review'));
    await tester.pumpAndSettle();
    expect(find.text('Alasan minimal 5 karakter.'), findsOneWidget);
  });
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
}
