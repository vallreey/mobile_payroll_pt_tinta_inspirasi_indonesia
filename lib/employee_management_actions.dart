import 'package:supabase_flutter/supabase_flutter.dart';

class EmployeeManagementActions {
  static Future<void> deactivate({
    required int employeeId,
    required int userId,
  }) async {
    final client = Supabase.instance.client;
    final account = await client
        .from('tbl_pengguna')
        .update({'status': 'nonaktif'})
        .eq('id_pengguna', userId)
        .select('id_pengguna')
        .maybeSingle();

    if (account == null) {
      throw StateError('Akun pengguna tidak ditemukan atau tidak diperbarui.');
    }

    try {
      final employee = await client
          .from('tbl_karyawan')
          .update({'status': 'nonaktif'})
          .eq('id_karyawan', employeeId)
          .select('id_karyawan')
          .maybeSingle();

      if (employee == null) {
        throw StateError(
          'Akses akun sudah dinonaktifkan, tetapi data karyawan tidak ditemukan.',
        );
      }
    } on PostgrestException catch (error) {
      throw StateError(
        'Akses akun sudah dinonaktifkan, tetapi status karyawan gagal '
        'diperbarui: ${error.message}',
      );
    }
  }
}
