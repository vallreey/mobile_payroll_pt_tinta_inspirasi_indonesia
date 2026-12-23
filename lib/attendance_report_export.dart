import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

class AttendanceReportExport {
  static Uint8List buildExcel(List<List<String>> rows) {
    final worksheetRows = rows.indexed.map((entry) {
      final rowNumber = entry.$1 + 1;
      final values = entry.$2.indexed.map((cell) {
        final columnName = _columnName(cell.$1 + 1);
        final escaped = _xmlEscape(cell.$2);
        return '<c r="$columnName$rowNumber" t="inlineStr">'
            '<is><t xml:space="preserve">$escaped</t></is></c>';
      }).join();
      return '<row r="$rowNumber">$values</row>';
    }).join();
    final archive = Archive()
      ..addFile(_zipFile('[Content_Types].xml', _contentTypesXml))
      ..addFile(_zipFile('_rels/.rels', _packageRelationsXml))
      ..addFile(_zipFile('xl/workbook.xml', _workbookXml))
      ..addFile(_zipFile('xl/_rels/workbook.xml.rels', _workbookRelationsXml))
      ..addFile(
        _zipFile(
          'xl/worksheets/sheet1.xml',
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
              '<worksheet xmlns="http://schemas.openxmlformats.org/'
              'spreadsheetml/2006/main"><sheetData>$worksheetRows'
              '</sheetData></worksheet>',
        ),
      );
    return ZipEncoder().encodeBytes(archive);
  }

  static ArchiveFile _zipFile(String name, String content) {
    final bytes = utf8.encode(content);
    return ArchiveFile(name, bytes.length, bytes);
  }

  static const _contentTypesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '</Types>';
  static const _packageRelationsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';
  static const _workbookXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="Laporan Absensi" sheetId="1" r:id="rId1"/>'
      '</sheets></workbook>';
  static const _workbookRelationsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '</Relationships>';

  static String _xmlEscape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _columnName(int column) {
    var result = '';
    var value = column;
    while (value > 0) {
      final remainder = (value - 1) % 26;
      result = String.fromCharCode(65 + remainder) + result;
      value = (value - 1) ~/ 26;
    }
    return result;
  }
}
