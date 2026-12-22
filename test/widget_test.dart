import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/login_page.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/main.dart';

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
}
