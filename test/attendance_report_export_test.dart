import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_pt_tinta_inspirasi_indonesia_mobile/attendance_report_export.dart';

void main() {
  test('Excel export is a valid workbook and escapes cell text', () {
    final bytes = AttendanceReportExport.buildExcel([
      ['Nama', 'Divisi'],
      ['R&D <West>', 'People & Culture'],
    ]);
    final workbook = ZipDecoder().decodeBytes(bytes);

    expect(workbook.findFile('[Content_Types].xml'), isNotNull);
    expect(workbook.findFile('xl/workbook.xml'), isNotNull);

    final sheet = utf8.decode(
      workbook.findFile('xl/worksheets/sheet1.xml')!.content,
    );
    expect(sheet, contains('R&amp;D &lt;West&gt;'));
    expect(sheet, contains('People &amp; Culture'));
  });
}
