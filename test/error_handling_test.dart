import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/announcement_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/payroll_page.dart';

void main() {
  testWidgets('announcement load error is shown and can be retried', (
    tester,
  ) async {
    var loadAttempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnouncementPage(
            isSuperAdmin: true,
            onBack: () {},
            onLoadAnnouncements: ({required isSuperAdmin}) async {
              loadAttempts++;
              throw StateError('announcement backend unavailable');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengumuman tidak dapat dimuat'), findsOneWidget);
    expect(
      find.textContaining('announcement backend unavailable'),
      findsOneWidget,
    );
    expect(loadAttempts, 1);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(loadAttempts, 2);
    expect(find.text('Pengumuman tidak dapat dimuat'), findsOneWidget);
  });

  testWidgets('payroll load error is shown and can be retried', (tester) async {
    var loadAttempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PayrollManagementPage(
            onBack: () {},
            onLoadPayroll: ({required month}) async {
              loadAttempts++;
              throw StateError('payroll backend unavailable');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data penggajian tidak dapat dimuat'), findsOneWidget);
    expect(find.textContaining('payroll backend unavailable'), findsOneWidget);
    expect(loadAttempts, 1);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(loadAttempts, 2);
    expect(find.text('Data penggajian tidak dapat dimuat'), findsOneWidget);
  });
}
