import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';

class PayrollService {
  static SupabaseClient get _client {
    if (!SupabaseConfig.isConfigured) {
      throw StateError(
        'Supabase belum dikonfigurasi. Ikuti docs/SUPABASE_SETUP.md.',
      );
    }
    return Supabase.instance.client;
  }

  static User? get currentUser => SupabaseConfig.isConfigured
      ? Supabase.instance.client.auth.currentUser
      : null;

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<AuthResponse> signUp({
    required String name,
    required String nik,
    required String email,
    required String password,
  }) {
    return _client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: SupabaseConfig.redirectUrl,
      data: {'full_name': name, 'nik': nik},
    );
  }

  static Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  static Future<void> sendPasswordReset(String email) {
    return _client.auth.resetPasswordForEmail(
      email,
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  static Future<void> signOut() => _client.auth.signOut();

  static Future<Map<String, dynamic>> getProfile() async {
    final user = _requireUser();
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) {
      throw StateError('Profil pengguna belum tersedia di Supabase.');
    }
    return row;
  }

  static Future<List<Map<String, dynamic>>> getRequests({
    String? status,
  }) async {
    final normalizedStatus =
        status == null || status == 'Semua' ? null : status.toLowerCase();
    final rows = normalizedStatus == null
        ? await _client
            .from('payroll_requests')
            .select()
            .order('created_at', ascending: false)
        : await _client
            .from('payroll_requests')
            .select()
            .eq('status', normalizedStatus)
            .order('created_at', ascending: false);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<String> submitRequest({
    required String type,
    required String reason,
    DateTime? startDate,
    DateTime? endDate,
    int? durationDays,
    double? amount,
    String? attachmentName,
    Uint8List? attachmentBytes,
    String? attachmentMimeType,
  }) async {
    final user = _requireUser();
    String? attachmentPath;
    if (attachmentBytes != null && attachmentName != null) {
      final safeName = attachmentName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      attachmentPath =
          '${user.id}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      await _client.storage.from('request-attachments').uploadBinary(
            attachmentPath,
            attachmentBytes,
            fileOptions: FileOptions(
              contentType: attachmentMimeType,
              upsert: false,
            ),
          );
    }

    final result = await _client.rpc(
      'submit_payroll_request',
      params: {
        'p_request_type': type,
        'p_reason': reason,
        'p_start_date': startDate?.toIso8601String().substring(0, 10),
        'p_end_date': endDate?.toIso8601String().substring(0, 10),
        'p_duration_days': durationDays,
        'p_amount': amount,
        'p_attachment_path': attachmentPath,
      },
    );
    if (result is! String) {
      throw StateError('Supabase tidak mengembalikan ID pengajuan.');
    }
    return result;
  }

  static Future<List<Map<String, dynamic>>> getApprovals() async {
    final user = _requireUser();
    final rows = await _client
        .from('approval_steps')
        .select(
          'id, request_id, step_order, status, note, created_at, '
          'payroll_requests(id, request_type, reason, start_date, end_date, '
          'duration_days, amount, status, created_at, attachment_path)',
        )
        .eq('approver_id', user.id)
        .order('created_at', ascending: false);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<void> reviewRequest({
    required String stepId,
    required bool approve,
    String? note,
  }) async {
    await _client.rpc(
      'review_payroll_request',
      params: {
        'p_step_id': stepId,
        'p_decision': approve ? 'approved' : 'rejected',
        'p_note': note,
      },
    );
  }

  static Future<List<Map<String, dynamic>>> getPayrollRecords() async {
    final rows = await _client
        .from('payroll_records')
        .select(
          '*, profiles!payroll_records_employee_id_fkey(full_name)',
        )
        .order('period_start', ascending: false);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static User _requireUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Silakan login untuk melanjutkan.');
    }
    return user;
  }
}
