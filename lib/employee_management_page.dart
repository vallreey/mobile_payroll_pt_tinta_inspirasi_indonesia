import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'employee_add_page.dart';
import 'employee_detail_page.dart';
import 'employee_management_actions.dart';

class EmployeeManagementPage extends StatefulWidget {
  const EmployeeManagementPage({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<EmployeeManagementPage> createState() => _EmployeeManagementPageState();
}

class _EmployeeManagementPageState extends State<EmployeeManagementPage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _pageSize = 8;

  late Future<EmployeeManagementData> _employees;
  final _searchController = TextEditingController();
  String? _departmentFilter;
  String? _employmentFilter;
  DateTime? _joinDateFilter;
  int _page = 0;
  bool _showAddForm = false;

  @override
  void initState() {
    super.initState();
    _employees = EmployeeManagementData.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _page = 0;
      _employees = EmployeeManagementData.load();
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleEmployeeAction(
    String action,
    EmployeeRecord employee,
  ) async {
    if (action == 'detail') {
      final deactivated = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => EmployeeDetailPage(employeeId: employee.id),
        ),
      );
      if (deactivated == true && mounted) _reload();
      return;
    }

    if (action == 'manage_role') {
      final role = await showDialog<String>(
        context: context,
        builder: (context) => _EmployeeRoleDialog(
          employeeName: employee.name,
          currentRole: employee.role,
        ),
      );
      if (!mounted || role == null || role == employee.role) return;
      try {
        await EmployeeManagementActions.updateRole(
          employeeId: employee.id,
          role: role,
        );
        if (!mounted) return;
        _showMessage('Role ${employee.name} berhasil diperbarui.');
        _reload();
      } catch (error) {
        if (!mounted) return;
        _showMessage('Gagal memperbarui role: $error');
      }
      return;
    }

    if (action == 'change_password') {
      final password = await showDialog<String>(
        context: context,
        builder: (context) =>
            _EmployeePasswordDialog(employeeName: employee.name),
      );
      if (!mounted || password == null) return;
      try {
        await EmployeeManagementActions.updatePassword(
          employeeId: employee.id,
          password: password,
        );
        if (!mounted) return;
        _showMessage('Password ${employee.name} berhasil diperbarui.');
      } catch (error) {
        if (!mounted) return;
        _showMessage('Gagal memperbarui password: $error');
      }
      return;
    }

    if (action != 'deactivate') return;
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
    if (confirmed != true) return;

    try {
      await EmployeeManagementActions.deactivate(
        employeeId: employee.id,
        userId: employee.userId,
      );
      if (!mounted) return;
      _showMessage('Karyawan berhasil dinonaktifkan.');
      _reload();
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal menonaktifkan karyawan: $error');
      _reload();
    }
  }

