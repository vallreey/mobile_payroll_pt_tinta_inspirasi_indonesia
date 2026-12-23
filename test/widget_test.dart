import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/announcement_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/login_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/main.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/dashboard_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/notification_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/profile_data.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/profile_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/security_page.dart';

void main() {
  testWidgets('Login page shows company identity and authentication fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();

    expect(find.text('PT. TINTA INSPIRASI INDONESIA'), findsOneWidget);
    expect(find.text('Selamat Datang di Perusahaan'), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsOneWidget);
    expect(find.byKey(const Key('login-password')), findsOneWidget);
    expect(find.text('Login dengan Google'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.ancestor(
              of: find.text('Login dengan Google'),
              matching: find.byType(OutlinedButton),
            ),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'Password visibility can be toggled and empty login is validated',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));

      final passwordInput = find.descendant(
        of: find.byKey(const Key('login-password')),
        matching: find.byType(EditableText),
      );
      var passwordField = tester.widget<EditableText>(passwordInput);
      expect(passwordField.obscureText, isTrue);

      await tester.tap(find.byTooltip('Tampilkan password'));
      await tester.pump();

      passwordField = tester.widget<EditableText>(passwordInput);
      expect(passwordField.obscureText, isFalse);

      await tester.ensureVisible(find.byKey(const Key('login-email')));
      await tester.tap(find.byKey(const Key('login-email')));
      await tester.tap(find.text('Login').last);
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);
    },
  );

  testWidgets('Dashboard shows attendance, quick menu, and summary', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
    await tester.pumpAndSettle();

    expect(find.text('Adhi Puspito 👋'), findsOneWidget);
    expect(find.text('Absensi Hari Ini'), findsOneWidget);
    expect(find.text('Menu Cepat'), findsOneWidget);
    expect(find.text('Ringkasan Hari Ini'), findsOneWidget);
    expect(find.text('Aktivitas Terbaru'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
  });

  testWidgets('Notifications can expand to show all pending attendance', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final notifications = List.generate(
      6,
      (index) => AttendanceRecord(
        date: '2026-12-22',
        checkIn: '08:00',
        checkOut: null,
        location: null,
        status: 'hadir',
        employeeName: 'Karyawan ${index + 1}',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationsPage(
            notifications: notifications,
            isSuperAdmin: true,
            announcementData: Future.value(
              AnnouncementData(
                isSuperAdmin: true,
                departments: const [],
                items: [
                  AnnouncementRecord(
                    id: 1,
                    title: 'Pemberitahuan Libur',
                    body: 'Kantor libur pada tanggal merah.',
                    target: allEmployeesTarget,
                    departmentIds: const [],
                    departmentNames: const [],
                    createdAt: DateTime(2026, 12, 23),
                    updatedAt: DateTime(2026, 12, 23),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pemberitahuan Libur'), findsOneWidget);
    expect(find.text('22-12-2026'), findsWidgets);
    expect(find.text('Karyawan 4 check-in pukul 08:00.'), findsOneWidget);
    expect(find.text('Karyawan 5 check-in pukul 08:00.'), findsNothing);

    await tester.tap(find.text('Tampilkan lebih banyak'));
    await tester.pumpAndSettle();

    expect(find.text('Karyawan 6 check-in pukul 08:00.'), findsOneWidget);
    await tester.tap(find.text('Pemberitahuan Libur'));
    await tester.pumpAndSettle();
    expect(find.text('Kantor libur pada tanggal merah.'), findsNWidgets(2));
  });

  testWidgets('Notifications shows announcement load failures', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationsPage(
            notifications: const [],
            isSuperAdmin: true,
            announcementData: Future<AnnouncementData>.delayed(
              const Duration(milliseconds: 1),
              () => throw StateError('announcement notifications unavailable'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('announcement notifications unavailable'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('Employee can open payroll slips from notifications', (
    WidgetTester tester,
  ) async {
    var openedPayroll = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationsPage(
            notifications: const [],
            isSuperAdmin: false,
            payrollNotifications: [
              PayrollNotificationRecord(
                title: 'Slip Gaji Desember 2026',
                message: 'Slip gaji Anda telah diterbitkan.',
                createdAt: DateTime(2026, 12, 23),
                isRead: false,
              ),
            ],
            onOpenPayroll: () => openedPayroll = true,
            announcementData: Future.value(
              AnnouncementData(
                isSuperAdmin: false,
                departments: const [],
                items: const [],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Slip Gaji Desember 2026'), findsOneWidget);
    expect(find.text('Slip gaji Anda telah diterbitkan.'), findsOneWidget);
    await tester.tap(find.text('Slip Gaji Desember 2026'));

    expect(openedPayroll, isTrue);
  });

  testWidgets('Attendance notifications exclude announcements', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NotificationsPage(
            notifications: [
              AttendanceRecord(
                date: '2026-12-22',
                checkIn: '08:00',
                checkOut: null,
                location: null,
                status: 'hadir',
                employeeName: 'Karyawan',
              ),
            ],
            isSuperAdmin: false,
            showAnnouncements: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Check-in pukul 08:00. Menunggu persetujuan Anda.'),
      findsOneWidget,
    );
    expect(find.text('Pengumuman'), findsNothing);
    expect(find.text('22-12-2026'), findsOneWidget);
  });

  testWidgets('Profile page renders account, employee info, and saves edits', (
    WidgetTester tester,
  ) async {
    const sampleProfile = ProfileData(
      userId: 1,
      username: 'superadmin',
      email: 'superadmin@tintainspirasi.co.id',
      role: 'super_admin',
      accountStatus: 'aktif',
      employeeId: 10,
      nik: 'TII-2025-001',
      fullName: 'Adhi Puspito',
      jobTitle: 'Administrator',
      departmentName: 'Operasional',
      joinDate: '2024-01-10',
      phone: '081234567890',
      address: 'Purwokerto',
      gender: 'L',
      birthDate: '1998-05-12',
      employmentStatus: 'tetap',
      leaveBalance: 9,
      annualLeaveQuota: 12,
      bankName: 'BCA',
      bankAccountNumber: '1234567890',
      bankAccountHolder: 'Adhi Puspito',
    );

    String? savedUsername;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(
            initialProfile: sampleProfile,
            onSaveProfile:
                ({
                  required original,
                  required username,
                  required email,
                  fullName,
                  phone,
                  address,
                  gender,
                  birthDate,
                }) async {
                  savedUsername = username;
                  return ProfileSaveResult(
                    profile: original.copyWith(
                      username: username,
                      email: email,
                      fullName: fullName,
                      phone: phone,
                      address: address,
                      gender: gender,
                      birthDate: birthDate,
                    ),
                  );
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profil Akun'), findsOneWidget);
    expect(find.text('Informasi Akun'), findsOneWidget);
    expect(find.text('Super Admin'), findsOneWidget);
    expect(find.text('Aktif'), findsWidgets);
    expect(find.text('Data Pribadi'), findsOneWidget);
    expect(find.text('Informasi Kepegawaian'), findsOneWidget);
    expect(find.text('Rekening Penggajian'), findsOneWidget);
    expect(find.text('TII-2025-001'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('profile-username')),
      'adminbaru',
    );
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('profile-save')));
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(savedUsername, 'adminbaru');
    expect(find.text('Perubahan profil berhasil disimpan.'), findsOneWidget);
  });

  testWidgets('Profile page reports load failure and retries successfully', (
    WidgetTester tester,
  ) async {
    var loadAttempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(
            onLoadProfile: () async {
              loadAttempts++;
              if (loadAttempts == 1) {
                throw StateError('profile backend unavailable');
              }
              return const ProfileData(
                userId: 1,
                username: 'admin',
                email: 'admin@example.com',
                role: 'super_admin',
                accountStatus: 'aktif',
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data profil tidak dapat dimuat'), findsOneWidget);
    expect(find.textContaining('profile backend unavailable'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(loadAttempts, 2);
    expect(find.text('Profil Akun'), findsOneWidget);
  });

  testWidgets('Profile page reports save failure without losing the form', (
    WidgetTester tester,
  ) async {
    const profile = ProfileData(
      userId: 1,
      username: 'admin',
      email: 'admin@example.com',
      role: 'super_admin',
      accountStatus: 'aktif',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(
            initialProfile: profile,
            onSaveProfile:
                ({
                  required original,
                  required username,
                  required email,
                  fullName,
                  phone,
                  address,
                  gender,
                  birthDate,
                }) async {
                  throw StateError('profile write failed');
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('profile-username')),
      'adminbaru',
    );
    final saveButton = find.byKey(const Key('profile-save'));
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal menyimpan perubahan'), findsOneWidget);
    expect(find.text('Profil Akun'), findsOneWidget);
  });

  testWidgets('Security page validates and submits password change', (
    WidgetTester tester,
  ) async {
    String? submittedNewPassword;
    await tester.pumpWidget(
      MaterialApp(
        home: SecurityPage(
          onUpdatePassword:
              ({required currentPassword, required newPassword}) async {
                submittedNewPassword = newPassword;
              },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Keamanan Akun'), findsOneWidget);
    expect(find.text('Ubah Password'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('current-password')),
      'OldPass123!',
    );
    await tester.enterText(find.byKey(const Key('new-password')), 'short');
    await tester.enterText(find.byKey(const Key('confirm-password')), 'diff');
    await tester.ensureVisible(find.byKey(const Key('submit-password')));
    await tester.tap(find.byKey(const Key('submit-password')));
    await tester.pumpAndSettle();

    expect(find.text('Password baru minimal 8 karakter.'), findsOneWidget);
    expect(find.text('Konfirmasi password tidak sesuai.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('new-password')),
      'NewPass123!',
    );
    await tester.enterText(
      find.byKey(const Key('confirm-password')),
      'NewPass123!',
    );
    await tester.tap(find.byKey(const Key('submit-password')));
    await tester.pumpAndSettle();

    expect(submittedNewPassword, 'NewPass123!');
  });

  testWidgets('Security page reports password update failure', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SecurityPage(
          onUpdatePassword:
              ({required currentPassword, required newPassword}) async {
                throw StateError('password service unavailable');
              },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('current-password')),
      'OldPass123!',
    );
    await tester.enterText(
      find.byKey(const Key('new-password')),
      'NewPass123!',
    );
    await tester.enterText(
      find.byKey(const Key('confirm-password')),
      'NewPass123!',
    );
    final submitButton = find.byKey(const Key('submit-password'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memperbarui password:'), findsOneWidget);
    expect(find.text('Keamanan Akun'), findsOneWidget);
  });

  test('cropToSquareJpeg crops non-square image into 1:1 JPEG', () {
    final rect = img.Image(width: 800, height: 400);
    final rawBytes = Uint8List.fromList(img.encodePng(rect));

    final croppedBytes = ProfileData.cropToSquareJpeg(rawBytes, maxSize: 256);
    final decoded = img.decodeJpg(croppedBytes);

    expect(decoded, isNotNull);
    expect(decoded!.width, 256);
    expect(decoded.height, 256);
  });
}
