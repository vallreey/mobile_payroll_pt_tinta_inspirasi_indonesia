import 'package:supabase_flutter/supabase_flutter.dart';

class EmployeeManagementActions {
  static const roles = ['karyawan', 'supervisor', 'hrd', 'direktur'];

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

  static Future<void> updateBaseSalary({
    required int employeeId,
    required int baseSalary,
  }) async {
    if (baseSalary <= 0) {
      throw ArgumentError.value(
        baseSalary,
        'baseSalary',
        'Gaji pokok harus lebih dari Rp0.',
      );
    }

    final employee = await Supabase.instance.client
        .from('tbl_karyawan')
        .update({'gaji_pokok': baseSalary})
        .eq('id_karyawan', employeeId)
        .select('id_karyawan')
        .maybeSingle();

    if (employee == null) {
      throw StateError('Data karyawan tidak ditemukan atau tidak diperbarui.');
    }
  }

  static Future<void> updateRole({
    required int employeeId,
    required String role,
  }) async {
    if (!roles.contains(role)) {
      throw ArgumentError.value(role, 'role', 'Role tidak diizinkan.');
    }

    await Supabase.instance.client.rpc(
      'update_employee_role',
      params: {
        'p_employee_id': employeeId,
        'p_role': role,
      },
    );
  }

  static Future<void> updatePassword({
    required int employeeId,
    required String password,
  }) async {
    if (password.length < 8) {
      throw const FormatException('Password minimal 8 karakter.');
    }

    await _invokeAccountManagement({
      'action': 'change_password',
      'employee_id': employeeId,
      'password': password,
    });
  }

  static Future<void> _invokeAccountManagement(
    Map<String, dynamic> body,
  ) async {
    late final FunctionResponse response;
    try {
      response = await Supabase.instance.client.functions.invoke(
        'manage-employee-account',
        body: body,
      );
    } on FunctionException catch (error) {
      if (error.status == 404) {
        throw StateError(
          'Edge Function manage-employee-account belum di-deploy ke project '
          'Supabase ini.',
        );
      }
      rethrow;
    }

    if (response.data is! Map || response.data['success'] != true) {
      throw StateError('Pengelolaan akun karyawan gagal: ${response.data}');
    }
  }
}
