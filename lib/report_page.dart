import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'attendance_report_export.dart';

class AttendanceReportPage extends StatefulWidget {
  const AttendanceReportPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  State<AttendanceReportPage> createState() => _AttendanceReportPageState();
}

class _AttendanceReportPageState extends State<AttendanceReportPage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  late Future<_AttendanceReportData> _report;
  final _searchController = TextEditingController();
  int _selectedYear = DateTime.now().year;
  int? _selectedMonth = DateTime.now().month;
  DateTime? _selectedDate;
  int? _selectedDepartmentId;
  String _selectedStatus = 'Semua';
  String _search = '';
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _report = _AttendanceReportData.load(year: _selectedYear);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() => _report = _AttendanceReportData.load(year: _selectedYear));
  }

  Future<void> _refresh() async {
    final report = _AttendanceReportData.load(year: _selectedYear);
    setState(() => _report = report);
    await report;
  }

  List<_ReportAttendance> _matchingRecords(
    _AttendanceReportData data, {
    bool includeStatus = true,
    bool includeSearch = true,
  }) {
    return data.records
        .where((record) {
          final date = DateTime.tryParse(record.date);
          if (date == null || date.year != _selectedYear) return false;
          if (_selectedMonth != null && date.month != _selectedMonth) {
            return false;
          }
          if (_selectedDate != null &&
              (date.year != _selectedDate!.year ||
                  date.month != _selectedDate!.month ||
                  date.day != _selectedDate!.day)) {
            return false;
          }
          if (_selectedDepartmentId != null &&
              record.departmentId != _selectedDepartmentId) {
            return false;
          }
          if (includeStatus &&
              _selectedStatus != 'Semua' &&
              record.statusLabel != _selectedStatus) {
            return false;
          }
          if (includeSearch &&
              _search.isNotEmpty &&
              !record.employeeName.toLowerCase().contains(
                _search.toLowerCase(),
              )) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate:
          _selectedDate ?? DateTime(_selectedYear, _selectedMonth ?? 1),
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedDate = selected;
      _selectedYear = selected.year;
      _selectedMonth = selected.month;
      _report = _AttendanceReportData.load(year: _selectedYear);
    });
  }

  void _clearFilters() {
    final now = DateTime.now();
    setState(() {
      _searchController.clear();
      _search = '';
      _selectedYear = now.year;
      _selectedMonth = now.month;
      _selectedDate = null;
      _selectedDepartmentId = null;
      _selectedStatus = 'Semua';
      _report = _AttendanceReportData.load(year: _selectedYear);
    });
  }

  Future<void> _exportPdf(
    _AttendanceReportData data,
    List<_ReportAttendance> records,
  ) async {
    await _exportFile(() async {
      final document = pw.Document();
      final period = _periodLabel();
      document.addPage(
        pw.MultiPage(
          build: (context) => [
            pw.Text(
              'Laporan Absensi',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Periode: $period'),
            pw.Text('Divisi: ${_departmentLabel(data)}'),
            pw.Text('Status: $_selectedStatus'),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headers: const [
                'Tanggal',
                'Nama Karyawan',
                'Divisi',
                'Check-in',
                'Check-out',
                'Status',
              ],
              data: records
                  .map(
                    (record) => [
                      record.date,
                      record.employeeName,
                      record.departmentName,
                      record.checkIn ?? '-',
                      record.checkOut ?? '-',
                      record.statusLabel,
                    ],
                  )
                  .toList(growable: false),
            ),
          ],
        ),
      );
      final bytes = await document.save();
      await _share(
        bytes,
        fileName: 'laporan_absensi_$_selectedYear.pdf',
        mimeType: 'application/pdf',
      );
    });
  }

  Future<void> _exportExcel(
    _AttendanceReportData data,
    List<_ReportAttendance> records,
  ) async {
    await _exportFile(() async {
      final rows = <List<String>>[
        ['Laporan Absensi'],
        ['Periode', _periodLabel()],
        ['Divisi', _departmentLabel(data)],
        ['Status', _selectedStatus],
        [],
        [
          'Tanggal',
          'Nama Karyawan',
          'Divisi',
          'Check-in',
          'Check-out',
          'Status',
        ],
        for (final record in records)
          [
            record.date,
            record.employeeName,
            record.departmentName,
            record.checkIn ?? '-',
            record.checkOut ?? '-',
            record.statusLabel,
          ],
      ];
      final bytes = AttendanceReportExport.buildExcel(rows);
      await _share(
        bytes,
        fileName: 'laporan_absensi_$_selectedYear.xlsx',
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    });
  }

  Future<void> _exportFile(Future<void> Function() export) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      await export();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor laporan: $error')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _share(
    List<int> bytes, {
    required String fileName,
    required String mimeType,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(bytes),
            name: fileName,
            mimeType: mimeType,
          ),
        ],
        subject: 'Laporan Absensi',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: _border)),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Kembali',
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back, color: _navy),
              ),
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Laporan',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Rekap absensi karyawan',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang laporan',
                onPressed: _reload,
                icon: const Icon(Icons.refresh, color: _navy),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<_AttendanceReportData>(
            future: _report,
            builder: (context, snapshot) {
              if (snapshot.hasError) return _buildError(snapshot.error!);
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _blue),
                );
              }
              return _buildContent(snapshot.data!);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: _muted, size: 40),
            const SizedBox(height: 12),
            const Text(
              'Laporan tidak dapat dimuat',
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(_AttendanceReportData data) {
    final records = _matchingRecords(data);
    final summaryRecords = _matchingRecords(
      data,
      includeStatus: false,
      includeSearch: false,
    );
    final presentCount = summaryRecords
        .where((record) => record.statusLabel == 'Hadir')
        .length;
    final lateCount = summaryRecords
        .where((record) => record.statusLabel == 'Terlambat')
        .length;
    final absentCount = summaryRecords
        .where((record) => record.statusLabel == 'Tidak hadir')
        .length;
    final hasFilters =
        _selectedYear != DateTime.now().year ||
        _selectedMonth != DateTime.now().month ||
        _selectedDate != null ||
        _selectedDepartmentId != null ||
        _selectedStatus != 'Semua' ||
        _search.isNotEmpty;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_month_outlined,
                    color: _blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Periode laporan',
                        style: TextStyle(color: _muted, fontSize: 11),
                      ),
                      Text(
                        _periodLabel(),
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${records.length} data',
                  style: const TextStyle(color: _blue, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ReportMetric(
                  label: 'Hadir',
                  value: presentCount,
                  icon: Icons.check_circle_outline,
                  color: const Color(0xFF12883E),
                  background: const Color(0xFFDCFCE7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetric(
                  label: 'Terlambat',
                  value: lateCount,
                  icon: Icons.schedule,
                  color: const Color(0xFFA56A07),
                  background: const Color(0xFFFEF3C7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetric(
                  label: 'Tidak hadir',
                  value: absentCount,
                  icon: Icons.person_off_outlined,
                  color: const Color(0xFFD13B3B),
                  background: const Color(0xFFFEE2E2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Detail Absensi',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _search = value.trim()),
            decoration: InputDecoration(
              hintText: 'Cari nama karyawan...',
              hintStyle: const TextStyle(color: _muted, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: _muted, size: 19),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                      icon: const Icon(Icons.close, size: 18),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: _border),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _selectDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text(
              _selectedDate == null
                  ? _periodLabel()
                  : _dateLabel(_selectedDate!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              side: const BorderSide(color: _border),
              foregroundColor: _navy,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _filterDropdown<int>(
                  value: _selectedDepartmentId ?? 0,
                  hint: 'Divisi',
                  items: [
                    const DropdownMenuItem(
                      value: 0,
                      child: Text('Semua divisi'),
                    ),
                    for (final department in data.departments)
                      DropdownMenuItem(
                        value: department.id,
                        child: Text(
                          department.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(
                    () => _selectedDepartmentId = value == null || value == 0
                        ? null
                        : value,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterDropdown<String>(
                  value: _selectedStatus,
                  hint: 'Status',
                  items: const [
                    DropdownMenuItem(
                      value: 'Semua',
                      child: Text('Semua status'),
                    ),
                    DropdownMenuItem(value: 'Hadir', child: Text('Hadir')),
                    DropdownMenuItem(
                      value: 'Terlambat',
                      child: Text('Terlambat'),
                    ),
                    DropdownMenuItem(
                      value: 'Tidak hadir',
                      child: Text('Tidak hadir'),
                    ),
                    DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedStatus = value ?? 'Semua'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${records.length} data ditemukan',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ),
              if (hasFilters)
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Reset filter'),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isExporting
                      ? null
                      : () => _exportExcel(data, records),
                  icon: const Icon(Icons.table_view, size: 18),
                  label: const Text('Export Excel'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF12883E),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isExporting
                      ? null
                      : () => _exportPdf(data, records),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Export PDF'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD13B3B),
                  ),
                ),
              ),
            ],
          ),
          if (_isExporting) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 12),
          if (records.isEmpty)
            _buildEmptyState()
          else
            for (final record in records) ...[
              _AttendanceReportTile(record: record),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _filterDropdown<T>({
    required T value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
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

  String _periodLabel() {
    if (_selectedDate != null) return _dateLabel(_selectedDate!);
    if (_selectedMonth != null) {
      return '${_monthName(_selectedMonth!)} $_selectedYear';
    }
    return 'Tahun $_selectedYear';
  }

  String _departmentLabel(_AttendanceReportData data) {
    if (_selectedDepartmentId == null) return 'Semua divisi';
    for (final department in data.departments) {
      if (department.id == _selectedDepartmentId) return department.name;
    }
    return 'Divisi';
  }

  static String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-${date.year}';

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(Icons.event_note_outlined, color: Color(0xFF94A3B8), size: 36),
          SizedBox(height: 10),
          Text(
            'Tidak ada data absensi untuk filter ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  static String _monthName(int month) => switch (month) {
    1 => 'Januari',
    2 => 'Februari',
    3 => 'Maret',
    4 => 'April',
    5 => 'Mei',
    6 => 'Juni',
    7 => 'Juli',
    8 => 'Agustus',
    9 => 'September',
    10 => 'Oktober',
    11 => 'November',
    12 => 'Desember',
    _ => '',
  };
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _AttendanceReportPageState._border),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _AttendanceReportPageState._muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceReportTile extends StatelessWidget {
  const _AttendanceReportTile({required this.record});

  final _ReportAttendance record;

  static const _border = _AttendanceReportPageState._border;
  static const _navy = _AttendanceReportPageState._navy;
  static const _muted = _AttendanceReportPageState._muted;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (record.statusLabel) {
      'Hadir' => const Color(0xFF12883E),
      'Terlambat' => const Color(0xFFA56A07),
      _ => const Color(0xFFD13B3B),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.employeeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      record.departmentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  record.statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: _muted,
              ),
              const SizedBox(width: 5),
              Text(
                record.date,
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              const Spacer(),
              const Icon(Icons.login, size: 14, color: _muted),
              const SizedBox(width: 4),
              Text(
                record.checkIn ?? '—',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.logout, size: 14, color: _muted),
              const SizedBox(width: 4),
              Text(
                record.checkOut ?? '—',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttendanceReportData {
  const _AttendanceReportData({
    required this.year,
    required this.isSuperAdmin,
    required this.departments,
    required this.records,
  });

  final int year;
  final bool isSuperAdmin;
  final List<_ReportDepartment> departments;
  final List<_ReportAttendance> records;

  static Future<_AttendanceReportData> load({required int year}) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final account = await client
        .from('tbl_pengguna')
        .select('id_pengguna,role,status,status_persetujuan')
        .eq('auth_id', user.id)
        .maybeSingle();
    if (account == null) {
      throw StateError('Profil akun Supabase tidak ditemukan di tbl_pengguna.');
    }
    if (account['status'] != 'aktif' ||
        account['status_persetujuan'] != 'approved') {
      throw StateError('Akun belum aktif atau belum disetujui.');
    }

    final userId = _intValue(account['id_pengguna']);
    if (userId == null) {
      throw StateError('ID pengguna tidak valid pada tbl_pengguna.');
    }

    final isSuperAdmin = account['role'] == 'super_admin';
    final List<Map<String, dynamic>> employees;
    if (isSuperAdmin) {
      employees = await client
          .from('tbl_karyawan')
          .select('id_karyawan,nama_lengkap,id_departemen,status');
    } else {
      final employee = await client
          .from('tbl_karyawan')
          .select('id_karyawan,id_pengguna,nama_lengkap,id_departemen,status')
          .eq('id_pengguna', userId)
          .maybeSingle();
      if (employee == null || employee['status'] != 'aktif') {
        throw StateError('Data karyawan aktif untuk akun ini tidak ditemukan.');
      }
      employees = [employee];
    }

    final employeeNames = <int, String>{};
    final employeeDepartments = <int, int?>{};
    final departmentIds = <int>{};
    for (final employee in employees) {
      final id = _intValue(employee['id_karyawan']);
      final name = employee['nama_lengkap']?.toString();
      final departmentId = _intValue(employee['id_departemen']);
      if (id != null && name != null) {
        employeeNames[id] = name;
        employeeDepartments[id] = departmentId;
      }
      if (departmentId != null) departmentIds.add(departmentId);
    }

    final employeeIds = employeeNames.keys.toList(growable: false);
    final departmentRows = departmentIds.isEmpty
        ? const <Map<String, dynamic>>[]
        : await client
              .from('tbl_departemen')
              .select('id_departemen,nama_departemen')
              .inFilter('id_departemen', departmentIds.toList());
    final departmentNames = <int, String>{};
    for (final department in departmentRows) {
      final id = _intValue(department['id_departemen']);
      final name = department['nama_departemen']?.toString();
      if (id != null && name != null) departmentNames[id] = name;
    }
    final departments =
        departmentNames.entries
            .map((entry) => _ReportDepartment(id: entry.key, name: entry.value))
            .toList(growable: false)
          ..sort((a, b) => a.name.compareTo(b.name));

    final List<Map<String, dynamic>> attendanceRows;
    if (employeeIds.isEmpty) {
      attendanceRows = const [];
    } else {
      var query = client
          .from('tbl_absensi')
          .select(
            'id_karyawan,tanggal,jam_masuk,jam_keluar,status,status_persetujuan',
          )
          .inFilter('id_karyawan', employeeIds)
          .gte('tanggal', _dateKey(DateTime(year)))
          .lte('tanggal', _dateKey(DateTime(year, 12, 31)));
      attendanceRows = await query
          .order('tanggal', ascending: false)
          .order('jam_masuk', ascending: false);
    }

    final records = attendanceRows
        .where(
          (row) =>
              row['status_persetujuan']?.toString().toLowerCase() != 'rejected',
        )
        .map(
          (row) => _ReportAttendance(
            departmentId:
                employeeDepartments[_intValue(row['id_karyawan']) ?? -1],
            departmentName:
                departmentNames[employeeDepartments[_intValue(
                      row['id_karyawan'],
                    ) ??
                    -1]] ??
                'Tidak ada divisi',
            employeeName:
                employeeNames[_intValue(row['id_karyawan'])] ?? 'Karyawan',
            date: row['tanggal']?.toString() ?? '—',
            checkIn: _formatTime(row['jam_masuk']?.toString()),
            checkOut: _formatTime(row['jam_keluar']?.toString()),
            statusLabel: _statusLabel(row['status']?.toString()),
          ),
        )
        .toList(growable: false);

    return _AttendanceReportData(
      year: year,
      isSuperAdmin: isSuperAdmin,
      departments: departments,
      records: records,
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String? _formatTime(String? value) {
    if (value == null || value.isEmpty) return null;
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  static String _statusLabel(String? status) => switch (status) {
    'hadir' => 'Hadir',
    'terlambat' => 'Terlambat',
    'alpha' => 'Tidak hadir',
    _ => 'Lainnya',
  };
}

class _ReportAttendance {
  const _ReportAttendance({
    required this.departmentId,
    required this.departmentName,
    required this.employeeName,
    required this.date,
    required this.checkIn,
    required this.checkOut,
    required this.statusLabel,
  });

  final int? departmentId;
  final String departmentName;
  final String employeeName;
  final String date;
  final String? checkIn;
  final String? checkOut;
  final String statusLabel;
}

class _ReportDepartment {
  const _ReportDepartment({required this.id, required this.name});

  final int id;
  final String name;
}
