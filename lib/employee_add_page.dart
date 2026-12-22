import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'employee_document_service.dart';

class EmployeeAddPage extends StatefulWidget {
  const EmployeeAddPage({
    super.key,
    required this.departments,
    required this.supervisors,
    required this.onBack,
    required this.onSaved,
  });

  final List<EmployeeAddOption> departments;
  final List<EmployeeAddOption> supervisors;
  final VoidCallback onBack;
  final VoidCallback onSaved;

  @override
  State<EmployeeAddPage> createState() => _EmployeeAddPageState();
}

class _EmployeeAddPageState extends State<EmployeeAddPage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  final _formKey = GlobalKey<FormState>();
  final Map<String, GlobalKey<FormFieldState<String>>> _fieldKeys = {};
  final Map<String, PlatformFile> _selectedDocuments = {};
  bool _showPassword = false;
  bool _isSaving = false;
  int? _createdEmployeeId;
  String _role = 'karyawan';
  String _gender = '';
  String _department = '0';
  String _supervisor = '';
  String _employmentStatus = 'tetap';
  DateTime? _birthDate;
  DateTime? _joinDate;

  GlobalKey<FormFieldState<String>> _fieldKey(String name) {
    return _fieldKeys.putIfAbsent(
      name,
      () => GlobalKey<FormFieldState<String>>(),
    );
  }

  Future<void> _selectDate({required bool birthDate}) async {
    final current = birthDate ? _birthDate : _joinDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (birthDate) {
        _birthDate = selected;
      } else {
        _joinDate = selected;
      }
    });
  }

  Future<void> _attemptSubmit() async {
    if (_isSaving) return;
    if (_createdEmployeeId == null && !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (_createdEmployeeId == null) {
        final response = await Supabase.instance.client.rpc(
          'create_employee_account',
          params: {'p_payload': _accountPayload()},
        );
        if (response is! Map) {
          throw const FormatException(
            'Respons pembuatan akun dari Supabase tidak valid.',
          );
        }
        final employeeId = _intValue(response['id_karyawan']);
        if (employeeId == null) {
          throw const FormatException(
            'ID karyawan tidak ditemukan pada respons Supabase.',
          );
        }
        _createdEmployeeId = employeeId;
        if (mounted) setState(() {});
      }

      final employeeId = _createdEmployeeId!;
      for (final entry in _selectedDocuments.entries.toList()) {
        final type = EmployeeDocumentType.all.firstWhere(
          (documentType) => documentType.key == entry.key,
        );
        await EmployeeDocumentService.upload(
          employeeId: employeeId,
          documentType: type,
          file: entry.value,
        );
        if (mounted) {
          setState(() => _selectedDocuments.remove(entry.key));
        }
      }

      if (mounted) widget.onSaved();
    } catch (error) {
      if (!mounted) return;
      final message = _createdEmployeeId == null
          ? 'Gagal menyimpan karyawan: $error'
          : 'Akun dan data karyawan sudah tersimpan. Unggahan dokumen '
                'belum selesai: $error. Tekan tombol lagi untuk mencoba ulang.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Map<String, dynamic> _accountPayload() {
    String? value(String name) => _fieldKeys[name]?.currentState?.value?.trim();
    final quota = value('annual_leave_quota');
    final remainingLeave = value('remaining_leave');
    final departmentId = int.tryParse(_department);
    final supervisorId = int.tryParse(_supervisor);

    return {
      'email': value('email'),
      'password': value('password'),
      'role': _role,
      'full_name': value('full_name'),
      'nik': value('nik'),
      'gender': _gender.isEmpty ? null : _gender,
      'birth_date': _birthDate == null ? null : _dateIso(_birthDate!),
      'address': value('address'),
      'position': value('position'),
      'department_id': departmentId == null || departmentId == 0
          ? null
          : departmentId,
      'supervisor_id': supervisorId == null || supervisorId == 0
          ? null
          : supervisorId,
      'employment_status': _employmentStatus,
      'join_date': _joinDate == null ? null : _dateIso(_joinDate!),
      'annual_leave_quota': quota == null || quota.isEmpty ? null : quota,
      'remaining_leave': remainingLeave == null || remainingLeave.isEmpty
          ? null
          : remainingLeave,
      'base_salary': value('base_salary'),
      'bank_name': value('bank_name'),
      'bank_account_number': value('bank_account_number'),
      'bank_account_holder': value('bank_account_holder'),
    };
  }

  Future<void> _pickDocument(EmployeeDocumentType type) async {
    try {
      final file = await EmployeeDocumentService.pickDocument();
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size == null || size == 0) {
        throw StateError('File kosong atau tidak dapat dibaca.');
      }
      if (size > EmployeeDocumentService.maxFileSize) {
        throw StateError('Ukuran file maksimal 4 MB.');
      }
      if (mounted) {
        setState(() => _selectedDocuments[type.key] = file);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memilih file: $error')));
    }
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static String _dateIso(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Tambah Karyawan',
                        style: TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Data karyawan baru beserta akun login',
                        style: TextStyle(color: _muted, fontSize: 14),
                      ),
                      const SizedBox(height: 20),
                      _buildAccountSection(),
                      const SizedBox(height: 16),
                      _buildPersonalSection(),
                      const SizedBox(height: 16),
                      _buildEmploymentSection(),
                      const SizedBox(height: 16),
                      _buildSalarySection(),
                      const SizedBox(height: 16),
                      _buildDocumentsSection(),
                      const SizedBox(height: 20),
                      _buildActions(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali ke manajemen karyawan',
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, color: _navy),
          ),
          const SizedBox(width: 6),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manajemen Karyawan',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
                Text(
                  'Tambah Karyawan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.notifications_none,
            size: 22,
            color: Color(0xFF334155),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection() {
    return _FormSection(
      title: 'Akun login',
      description: 'Akun langsung aktif dan disetujui. Berikan kata sandi awal kepada karyawan.',
      children: [
        _textField(
          label: 'Email',
          fieldKey: 'email',
          required: true,
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            final email = value?.trim() ?? '';
            if (email.isEmpty) return 'Email wajib diisi.';
            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
              return 'Format email tidak valid.';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        _textField(
          label: 'Kata sandi awal',
          fieldKey: 'password',
          required: true,
          obscureText: !_showPassword,
          suffix: IconButton(
            tooltip: _showPassword
                ? 'Sembunyikan kata sandi'
                : 'Tampilkan kata sandi',
            onPressed: () => setState(() => _showPassword = !_showPassword),
            icon: Icon(
              _showPassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: _muted,
            ),
          ),
          validator: (value) {
            final password = value ?? '';
            if (password.isEmpty) return 'Kata sandi wajib diisi.';
            if (password.length < 8 ||
                !RegExp(r'[A-Za-z]').hasMatch(password) ||
                !RegExp(r'[0-9]').hasMatch(password)) {
              return 'Minimal 8 karakter dan mengandung huruf serta angka.';
            }
            return null;
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'Minimal 8 karakter, mengandung huruf dan angka.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 16),
        _dropdownField(
          label: 'Peran akun',
          value: _role,
          options: const {
            'karyawan': 'Karyawan',
            'hrd': 'HRD',
            'supervisor': 'Supervisor',
            'direktur': 'Direktur',
            'super_admin': 'Super Admin',
          },
          onChanged: (value) => setState(() => _role = value),
        ),
      ],
    );
  }

  Widget _buildPersonalSection() {
    return _FormSection(
      title: 'Data pribadi',
      children: [
        _textField(
          label: 'Nama lengkap',
          fieldKey: 'full_name',
          required: true,
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Nama lengkap wajib diisi.'
              : null,
        ),
        const SizedBox(height: 16),
        _textField(
          label: 'Employee ID (NIK)',
          fieldKey: 'nik',
          required: true,
          hint: 'Contoh: KRY-0002',
          validator: (value) {
            final nik = value?.trim() ?? '';
            if (nik.isEmpty) return 'NIK wajib diisi.';
            if (nik.length > 20 || !RegExp(r'^[A-Za-z0-9.-]+$').hasMatch(nik)) {
              return 'Gunakan maksimal 20 huruf, angka, titik, atau strip.';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        _twoColumns(
          _dropdownField(
            label: 'Gender',
            value: _gender,
            options: const {
              '': 'Belum diisi',
              'L': 'Laki-laki',
              'P': 'Perempuan',
            },
            onChanged: (value) => setState(() => _gender = value),
          ),
          _dateField(
            label: 'Tanggal lahir',
            date: _birthDate,
            onTap: () => _selectDate(birthDate: true),
          ),
        ),
        const SizedBox(height: 16),
        _textField(
          label: 'Alamat',
          fieldKey: 'address',
          maxLines: 3,
          keyboardType: TextInputType.streetAddress,
        ),
      ],
    );
  }

  Widget _buildEmploymentSection() {
    final departmentOptions = <String, String>{'0': 'Belum diisi'};
    for (final department in widget.departments) {
      departmentOptions[department.id.toString()] = department.name;
    }

    final supervisorOptions = <String, String>{
      '': 'Tanpa atasan (ditangani HRD)',
    };
    for (final supervisor in widget.supervisors) {
      supervisorOptions[supervisor.id.toString()] = supervisor.name;
    }

    return _FormSection(
      title: 'Kepegawaian',
      children: [
        _twoColumns(
          _textField(label: 'Jabatan', fieldKey: 'position'),
          _dropdownField(
            label: 'Divisi',
            value: _department,
            options: departmentOptions,
            onChanged: (value) => setState(() => _department = value),
          ),
        ),
        const SizedBox(height: 16),
        _dropdownField(
          label: 'Atasan langsung',
          value: _supervisor,
          options: supervisorOptions,
          onChanged: (value) => setState(() => _supervisor = value),
        ),
        const SizedBox(height: 6),
        const Text(
          'Penerima notifikasi dan penyetuju absensi, cuti, serta pengajuan payroll karyawan ini.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 16),
        _twoColumns(
          _dropdownField(
            label: 'Status kepegawaian',
            required: true,
            value: _employmentStatus,
            options: const {
              'tetap': 'Tetap',
              'kontrak': 'Kontrak',
              'percobaan': 'Percobaan',
            },
            onChanged: (value) => setState(() => _employmentStatus = value),
          ),
          _dateField(
            label: 'Tanggal masuk',
            date: _joinDate,
            onTap: () => _selectDate(birthDate: false),
          ),
        ),
        const SizedBox(height: 16),
        _textField(
          label: 'Kuota tahunan khusus (opsional)',
          fieldKey: 'annual_leave_quota',
          keyboardType: TextInputType.number,
          hint: 'Kosongkan untuk mengikuti kuota default',
          validator: _nonNegativeIntegerValidator,
        ),
        const SizedBox(height: 8),
        const Text(
          'Kosongkan untuk mengikuti kuota default sistem 12 hari.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 16),
        _textField(
          label: 'Sisa cuti saat ini (hari)',
          fieldKey: 'remaining_leave',
          keyboardType: TextInputType.number,
          validator: _nonNegativeIntegerValidator,
        ),
        const SizedBox(height: 8),
        const Text(
          'Kosongkan agar saldo awal mengikuti kuota efektif karyawan.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSalarySection() {
    return _FormSection(
      title: 'Gaji dan rekening',
      children: [
        _textField(
          label: 'Gaji pokok per bulan (Rp)',
          fieldKey: 'base_salary',
          keyboardType: TextInputType.number,
          initialValue: '0',
          validator: _nonNegativeNumberValidator,
        ),
        const SizedBox(height: 16),
        _twoColumns(
          _textField(label: 'Nama bank', fieldKey: 'bank_name'),
          _textField(
            label: 'No. rekening',
            fieldKey: 'bank_account_number',
            keyboardType: TextInputType.number,
          ),
        ),
        const SizedBox(height: 16),
        _textField(
          label: 'Nama pemilik rekening',
          fieldKey: 'bank_account_holder',
        ),
        const SizedBox(height: 20),
        const Divider(height: 1, color: _border),
        const SizedBox(height: 16),
        const Text(
          'Komponen Gaji Khusus',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Komponen khusus dapat berupa nominal bulanan, per periode, atau berdasarkan ambang kehadiran.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pengaturan komponen gaji belum diaktifkan.'),
            ),
          ),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tambah komponen'),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor: _blue,
            side: const BorderSide(color: _blue),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            border: Border.all(color: _border, style: BorderStyle.solid),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'Belum ada komponen khusus untuk karyawan ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsSection() {
    return _FormSection(
      title: 'Dokumen',
      children: [
        for (
          var index = 0;
          index < EmployeeDocumentType.all.length;
          index++
        ) ...[
          _uploadField(EmployeeDocumentType.all[index]),
          if (index != EmployeeDocumentType.all.length - 1)
            const Divider(height: 24, color: _border),
        ],
      ],
    );
  }

  Widget _uploadField(EmployeeDocumentType type) {
    final selectedFile = _selectedDocuments[type.key];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          type.label,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _isSaving ? null : () => _pickDocument(type),
              icon: const Icon(Icons.upload_file, size: 17),
              label: const Text('Pilih file'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1E40AF),
                backgroundColor: const Color(0xFFEFF6FF),
                side: BorderSide.none,
              ),
            ),
          ],
        ),
        if (selectedFile != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              selectedFile.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Belum ada file dipilih',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        const SizedBox(height: 4),
        const Text(
          'JPG, PNG, atau PDF; maksimal 4 MB.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final addButton = FilledButton.icon(
          onPressed: _isSaving ? null : _attemptSubmit,
          icon: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.person_add_alt_1, size: 18),
          label: Text(
            _createdEmployeeId == null
                ? 'Tambah karyawan'
                : 'Selesaikan unggahan',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: _blue,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
        );
        final cancelButton = OutlinedButton(
          onPressed: widget.onBack,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          child: const Text('Batal'),
        );

        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [addButton, const SizedBox(height: 10), cancelButton],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [cancelButton, const SizedBox(width: 12), addButton],
        );
      },
    );
  }

  Widget _twoColumns(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(children: [first, const SizedBox(height: 16), second]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 16),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  Widget _textField({
    required String label,
    String? fieldKey,
    bool required = false,
    String? hint,
    String? initialValue,
    int maxLines = 1,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label, required: required),
        const SizedBox(height: 7),
        TextFormField(
          key: fieldKey == null ? null : _fieldKey(fieldKey),
          initialValue: initialValue,
          obscureText: obscureText,
          keyboardType: keyboardType,
          maxLines: obscureText ? 1 : maxLines,
          validator:
              validator ??
              (required
                  ? (value) => value == null || value.trim().isEmpty
                        ? '$label wajib diisi.'
                        : null
                  : null),
          decoration: _inputDecoration(hint: hint, suffix: suffix),
        ),
      ],
    );
  }

  Widget _dropdownField({
    required String label,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String> onChanged,
    bool required = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label, required: required),
        const SizedBox(height: 7),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: _inputDecoration(),
          items: options.entries
              .map(
                (option) => DropdownMenuItem(
                  value: option.key,
                  child: Text(option.value, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(growable: false),
          onChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
        ),
      ],
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 7),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: InputDecorator(
            decoration: _inputDecoration(
              suffix: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(
              date == null ? 'Pilih tanggal' : _dateLabel(date),
              style: TextStyle(
                color: date == null
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF0F172A),
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label, {bool required = false}) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        children: [
          TextSpan(text: label),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Color(0xFFD13B3B)),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({String? hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _blue, width: 1.5),
      ),
    );
  }

  static String? _nonNegativeIntegerValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final number = int.tryParse(value);
    if (number == null || number < 0) return 'Masukkan bilangan bulat positif.';
    return null;
  }

  static String? _nonNegativeNumberValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final number = num.tryParse(value);
    if (number == null || number < 0) return 'Masukkan nominal yang valid.';
    return null;
  }

  static String _dateLabel(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.title,
    required this.children,
    this.description,
  });

  final String title;
  final String? description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 5),
            Text(
              description!,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class EmployeeAddOption {
  const EmployeeAddOption({required this.id, required this.name});

  final int id;
  final String name;
}
