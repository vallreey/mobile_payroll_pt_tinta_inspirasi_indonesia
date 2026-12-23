import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/dashboard_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/dashboard_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/profile_page.dart';

void main() {
  testWidgets('employee drawer exposes employee features and profile tab', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardHomePage(
          loadDashboardData: () async =>
              _dashboardData(role: 'karyawan', isSuperAdmin: false),
          loadEmployeePayrollSlips: () async => const [],
          loadEmployeePayrollRequest: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buka menu navigasi'));
    await tester.pumpAndSettle();

    expect(_drawerText('Tracking Lokasi'), findsOneWidget);
    expect(_drawerText('Izin & Cuti'), findsOneWidget);
    expect(_drawerText('Slip Gaji'), findsOneWidget);
    expect(_drawerText('Dokumen Saya'), findsOneWidget);
    expect(_drawerText('Penggajian'), findsNothing);
    expect(_drawerText('Pengumuman'), findsNothing);
    expect(_drawerText('Manajemen Karyawan'), findsNothing);
    expect(find.text('Muat ulang'), findsNothing);

    await tester.ensureVisible(_drawerText('Slip Gaji'));
    await tester.tap(_drawerText('Slip Gaji'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada slip gaji'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buka menu navigasi'));
    await tester.pumpAndSettle();
    final profileTile = find.ancestor(
      of: find.descendant(
        of: find.byType(Drawer),
        matching: find.text('Profil'),
      ),
      matching: find.byType(ListTile),
    );
    await tester.ensureVisible(profileTile);
    await tester.tap(profileTile);
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
  });

  testWidgets('admin drawer exposes admin features and no employee documents', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardHomePage(
          loadDashboardData: () async =>
              _dashboardData(role: 'super_admin', isSuperAdmin: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buka menu navigasi'));
    await tester.pumpAndSettle();

    expect(_drawerText('Persetujuan'), findsOneWidget);
    expect(_drawerText('Penggajian'), findsOneWidget);
    expect(_drawerText('Slip Gaji'), findsNothing);
    expect(_drawerText('Pengumuman'), findsOneWidget);
    expect(_drawerText('Manajemen Karyawan'), findsOneWidget);
    expect(_drawerText('Dokumen Saya'), findsNothing);
  });

  testWidgets('employee quick payroll menu opens their salary slips', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardHomePage(
          loadDashboardData: () async =>
              _dashboardData(role: 'karyawan', isSuperAdmin: false),
          loadEmployeePayrollSlips: () async => const [],
          loadEmployeePayrollRequest: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Penggajian'));
    await tester.tap(find.text('Penggajian'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada slip gaji'), findsOneWidget);
  });
}

Finder _drawerText(String text) =>
    find.descendant(of: find.byType(Drawer), matching: find.text(text));

DashboardData _dashboardData({
  required String role,
  required bool isSuperAdmin,
}) {
  return DashboardData(
    name: 'Rani Karyawan',
    role: role,
    jobTitle: isSuperAdmin ? 'Administrator' : 'Staff',
    isSuperAdmin: isSuperAdmin,
    activeEmployeeCount: 1,
    leaveBalance: 10,
    attendanceCount: 1,
    lateCount: 0,
    absentCount: 0,
    todayPresentCount: 1,
    todayAttendance: null,
    recentAttendance: const [],
    pendingAttendanceApprovals: const [],
  );
}