  Future<void> _selectJoinDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _joinDateFilter ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _joinDateFilter = selected;
      _page = 0;
    });
  }

  List<EmployeeRecord> _filterEmployees(EmployeeManagementData data) {
    final search = _searchController.text.trim().toLowerCase();
    final joinDate = _joinDateFilter == null
        ? null
        : _dateKey(_joinDateFilter!);

    return data.employees
        .where((employee) {
          final matchesSearch =
              search.isEmpty ||
              employee.name.toLowerCase().contains(search) ||
              employee.nik.toLowerCase().contains(search) ||
              (employee.position?.toLowerCase().contains(search) ?? false) ||
              (employee.email?.toLowerCase().contains(search) ?? false);
          final matchesDepartment =
              _departmentFilter == null ||
              employee.department == _departmentFilter;
          final matchesEmployment =
              _employmentFilter == null ||
              employee.employmentStatus == _employmentFilter;
          final matchesDate = joinDate == null || employee.joinDate == joinDate;
          return matchesSearch &&
              matchesDepartment &&
              matchesEmployment &&
              matchesDate;
        })
        .toList(growable: false);
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _departmentFilter = null;
      _employmentFilter = null;
      _joinDateFilter = null;
      _page = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EmployeeManagementData>(
      future: _employees,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildError(snapshot.error!);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: _blue));
        }
        final data = snapshot.data!;
        if (_showAddForm) {
          return EmployeeAddPage(
            departments: data.departmentOptions,
            supervisors: data.employees
                .where((employee) => employee.isActive)
                .map(
                  (employee) =>
                      EmployeeAddOption(id: employee.id, name: employee.name),
                )
                .toList(growable: false),
            onBack: () => setState(() => _showAddForm = false),
            onSaved: () {
              setState(() => _showAddForm = false);
              _reload();
            },
          );
        }
        return _buildPage(data);
      },
    );
  }

  Widget _buildError(Object error) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: Color(0xFFD13B3B),
                    size: 44,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Data karyawan tidak dapat dimuat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPage(EmployeeManagementData data) {
    final filteredEmployees = _filterEmployees(data);
    final pageCount = filteredEmployees.isEmpty
        ? 1
        : (filteredEmployees.length + _pageSize - 1) ~/ _pageSize;
    final pageEmployees = filteredEmployees
        .skip(_page * _pageSize)
        .take(_pageSize)
        .toList(growable: false);

    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Karyawan',
                      style: TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Gambaran umum karyawan di perusahaan',
                      style: TextStyle(color: _muted, fontSize: 14),
                    ),
                    const SizedBox(height: 20),
                    _buildSummaryCards(data),
                    const SizedBox(height: 20),
                    _buildEmployeeList(
                      data,
                      filteredEmployees,
                      pageEmployees,
                      pageCount,
                    ),
                  ],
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
            tooltip: 'Kembali',
            onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back, color: _navy),
          ),
          const SizedBox(width: 6),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PT. Tinta Inspirasi Indonesia',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
                Text(
                  'Karyawan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: _reload,
            icon: const Icon(Icons.refresh, color: _navy),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(EmployeeManagementData data) {
    final employment = [
      _CountItem('Tetap', data.permanentCount, _blue),
      _CountItem('Kontrak', data.contractCount, const Color(0xFFA56A07)),
      _CountItem('Percobaan', data.probationCount, const Color(0xFF60A5FA)),
    ];
    final gender = [
      _CountItem('Laki-laki', data.maleCount, const Color(0xFF12883E)),
      _CountItem('Perempuan', data.femaleCount, _blue),
      _CountItem('Belum diisi', data.unspecifiedGenderCount, _muted),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          _BreakdownCard(
            title: 'Status Kepegawaian',
            total: data.employees.length,
            items: employment,
          ),
          _BreakdownCard(
            title: 'Jenis Kelamin',
            total: data.employees.length,
            items: gender,
          ),
        ];
        if (constraints.maxWidth >= 620) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          );
        }
        return Column(
          children: [cards[0], const SizedBox(height: 12), cards[1]],
        );
      },
    );
  }

  Widget _buildEmployeeList(
    EmployeeManagementData data,
    List<EmployeeRecord> filteredEmployees,
    List<EmployeeRecord> pageEmployees,
    int pageCount,
  ) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Data Karyawan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Tambah karyawan',
                onSelected: (value) =>
                    setState(() => _showAddForm = value == 'add'),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'add',
                    child: Row(
                      children: [
                        Icon(Icons.person_add_alt_1, size: 18),
                        SizedBox(width: 10),
                        Text('Tambah Karyawan'),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _blue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() => _page = 0),
            decoration: InputDecoration(
              hintText: 'Cari nama, NIK, jabatan, atau email',
              prefixIcon: const Icon(Icons.search, color: _muted),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _page = 0);
                      },
                      icon: const Icon(Icons.close),
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _blue, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _buildFilters(data),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${filteredEmployees.length} karyawan ditemukan',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ),
              if (_hasFilters)
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Reset filter'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (pageEmployees.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Tidak ada karyawan yang cocok dengan filter.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
              ),
            )
          else
            for (final employee in pageEmployees) ...[
              _EmployeeCard(
                employee: employee,
                onAction: (action) => _handleEmployeeAction(action, employee),
              ),
              const SizedBox(height: 10),
            ],
          if (filteredEmployees.isNotEmpty) _buildPagination(pageCount),
        ],
      ),
    );
  }

  Widget _buildFilters(EmployeeManagementData data) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SizedBox(
          width: 155,
          child: OutlinedButton.icon(
            onPressed: _selectJoinDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text(
              _joinDateFilter == null
                  ? 'Tanggal masuk'
                  : _dateKey(_joinDateFilter!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        SizedBox(
          width: 155,
          child: _filterDropdown(
            value: _departmentFilter ?? '',
            hint: 'Divisi',
            items: [
              const DropdownMenuItem(value: '', child: Text('Semua divisi')),
              for (final department in data.departments)
                DropdownMenuItem(value: department, child: Text(department)),
            ],
            onChanged: (value) => setState(() {
              _departmentFilter = value == null || value.isEmpty ? null : value;
              _page = 0;
            }),
          ),
        ),
        SizedBox(
          width: 155,
          child: _filterDropdown(
            value: _employmentFilter ?? '',
            hint: 'Status',
            items: const [
              DropdownMenuItem(value: '', child: Text('Semua status')),
              DropdownMenuItem(value: 'tetap', child: Text('Tetap')),
              DropdownMenuItem(value: 'kontrak', child: Text('Kontrak')),
              DropdownMenuItem(value: 'percobaan', child: Text('Percobaan')),
            ],
            onChanged: (value) => setState(() {
              _employmentFilter = value == null || value.isEmpty ? null : value;
              _page = 0;
            }),
          ),
        ),
      ],
    );
  }

  Widget _filterDropdown({
    required String value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
      ),
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _buildPagination(int pageCount) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Halaman sebelumnya',
            onPressed: _page == 0 ? null : () => setState(() => _page--),
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            '${_page + 1} / $pageCount',
            style: const TextStyle(
              color: _navy,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          IconButton(
            tooltip: 'Halaman berikutnya',
            onPressed: _page + 1 >= pageCount
                ? null
                : () => setState(() => _page++),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  bool get _hasFilters =>
      _searchController.text.isNotEmpty ||
      _departmentFilter != null ||
      _employmentFilter != null ||
      _joinDateFilter != null;

  static String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

class EmployeeManagementData {
  const EmployeeManagementData({
    required this.employees,
    required this.departments,
    required this.departmentOptions,
  });

  final List<EmployeeRecord> employees;
  final List<String> departments;
  final List<EmployeeAddOption> departmentOptions;

  int get permanentCount => employees
      .where((employee) => employee.employmentStatus == 'tetap')
      .length;
  int get contractCount => employees
      .where((employee) => employee.employmentStatus == 'kontrak')
      .length;
  int get probationCount => employees
      .where((employee) => employee.employmentStatus == 'percobaan')
      .length;
  int get maleCount =>
      employees.where((employee) => employee.gender == 'L').length;
  int get femaleCount =>
      employees.where((employee) => employee.gender == 'P').length;
  int get unspecifiedGenderCount =>
      employees.where((employee) => employee.gender == null).length;

  static Future<EmployeeManagementData> load() async {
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
      throw StateError('Halaman ini hanya dapat diakses superadmin.');
    }

    final employeeRows = await client
        .from('tbl_karyawan')
        .select(
          'id_karyawan,id_pengguna,id_departemen,nik,nama_lengkap,jabatan,'
          'tanggal_masuk,jenis_kelamin,status_kepegawaian,status',
        )
        .order('nama_lengkap', ascending: true);
    final userRows = await client
        .from('tbl_pengguna')
        .select('id_pengguna,email,status,role')
        .order('id_pengguna', ascending: true);
    final departmentRows = await client
        .from('tbl_departemen')
        .select('id_departemen,nama_departemen')
        .order('nama_departemen', ascending: true);

    final emailByUserId = <int, String>{};
    final accountStatusByUserId = <int, String>{};
    final roleByUserId = <int, String>{};
    for (final row in userRows) {
      final id = _intValue(row['id_pengguna']);
      final email = row['email']?.toString();
      final status = row['status']?.toString();
      final role = row['role']?.toString();
      if (id != null) {
        if (email != null) emailByUserId[id] = email;
        if (status != null) accountStatusByUserId[id] = status;
        if (role != null) roleByUserId[id] = role;
      }
    }

    final departmentById = <int, String>{};
    final departmentOptions = <EmployeeAddOption>[];
    for (final row in departmentRows) {
      final id = _intValue(row['id_departemen']);
      final name = row['nama_departemen']?.toString();
      if (id != null && name != null) {
        departmentById[id] = name;
        departmentOptions.add(EmployeeAddOption(id: id, name: name));
      }
    }

    final employees = employeeRows
        .map(
          (row) => EmployeeRecord.fromMap(
            row,
            email: emailByUserId[_intValue(row['id_pengguna'])],
            accountStatus:
                accountStatusByUserId[_intValue(row['id_pengguna'])] ?? '',
            role: roleByUserId[_intValue(row['id_pengguna'])] ?? 'karyawan',
            department: departmentById[_intValue(row['id_departemen'])],
          ),
        )
        .toList(growable: false);

    return EmployeeManagementData(
      employees: employees,
      departments: departmentById.values.toList(growable: false),
      departmentOptions: departmentOptions,
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }
}

class EmployeeRecord {
  const EmployeeRecord({
    required this.id,
    required this.userId,
    required this.nik,
    required this.name,
    required this.position,
    required this.department,
    required this.email,
    required this.role,
    required this.joinDate,
    required this.gender,
    required this.employmentStatus,
    required this.status,
    required this.accountStatus,
  });

  final int id;
  final int userId;
  final String nik;
  final String name;
  final String? position;
  final String? department;
  final String? email;
  final String role;
  final String? joinDate;
  final String? gender;
  final String employmentStatus;
  final String status;
  final String accountStatus;

  factory EmployeeRecord.fromMap(
    Map<String, dynamic> row, {
    required String? email,
    required String accountStatus,
    required String role,
    required String? department,
  }) {
    return EmployeeRecord(
      id: _intValue(row['id_karyawan']) ?? 0,
      userId: _intValue(row['id_pengguna']) ?? 0,
      nik: row['nik']?.toString() ?? '—',
      name: row['nama_lengkap']?.toString() ?? 'Tanpa nama',
      position: row['jabatan']?.toString(),
      department: department,
      email: email,
      role: role,
      joinDate: row['tanggal_masuk']?.toString(),
      gender: row['jenis_kelamin']?.toString(),
      employmentStatus: row['status_kepegawaian']?.toString() ?? '',
      status: row['status']?.toString() ?? '',
      accountStatus: accountStatus,
    );
  }

  String get employmentStatusLabel {
    return switch (employmentStatus) {
      'tetap' => 'Tetap',
      'kontrak' => 'Kontrak',
      'percobaan' => 'Percobaan',
      _ => employmentStatus,
    };
  }

  bool get isActive => status == 'aktif' && accountStatus == 'aktif';

  String get statusLabel => isActive ? 'Aktif' : 'Nonaktif';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }
}

class _CountItem {
  const _CountItem(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.title,
    required this.total,
    required this.items,
  });

  final String title;
  final int total;
  final List<_CountItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$total karyawan',
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final item in items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      item.label,
                      style: const TextStyle(
                        color: Color(0xFF334155),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    '${item.count}',
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({required this.employee, required this.onAction});

  final EmployeeRecord employee;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final activeColor = employee.isActive
        ? const Color(0xFF12883E)
        : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  employee.initials,
                  style: const TextStyle(
                    color: Color(0xFF1E40AF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${employee.position ?? 'Jabatan belum diisi'} · '
                      '${employee.department ?? 'Tanpa divisi'}',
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
              _Tag(
                label: employee.employmentStatusLabel,
                foreground: const Color(0xFF1E40AF),
                background: const Color(0xFFEFF6FF),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'NIK  ${employee.nik}',
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Role: ${_roleLabel(employee.role)}',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
          ),
          if (employee.email != null) ...[
            const SizedBox(height: 4),
            Text(
              employee.email!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Spacer(),
              _Tag(
                label: employee.statusLabel,
                foreground: activeColor,
                background: activeColor.withValues(alpha: 0.1),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<String>(
                tooltip: 'Action karyawan',
                onSelected: onAction,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'detail',
                    child: Row(
                      children: [
                        Icon(Icons.visibility_outlined, size: 18),
                        SizedBox(width: 9),
                        Text('Lihat Detail'),
                      ],
                    ),
                  ),
                  if (employee.role != 'super_admin') ...[
                    const PopupMenuItem(
                      value: 'manage_role',
                      child: Row(
                        children: [
                          Icon(Icons.manage_accounts_outlined, size: 18),
                          SizedBox(width: 9),
                          Text('Atur Role'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'change_password',
                      child: Row(
                        children: [
                          Icon(Icons.lock_reset_outlined, size: 18),
                          SizedBox(width: 9),
                          Text('Ubah Password'),
                        ],
                      ),
                    ),
                  ],
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'deactivate',
                    enabled: employee.isActive,
                    child: const Row(
                      children: [
                        Icon(
                          Icons.person_off_outlined,
                          size: 18,
                          color: Color(0xFFDC2626),
                        ),
                        SizedBox(width: 9),
                        Text(
                          'Nonaktifkan',
                          style: TextStyle(color: Color(0xFFDC2626)),
                        ),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Action',
                        style: TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.expand_more, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _roleLabel(String role) => switch (role) {
  'super_admin' => 'Super Admin',
  'hrd' => 'HRD',
  'supervisor' => 'Supervisor',
  'direktur' => 'Direktur',
  _ => 'Karyawan',
};

class _EmployeeRoleDialog extends StatefulWidget {
  const _EmployeeRoleDialog({
    required this.employeeName,
    required this.currentRole,
  });

  final String employeeName;
  final String currentRole;

  @override
  State<_EmployeeRoleDialog> createState() => _EmployeeRoleDialogState();
}

class _EmployeeRoleDialogState extends State<_EmployeeRoleDialog> {
  late String _role = widget.currentRole;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur role karyawan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.employeeName),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _role == 'super_admin' ? 'karyawan' : _role,
            decoration: const InputDecoration(labelText: 'Role'),
            items: [
              for (final role in EmployeeManagementActions.roles)
                DropdownMenuItem(value: role, child: Text(_roleLabel(role))),
            ],
            onChanged: (role) {
              if (role != null) setState(() => _role = role);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _role),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _EmployeePasswordDialog extends StatefulWidget {
  const _EmployeePasswordDialog({required this.employeeName});

  final String employeeName;

  @override
  State<_EmployeePasswordDialog> createState() =>
      _EmployeePasswordDialogState();
}

class _EmployeePasswordDialogState extends State<_EmployeePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isConfirmationVisible = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah password karyawan'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.employeeName),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              obscureText: !_isPasswordVisible,
              decoration: InputDecoration(
                labelText: 'Password baru',
                suffixIcon: IconButton(
                  tooltip: _isPasswordVisible
                      ? 'Sembunyikan password'
                      : 'Tampilkan password',
                  onPressed: () =>
                      setState(() => _isPasswordVisible = !_isPasswordVisible),
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.length < 8
                  ? 'Password minimal 8 karakter.'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _confirmationController,
              obscureText: !_isConfirmationVisible,
              decoration: InputDecoration(
                labelText: 'Konfirmasi password',
                suffixIcon: IconButton(
                  tooltip: _isConfirmationVisible
                      ? 'Sembunyikan password'
                      : 'Tampilkan password',
                  onPressed: () => setState(
                    () => _isConfirmationVisible = !_isConfirmationVisible,
                  ),
                  icon: Icon(
                    _isConfirmationVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (value) => value != _passwordController.text
                  ? 'Konfirmasi password tidak cocok.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _passwordController.text);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
