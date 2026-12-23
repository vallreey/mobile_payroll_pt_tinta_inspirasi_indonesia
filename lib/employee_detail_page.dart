import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'employee_document_service.dart';
import 'employee_management_actions.dart';

class EmployeeDetailPage extends StatefulWidget {
  const EmployeeDetailPage({super.key, required this.employeeId});

  final int employeeId;

  @override
  State<EmployeeDetailPage> createState() => _EmployeeDetailPageState();
}

class _EmployeeDetailPageState extends State<EmployeeDetailPage> {
  late Future<EmployeeDetailData> _employee;
  bool _isDeactivating = false;
  bool _isUpdatingSalary = false;
  final Set<String> _uploadingDocumentTypes = {};

  @override
  void initState() {
    super.initState();
    _employee = EmployeeDetailData.load(widget.employeeId);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deactivate(EmployeeDetailData employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nonaktifkan karyawan?'),
        content: Text(
          'Akun ${employee.name} dan data karyawannya akan dinonaktifkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeactivating = true);
    try {
      await EmployeeManagementActions.deactivate(
        employeeId: employee.id,
        userId: employee.userId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal menonaktifkan karyawan: $error');
    } finally {
      if (mounted) setState(() => _isDeactivating = false);
    }
  }

  Future<void> _editBaseSalary(EmployeeDetailData employee) async {
    final controller = TextEditingController(
      text: (employee.baseSalary ?? 0).round().toString(),
    );
    final formKey = GlobalKey<FormState>();
    final newSalary = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Gaji Pokok'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Gaji pokok per bulan (Rp)',
              prefixText: 'Rp ',
            ),
            validator: (value) {
              final salary = int.tryParse(value ?? '');
              if (salary == null || salary <= 0) {
                return 'Masukkan gaji lebih dari Rp0.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, int.parse(controller.text));
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newSalary == null || !mounted) return;
    setState(() => _isUpdatingSalary = true);
    try {
      await EmployeeManagementActions.updateBaseSalary(
        employeeId: employee.id,
        baseSalary: newSalary,
      );
      if (!mounted) return;
      setState(() => _employee = EmployeeDetailData.load(widget.employeeId));
      _showMessage('Gaji pokok berhasil diperbarui.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal memperbarui gaji pokok: $error');
    } finally {
      if (mounted) setState(() => _isUpdatingSalary = false);
    }
  }

  Future<void> _uploadDocument(
    EmployeeDetailData employee,
    EmployeeDocumentType type,
  ) async {
    if (_uploadingDocumentTypes.contains(type.key)) return;
    setState(() => _uploadingDocumentTypes.add(type.key));
    try {
      final file = await EmployeeDocumentService.pickDocument();
      if (file == null || !mounted) return;
      await EmployeeDocumentService.upload(
        employeeId: employee.id,
        documentType: type,
        file: file,
      );
      if (!mounted) return;
      _showMessage('${type.label} berhasil diunggah.');
      setState(() => _employee = EmployeeDetailData.load(widget.employeeId));
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal mengunggah ${type.label}: $error');
    } finally {
      if (mounted) setState(() => _uploadingDocumentTypes.remove(type.key));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172554),
        elevation: 0,
        title: const Text(
          'Detail Karyawan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<EmployeeDetailData>(
        future: _employee,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildError(snapshot.error!);
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            );
          }

          final employee = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _buildProfileCard(employee),
              const SizedBox(height: 14),
              _buildSection(
                title: 'Data Pribadi',
                icon: Icons.person_outline,
                rows: [
                  _DetailRow('NIK', employee.nik),
                  _DetailRow('Email', employee.email),
                  _DetailRow('Jenis Kelamin', employee.genderLabel),
                  _DetailRow('Tanggal Lahir', _dateLabel(employee.birthDate)),
                  _DetailRow('No. Telepon', employee.phone),
                  _DetailRow('Alamat', employee.address),
                ],
              ),
              const SizedBox(height: 14),
              _buildSection(
                title: 'Data Kepegawaian',
                icon: Icons.badge_outlined,
                rows: [
                  _DetailRow('Jabatan', employee.position),
                  _DetailRow('Departemen', employee.department),
                  _DetailRow('Atasan', employee.supervisor),
                  _DetailRow(
                    'Status Kepegawaian',
                    employee.employmentStatusLabel,
                  ),
                  _DetailRow('Tanggal Masuk', _dateLabel(employee.joinDate)),
                  _DetailRow('Status Karyawan', employee.statusLabel),
                  _DetailRow(
                    'Kuota Cuti Tahunan',
                    employee.annualLeaveQuota == null
                        ? 'Mengikuti pengaturan sistem'
                        : '${employee.annualLeaveQuota} hari'
                              '${employee.leaveQuotaYear == null ? '' : ' (${employee.leaveQuotaYear})'}',
                  ),
                  _DetailRow(
                    'Sisa Cuti',
                    employee.remainingLeave == null
                        ? '—'
                        : '${employee.remainingLeave} hari',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildSection(
                title: 'Gaji & Rekening',
                icon: Icons.account_balance_wallet_outlined,
                rows: [
                  _DetailRow('Gaji Pokok', _moneyLabel(employee.baseSalary)),
                  _DetailRow('Nama Bank', employee.bankName),
                  _DetailRow('No. Rekening', employee.bankAccountNumber),
                  _DetailRow(
                    'Nama Pemilik Rekening',
                    employee.bankAccountHolder,
                  ),
                ],
                action: TextButton.icon(
                  onPressed: _isUpdatingSalary
                      ? null
                      : () => _editBaseSalary(employee),
                  icon: _isUpdatingSalary
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Ubah'),
                ),
              ),
              const SizedBox(height: 14),
              _buildDocumentsSection(employee),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfileCard(EmployeeDetailData employee) {
    final activeColor = employee.isActive
        ? const Color(0xFF15803D)
        : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/logoPT.png',
                width: 44,
                height: 44,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.business,
                  size: 40,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'PT Tinta Inspirasi Indonesia',
                  style: TextStyle(
                    color: Color(0xFF172554),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  employee.initials,
                  style: const TextStyle(
                    color: Color(0xFF1E40AF),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      employee.position,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _StatusPill(
                          label: employee.statusLabel,
                          color: activeColor,
                        ),
                        _StatusPill(
                          label: employee.employmentStatusLabel,
                          color: const Color(0xFF1D4ED8),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, size: 17),
                label: const Text('Kembali'),
              ),
              OutlinedButton.icon(
                onPressed: employee.isActive && !_isDeactivating
                    ? () => _deactivate(employee)
                    : null,
                icon: _isDeactivating
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_off_outlined, size: 17),
                label: const Text('Nonaktifkan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<_DetailRow> rows,
    Widget? action,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: const Color(0xFF2563EB)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF172554),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: 8),
          for (final row in rows) _buildDetailRow(row.label, row.value),
        ],
      ),
    );
  }

  Widget _buildDocumentsSection(EmployeeDetailData employee) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.description_outlined,
                size: 19,
                color: Color(0xFF2563EB),
              ),
              SizedBox(width: 9),
              Text(
                'Dokumen',
                style: TextStyle(
                  color: Color(0xFF172554),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final type in EmployeeDocumentType.all)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type.label,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          employee.documents[type.key] ?? 'Belum diunggah',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _uploadingDocumentTypes.contains(type.key)
                        ? null
                        : () => _uploadDocument(employee, type),
                    child: _uploadingDocumentTypes.contains(type.key)
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Unggah'),
                  ),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'JPG, PNG, atau PDF; maksimal 4 MB.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 38, color: Color(0xFFDC2626)),
            const SizedBox(height: 12),
            const Text(
              'Detail karyawan tidak dapat dimuat.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }
}

class EmployeeDetailData {
  const EmployeeDetailData({
    required this.id,
    required this.userId,
    required this.name,
    required this.nik,
    required this.email,
    required this.position,
    required this.department,
    required this.supervisor,
    required this.phone,
    required this.address,
    required this.gender,
    required this.birthDate,
    required this.joinDate,
    required this.employmentStatus,
    required this.employeeStatus,
    required this.accountStatus,
    required this.baseSalary,
    required this.remainingLeave,
    required this.annualLeaveQuota,
    required this.leaveQuotaYear,
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankAccountHolder,
    required this.documents,
  });

  final int id;
  final int userId;
  final String name;
  final String nik;
  final String email;
  final String position;
  final String department;
  final String supervisor;
  final String phone;
  final String address;
  final String? gender;
  final String? birthDate;
  final String? joinDate;
  final String employmentStatus;
  final String employeeStatus;
  final String accountStatus;
  final num? baseSalary;
  final int? remainingLeave;
  final int? annualLeaveQuota;
  final int? leaveQuotaYear;
  final String bankName;
  final String bankAccountNumber;
  final String bankAccountHolder;
  final Map<String, String> documents;

  bool get isActive => employeeStatus == 'aktif' && accountStatus == 'aktif';
  String get statusLabel => isActive ? 'Aktif' : 'Nonaktif';
  String get genderLabel => switch (gender) {
    'L' => 'Laki-laki',
    'P' => 'Perempuan',
    _ => '—',
  };
  String get employmentStatusLabel => switch (employmentStatus) {
    'tetap' => 'Tetap',
    'kontrak' => 'Kontrak',
    'percobaan' => 'Percobaan',
    _ => _displayValue(employmentStatus),
  };
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  static Future<EmployeeDetailData> load(int employeeId) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final account = await client
        .from('tbl_pengguna')
        .select('role')
        .eq('auth_id', user.id)
        .maybeSingle();
    if (account?['role'] != 'super_admin') {
      throw StateError('Detail ini hanya dapat diakses superadmin.');
    }

    final row = await client
        .from('tbl_karyawan')
        .select(
          'id_karyawan,id_pengguna,nik,nama_lengkap,jabatan,id_departemen,'
          'id_atasan,no_telepon,alamat,jenis_kelamin,tanggal_lahir,'
          'tanggal_masuk,status_kepegawaian,status,gaji_pokok,sisa_cuti,'
          'kuota_cuti_tahunan,tahun_kuota_cuti,nama_bank,no_rekening,'
          'nama_pemilik_rekening,dokumen_ktp',
        )
        .eq('id_karyawan', employeeId)
        .maybeSingle();
    if (row == null) {
      throw StateError('Data karyawan tidak ditemukan.');
    }

    final userId = _intValue(row['id_pengguna']);
    if (userId == null) {
      throw const FormatException('ID akun pengguna tidak valid.');
    }
    final profile = await client
        .from('tbl_pengguna')
        .select('email,status')
        .eq('id_pengguna', userId)
        .maybeSingle();
    if (profile == null) {
      throw StateError('Akun pengguna karyawan tidak ditemukan.');
    }

    final departmentId = _intValue(row['id_departemen']);
    final department = departmentId == null
        ? null
        : await client
              .from('tbl_departemen')
              .select('nama_departemen')
              .eq('id_departemen', departmentId)
              .maybeSingle();
    final supervisorId = _intValue(row['id_atasan']);
    final supervisor = supervisorId == null
        ? null
        : await client
              .from('tbl_karyawan')
              .select('nama_lengkap')
              .eq('id_karyawan', supervisorId)
              .maybeSingle();
    final documentRows = await client
        .from('tbl_dokumen_karyawan')
        .select('type_key,path_file')
        .eq('id_karyawan', employeeId)
        .order('created_at', ascending: false);
    final documents = <String, String>{};
    for (final document in documentRows) {
      final typeKey = document['type_key']?.toString();
      final path = document['path_file']?.toString();
      if (typeKey != null && path != null && path.isNotEmpty) {
        documents.putIfAbsent(typeKey, () => path.split('/').last);
      }
    }
    final legacyKtpPath = row['dokumen_ktp']?.toString();
    if ((documents['ktp'] == null || documents['ktp']!.isEmpty) &&
        legacyKtpPath != null &&
        legacyKtpPath.isNotEmpty) {
      documents['ktp'] = legacyKtpPath.split('/').last;
    }

    return EmployeeDetailData(
      id: _intValue(row['id_karyawan']) ?? employeeId,
      userId: userId,
      name: row['nama_lengkap']?.toString() ?? 'Tanpa nama',
      nik: row['nik']?.toString() ?? '—',
      email: profile['email']?.toString() ?? '—',
      position: _displayValue(row['jabatan']),
      department: _displayValue(department?['nama_departemen']),
      supervisor: _displayValue(supervisor?['nama_lengkap']),
      phone: _displayValue(row['no_telepon']),
      address: _displayValue(row['alamat']),
      gender: row['jenis_kelamin']?.toString(),
      birthDate: row['tanggal_lahir']?.toString(),
      joinDate: row['tanggal_masuk']?.toString(),
      employmentStatus: row['status_kepegawaian']?.toString() ?? '',
      employeeStatus: row['status']?.toString() ?? '',
      accountStatus: profile['status']?.toString() ?? '',
      baseSalary: _numValue(row['gaji_pokok']),
      remainingLeave: _intValue(row['sisa_cuti']),
      annualLeaveQuota: _intValue(row['kuota_cuti_tahunan']),
      leaveQuotaYear: _intValue(row['tahun_kuota_cuti']),
      bankName: _displayValue(row['nama_bank']),
      bankAccountNumber: _displayValue(row['no_rekening']),
      bankAccountHolder: _displayValue(row['nama_pemilik_rekening']),
      documents: documents,
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static num? _numValue(Object? value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '');
  }
}

class _DetailRow {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String _displayValue(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? '—' : text;
}

String _dateLabel(String? value) {
  if (value == null || value.isEmpty) return '—';
  return value.split('T').first;
}

String _moneyLabel(num? value) {
  if (value == null) return '—';
  final digits = value.round().toString();
  final grouped = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      grouped.write('.');
    }
    grouped.write(digits[index]);
  }
  return 'Rp $grouped';
}
