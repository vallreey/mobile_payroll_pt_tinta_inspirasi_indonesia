import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EmployeeDocumentType {
  const EmployeeDocumentType({required this.key, required this.label});

  final String key;
  final String label;

  static const all = [
    EmployeeDocumentType(key: 'ktp', label: 'Scan KTP'),
    EmployeeDocumentType(key: 'lamaran_kerja', label: 'Lamaran Kerja'),
    EmployeeDocumentType(key: 'jaminan_bpkb', label: 'Jaminan BPKB'),
    EmployeeDocumentType(key: 'jaminan_ijazah', label: 'Jaminan Ijazah'),
    EmployeeDocumentType(key: 'kartu_keluarga', label: 'Kartu Keluarga'),
  ];
}

class EmployeeDocumentService {
  static const bucketName = 'employee-documents';
  static const maxFileSize = 4 * 1024 * 1024;
  static const allowedExtensions = ['jpg', 'jpeg', 'png', 'pdf'];

  static Future<PlatformFile?> pickDocument() {
    return FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      dialogTitle: 'Pilih dokumen karyawan',
    );
  }

  static Future<void> upload({
    required int employeeId,
    required EmployeeDocumentType documentType,
    required PlatformFile file,
  }) async {
    final extension = file.extension?.toLowerCase();
    if (extension == null || !allowedExtensions.contains(extension)) {
      throw StateError('Format file harus JPG, PNG, atau PDF.');
    }

    final length = await file.length();
    if (length == null || length == 0) {
      throw StateError('File kosong atau tidak dapat dibaca.');
    }
    if (length > maxFileSize) {
      throw StateError('Ukuran file maksimal 4 MB.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > maxFileSize) {
      throw StateError('Ukuran file maksimal 4 MB.');
    }

    final path = _storagePath(employeeId, documentType, file.name, extension);
    final client = Supabase.instance.client;
    await client.storage
        .from(bucketName)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _contentType(extension),
            upsert: false,
          ),
        );

    try {
      await client.from('tbl_dokumen_karyawan').insert({
        'id_karyawan': employeeId,
        'jenis_dokumen': documentType.label,
        'type_key': documentType.key,
        'path_file': path,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (error) {
      try {
        await client.storage.from(bucketName).remove([path]);
      } catch (cleanupError) {
        throw StateError(
          'Metadata dokumen gagal disimpan ($error) dan file sementara '
          'gagal dibersihkan ($cleanupError).',
        );
      }
      rethrow;
    }
  }

  static String _storagePath(
    int employeeId,
    EmployeeDocumentType type,
    String fileName,
    String extension,
  ) {
    final baseName = fileName
        .replaceAll(RegExp(r'\.[^.]*$'), '')
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final shortenedName = baseName.length > 72
        ? baseName.substring(0, 72)
        : baseName;
    return '$employeeId/${type.key}/'
        '${DateTime.now().microsecondsSinceEpoch}_$shortenedName.$extension';
  }

  static String _contentType(String extension) {
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'pdf' => 'application/pdf',
      _ => 'application/octet-stream',
    };
  }
}
