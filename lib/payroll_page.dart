import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'payroll_data.dart';
import 'payroll_rules.dart';
import 'payroll_settings_page.dart';

class PayrollManagementPage extends StatefulWidget {
  const PayrollManagementPage({
    required this.onBack,
    this.onLoadPayroll,
    this.onSendSlip,
    this.onMarkPaid,
    this.onApproveRequest,
    this.onRejectRequest,
    super.key,
  });

  final VoidCallback onBack;
  final Future<PayrollData> Function({required DateTime month})? onLoadPayroll;
  final Future<DateTime> Function(int payrollId)? onSendSlip;
  final Future<DateTime> Function(int payrollId)? onMarkPaid;
  final Future<int> Function(int requestId)? onApproveRequest;
  final Future<void> Function(int requestId, {required String reason})?
  onRejectRequest;

  @override
  State<PayrollManagementPage> createState() => _PayrollManagementPageState();
}

class _PayrollManagementPageState extends State<PayrollManagementPage> {
  static const _blue = Color(0xFF2563EB);
  static const _ink = Color(0xFF172033);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  late Future<PayrollData> _payroll;
  final _searchController = TextEditingController();
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _filter = 'Semua';
  String _search = '';
  bool _showSettings = false;
  bool _submittingPayroll = false;
  int? _updatingPayrollId;

  @override
  void initState() {
    super.initState();
    _payroll = _loadPayroll();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _payroll = _loadPayroll();
    });
  }

  Future<PayrollData> _loadPayroll() {
    final loader = widget.onLoadPayroll ?? PayrollData.load;
    final completer = Completer<PayrollData>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.sync(() => loader(month: _selectedMonth)).then(
        completer.complete,
        onError: (Object error, StackTrace stackTrace) {
          completer.completeError(error, stackTrace);
        },
      );
    });
    return completer.future;
  }

  Future<void> _saveSettings(PayrollSettings settings) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    await client.from('tbl_pengaturan_aplikasi').upsert({
      'kunci': 'aturan_penggajian',
      'nilai': settings.toJson(),
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'kunci');
    if (!mounted) return;
    setState(() {
      _payroll = _loadPayroll();
    });
  }

  Future<void> _refresh() async {
    final future = _loadPayroll();
    setState(() => _payroll = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PayrollData>(
      future: _payroll,
      builder: (context, snapshot) {
        if (snapshot.hasData && _showSettings) {
          return PayrollSettingsPage(
            initialSettings: snapshot.data!.settings,
            onBack: () => setState(() => _showSettings = false),
            onSave: _saveSettings,
          );
        }
        return Column(
          children: [
            _buildHeader(settingsEnabled: snapshot.hasData),
            Expanded(
              child: snapshot.hasError
                  ? _buildError(snapshot.error!)
                  : !snapshot.hasData
                  ? const Center(child: CircularProgressIndicator(color: _blue))
                  : _buildContent(snapshot.data!),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader({required bool settingsEnabled}) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, color: _ink),
            tooltip: 'Kembali',
          ),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Penggajian',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Kelola data gaji karyawan',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh, color: _ink),
            tooltip: 'Muat ulang data',
          ),
          if (settingsEnabled)
            IconButton(
              onPressed: () => setState(() => _showSettings = true),
              icon: const Icon(Icons.tune, color: _ink),
              tooltip: 'Aturan penggajian',
            ),
        ],
      ),
    );
  }

  Widget _buildContent(PayrollData data) {
    final employees = _filteredEmployees(data.results);
    final month = _monthName(data.period.end.month);
    final unsavedPayrollCount = data.results
        .where(
          (result) =>
              result.employee.isActive &&
              result.employee.hasSalary &&
              !data.savedPayrolls.containsKey(result.employee.id),
        )
        .length;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _buildPeriodSelector(),
          const SizedBox(height: 12),
          _buildSummaryCards(data, month),
          const SizedBox(height: 16),
          _buildPayrollBanner(data),
          const SizedBox(height: 12),
          if (data.requests.isNotEmpty) ...[
            _buildRequests(data),
            const SizedBox(height: 16),
          ],
          FilledButton.icon(
            onPressed: unsavedPayrollCount > 0 && !_submittingPayroll
                ? () => _submitPayroll(data)
                : null,
            icon: _submittingPayroll
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_outlined),
            label: Text(
              _submittingPayroll
                  ? 'Mengajukan penggajian...'
                  : unsavedPayrollCount > 0
                  ? 'Ajukan payroll massal untuk $unsavedPayrollCount karyawan'
                  : 'Tidak ada payroll massal baru',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pengajuan payroll massal ini terpisah dari permintaan manual karyawan. '
            'Nominal dihitung dari gaji, aturan, absensi, dan cuti yang disetujui; '
            'hasilnya menunggu persetujuan di menu Persetujuan.',
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
          const SizedBox(height: 22),
          const Text(
            'Daftar Penggajian',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _buildSearchAndFilter(),
          const SizedBox(height: 10),
          if (employees.isEmpty)
            _buildEmptyState()
          else
            for (final result in employees) ...[
              _PayrollEmployeeTile(
                result: result,
                savedRecord: data.savedPayrolls[result.employee.id],
                onTap: () => _showPayrollDetail(result, data),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Future<void> _submitPayroll(PayrollData data) async {
    setState(() => _submittingPayroll = true);
    try {
      final savedCount = await PayrollData.savePayroll(data);
      if (!mounted) return;
      final message = savedCount == 0
          ? 'Tidak ada pengajuan baru. Data periode ini sudah tersimpan atau gaji karyawan belum diatur.'
          : '$savedCount pengajuan penggajian berhasil disimpan.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      _reload();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengajukan penggajian: ${error.message}'),
        ),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengajukan penggajian: $error')),
      );
    } finally {
      if (mounted) setState(() => _submittingPayroll = false);
    }
  }

  Future<void> _sendSavedSlip(PayrollSavedRecord record) async {
    await _performSavedPayrollAction(
      record: record,
      action: () =>
          widget.onSendSlip?.call(record.id) ??
          PayrollData.sendSlipNotification(record.id),
      successMessage: 'Slip gaji berhasil dikirim ke karyawan.',
    );
  }

  Future<void> _markSavedPayrollAsPaid(PayrollSavedRecord record) async {
    await _performSavedPayrollAction(
      record: record,
      action: () =>
          widget.onMarkPaid?.call(record.id) ??
          PayrollData.markAsPaid(record.id),
      successMessage: 'Penggajian berhasil ditandai sudah dibayar.',
    );
  }

  Future<void> _performSavedPayrollAction({
    required PayrollSavedRecord record,
    required Future<DateTime> Function() action,
    required String successMessage,
  }) async {
    setState(() => _updatingPayrollId = record.id);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
      _reload();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Aksi penggajian gagal: ${error.message}')),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Aksi penggajian gagal: $error')));
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Aksi penggajian gagal: $error')));
    } finally {
      if (mounted) setState(() => _updatingPayrollId = null);
    }
  }

  Widget _buildRequests(PayrollData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pengajuan Gaji Manual dari Karyawan (${data.requests.length})',
          style: const TextStyle(
            color: _ink,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        for (final request in data.requests) ...[
          _PayrollRequestCard(
            request: request,
            employeeName:
                data.employees
                    .where((employee) => employee.id == request.employeeId)
                    .firstOrNull
                    ?.name ??
                'Karyawan #${request.employeeId}',
            onApprove: () => _approveRequest(request),
            onReject: () => _rejectRequest(request),
            isProcessing: _updatingPayrollId == -request.id,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Future<void> _approveRequest(PayrollRequestRecord request) async {
    setState(() => _updatingPayrollId = -request.id);
    try {
      final payrollId =
          await widget.onApproveRequest?.call(request.id) ??
          await PayrollData.approveManualPayrollRequest(request.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pengajuan disetujui. Slip #$payrollId sudah dibuat; '
            'buka detail payroll untuk mengirimnya.',
          ),
        ),
      );
      setState(() => _selectedMonth = DateTime(request.year, request.month));
      _reload();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyetujui pengajuan: ${error.message}')),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyetujui pengajuan: $error')),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyetujui pengajuan: $error')),
      );
    } finally {
      if (mounted) setState(() => _updatingPayrollId = null);
    }
  }

  Future<void> _rejectRequest(PayrollRequestRecord request) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak pengajuan gaji?'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Alasan penolakan',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(dialogContext, value);
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || !mounted) return;

    setState(() => _updatingPayrollId = -request.id);
    try {
      final rejecter = widget.onRejectRequest;
      if (rejecter == null) {
        await PayrollData.rejectManualPayrollRequest(
          request.id,
          reason: reason,
        );
      } else {
        await rejecter(request.id, reason: reason);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pengajuan gaji ditolak.')));
      _reload();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menolak pengajuan: ${error.message}')),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menolak pengajuan: $error')),
      );
    } finally {
      if (mounted) setState(() => _updatingPayrollId = null);
    }
  }

  Widget _buildPeriodSelector() {
    final months = List.generate(
      12,
      (index) => DateTime(DateTime.now().year, DateTime.now().month - index),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _PayrollManagementPageState._border),
        borderRadius: BorderRadius.circular(11),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<DateTime>(
          value: _selectedMonth,
          isExpanded: true,
          icon: const Icon(Icons.calendar_month_outlined, color: _blue),
          items: months
              .map(
                (month) => DropdownMenuItem(
                  value: month,
                  child: Text(
                    '${_monthName(month.month)} ${month.year}',
                    style: const TextStyle(color: _ink, fontSize: 12),
                  ),
                ),
              )
              .toList(),
          onChanged: (month) {
            if (month == null) return;
            setState(() {
              _selectedMonth = month;
              _payroll = _loadPayroll();
            });
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCards(PayrollData data, String month) {
    final eligibleResults = data.results
        .where(
          (result) => result.employee.isActive && result.employee.hasSalary,
        )
        .toList(growable: false);
    final savedEligibleCount = eligibleResults
        .where((result) => data.savedPayrolls.containsKey(result.employee.id))
        .length;
    final payrollHelper = savedEligibleCount == 0
        ? 'Estimasi gaji bersih · $month'
        : savedEligibleCount == eligibleResults.length
        ? 'Slip tersimpan · $month'
        : 'Slip tersimpan + estimasi · $month';
    final cards = [
      _PayrollSummary(
        label: 'Total Penggajian',
        value: _formatCurrency(data.monthlyPayroll),
        helper: payrollHelper,
        icon: Icons.payments_outlined,
        color: _blue,
        background: const Color(0xFFEAF1FF),
      ),
      _PayrollSummary(
        label: 'Karyawan Aktif',
        value: '${data.activeEmployees.length} Orang',
        helper: '${data.employeesWithSalary} memiliki data gaji',
        icon: Icons.groups_outlined,
        color: const Color(0xFF16834A),
        background: const Color(0xFFE7F5EC),
      ),
      _PayrollSummary(
        label: 'Gaji Belum Diatur',
        value: '${data.employeesWithoutSalary} Orang',
        helper: 'Karyawan aktif',
        icon: Icons.warning_amber_rounded,
        color: const Color(0xFFD97706),
        background: const Color(0xFFFFF3DF),
      ),
      _PayrollSummary(
        label: 'Total Potongan',
        value: _formatCurrency(data.totalDeductions),
        helper: 'Periode terpilih',
        icon: Icons.remove_circle_outline,
        color: const Color(0xFFB42318),
        background: const Color(0xFFFEECEB),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth * 0.45 < 184
            ? 184.0
            : constraints.maxWidth * 0.45;
        return SizedBox(
          height: 145,
          child: ListView.separated(
            key: const PageStorageKey<String>('payroll-summary-cards'),
            primary: false,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            scrollDirection: Axis.horizontal,
            itemCount: cards.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) =>
                _PayrollSummaryCard(summary: cards[index], width: cardWidth),
          ),
        );
      },
    );
  }

  Widget _buildPayrollBanner(PayrollData data) {
    final hasUnsavedPayroll = data.results.any(
      (result) =>
          result.employee.isActive &&
          result.employee.hasSalary &&
          result.savedRecord == null,
    );
    final hasSavedPayroll = data.results.any(
      (result) => result.savedRecord != null,
    );
    final payrollLabel = hasUnsavedPayroll
        ? hasSavedPayroll
              ? 'SLIP TERSIMPAN + ESTIMASI'
              : 'ESTIMASI GAJI BERSIH'
        : hasSavedPayroll
        ? 'TOTAL SLIP TERSIMPAN'
        : 'BELUM ADA GAJI DIHITUNG';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: 0,
            top: 0,
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: Color(0x557DB2FF),
              size: 74,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ringkasan Gaji Bulanan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Periode ${_dateLabel(data.period.start)} – '
                '${_dateLabel(data.period.end)}',
                style: const TextStyle(color: Color(0xFFDCE8FF), fontSize: 12),
              ),
              const SizedBox(height: 18),
              Text(
                payrollLabel,
                style: const TextStyle(
                  color: Color(0xFFDCE8FF),
                  fontSize: 9,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatCurrency(data.monthlyPayroll),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _search = value.trim()),
            decoration: InputDecoration(
              hintText: 'Cari nama atau jabatan...',
              hintStyle: const TextStyle(color: _muted, fontSize: 12),
              prefixIcon: const Icon(Icons.search, size: 19, color: _muted),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                      icon: const Icon(Icons.close, size: 18),
                    ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: _border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: _blue),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          tooltip: 'Filter karyawan',
          initialValue: _filter,
          onSelected: (value) => setState(() => _filter = value),
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'Semua', child: Text('Semua karyawan')),
            PopupMenuItem(value: 'Aktif', child: Text('Karyawan aktif')),
            PopupMenuItem(value: 'Nonaktif', child: Text('Karyawan nonaktif')),
            PopupMenuItem(
              value: 'Gaji belum diatur',
              child: Text('Gaji belum diatur'),
            ),
          ],
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: _PayrollManagementPageState._border),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                const Icon(Icons.filter_list, size: 19, color: _ink),
                const SizedBox(width: 5),
                Text(
                  _filter == 'Semua' ? 'Filter' : _filter,
                  style: const TextStyle(color: _ink, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<PayrollResult> _filteredEmployees(List<PayrollResult> results) {
    final query = _search.toLowerCase();
    return results
        .where((result) {
          final employee = result.employee;
          final matchesSearch =
              query.isEmpty ||
              employee.name.toLowerCase().contains(query) ||
              (employee.position?.toLowerCase().contains(query) ?? false);
          final matchesFilter = switch (_filter) {
            'Aktif' => employee.isActive,
            'Nonaktif' => !employee.isActive,
            'Gaji belum diatur' => employee.isActive && !employee.hasSalary,
            _ => true,
          };
          return matchesSearch && matchesFilter;
        })
        .toList(growable: false);
  }

  void _showPayrollDetail(PayrollResult result, PayrollData data) {
    final employee = result.employee;
    final savedRecord = result.savedRecord;
    if (savedRecord != null) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(employee.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Data slip tersimpan · ${_monthName(data.period.end.month)} ${data.period.end.year}',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 12),
              _detailLine('Gaji pokok', savedRecord.baseSalary),
              _detailLine('Tunjangan', savedRecord.allowances),
              _detailLine('Potongan absensi', savedRecord.attendanceDeductions),
              if (savedRecord.pph21 != 0)
                _detailLine('PPh 21', savedRecord.pph21),
              if (savedRecord.bpjsTk != 0)
                _detailLine('BPJS Ketenagakerjaan', savedRecord.bpjsTk),
              if (savedRecord.bpjsKes != 0)
                _detailLine('BPJS Kesehatan', savedRecord.bpjsKes),
              const Divider(height: 20),
              _detailLine('Total potongan', savedRecord.totalDeductions),
              _detailLine(
                'Gaji bersih',
                savedRecord.netSalary,
                emphasized: true,
              ),
              const SizedBox(height: 10),
              Text(
                'Status: ${_payrollStatusLabel(savedRecord.status)}',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              if (savedRecord.paymentDate != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Dibayar: ${_dateLabel(savedRecord.paymentDate!)}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                savedRecord.slipSentAt == null
                    ? 'Slip belum dikirim'
                    : 'Slip dikirim: ${_dateLabel(savedRecord.slipSentAt!)}',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
          actions: [
            if ((savedRecord.status == 'approved' ||
                    savedRecord.status == 'paid') &&
                savedRecord.slipSentAt == null)
              TextButton.icon(
                onPressed: _updatingPayrollId == savedRecord.id
                    ? null
                    : () {
                        Navigator.pop(dialogContext);
                        _sendSavedSlip(savedRecord);
                      },
                icon: const Icon(Icons.send_outlined),
                label: const Text('Kirim Slip'),
              ),
            if (savedRecord.status == 'approved')
              FilledButton.tonal(
                onPressed: _updatingPayrollId == savedRecord.id
                    ? null
                    : () {
                        Navigator.pop(dialogContext);
                        _markSavedPayrollAsPaid(savedRecord);
                      },
                child: const Text('Tandai Dibayar'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(employee.name),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${_dateLabel(data.period.start)} – ${_dateLabel(data.period.end)}',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 12),
              _detailLine('Gaji pokok', employee.baseSalary ?? 0),
              _detailLine(
                'Uang makan (${data.period.weekdays} hari kerja)',
                result.mealAllowance,
              ),
              _detailLine('Potongan ketidakhadiran', result.absenceDeduction),
              _detailLine('Potongan uang makan', result.mealDeductions),
              for (final item in result.earningComponents)
                _detailLine(item.name, item.amount),
              for (final item in result.deductionComponents)
                _detailLine('Potongan · ${item.name}', item.amount),
              const Divider(height: 20),
              _detailLine('Total potongan', result.totalDeductions),
              _detailLine('Gaji bersih', result.net, emphasized: true),
              const SizedBox(height: 12),
              Text(
                'Absensi: telat ${result.lateDays}, absen tidak lengkap '
                '${result.missingPunchDays}, setengah hari '
                '${result.halfDayDays}, tidak hadir ${result.absenceDays}, '
                'cuti disetujui ${result.approvedLeaveDays}.',
                style: const TextStyle(color: _muted, fontSize: 10),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _detailLine(String label, num amount, {bool emphasized = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: _ink,
                fontSize: emphasized ? 13 : 11,
                fontWeight: emphasized ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            _formatCurrency(amount),
            style: TextStyle(
              color: _ink,
              fontSize: emphasized ? 13 : 11,
              fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off, color: _muted, size: 34),
          SizedBox(height: 8),
          Text(
            'Data penggajian tidak ditemukan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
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
            const Icon(Icons.cloud_off_outlined, color: Color(0xFFD13B3B)),
            const SizedBox(height: 10),
            const Text(
              'Data penggajian tidak dapat dimuat',
              textAlign: TextAlign.center,
              style: TextStyle(color: _ink, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
            const SizedBox(height: 14),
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

  static String _formatCurrency(num value) {
    final digits = value.round().toString();
    final grouped = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write('.');
      }
      grouped.write(digits[index]);
    }
    return 'Rp$grouped';
  }

  static String _monthName(int month) => const [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ][month - 1];

  static String _payrollStatusLabel(String status) => switch (status) {
    'draft' => 'Draft',
    'pending_approval' => 'Menunggu persetujuan',
    'approved' => 'Disetujui',
    'rejected' => 'Ditolak',
    'paid' => 'Dibayar',
    _ => status,
  };

  static String _dateLabel(DateTime date) =>
      '${date.day} ${_monthName(date.month)} ${date.year}';
}

class _PayrollSummary {
  const _PayrollSummary({
    required this.label,
    required this.value,
    required this.helper,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String label;
  final String value;
  final String helper;
  final IconData icon;
  final Color color;
  final Color background;
}

class _PayrollSummaryCard extends StatelessWidget {
  const _PayrollSummaryCard({required this.summary, required this.width});

  final _PayrollSummary summary;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _PayrollManagementPageState._border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: summary.background,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(summary.icon, color: summary.color, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  summary.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _PayrollManagementPageState._muted,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            summary.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _PayrollManagementPageState._ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            summary.helper,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _PayrollManagementPageState._muted,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayrollRequestCard extends StatelessWidget {
  const _PayrollRequestCard({
    required this.request,
    required this.employeeName,
    required this.onApprove,
    required this.onReject,
    required this.isProcessing,
  });

  final PayrollRequestRecord request;
  final String employeeName;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _PayrollManagementPageState._border),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.request_quote_outlined,
                color: Color(0xFF7E22CE),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  employeeName,
                  style: const TextStyle(
                    color: _PayrollManagementPageState._ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${_PayrollManagementPageState._monthName(request.month)} '
                '${request.year}',
                style: const TextStyle(
                  color: _PayrollManagementPageState._muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Diajukan ${_PayrollManagementPageState._dateLabel(request.submittedAt)}',
            style: const TextStyle(
              color: _PayrollManagementPageState._muted,
              fontSize: 10,
            ),
          ),
          if (request.note?.isNotEmpty ?? false) ...[
            const SizedBox(height: 8),
            Text(
              request.note!,
              style: const TextStyle(
                color: _PayrollManagementPageState._ink,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isProcessing ? null : onReject,
                  child: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: isProcessing ? null : onApprove,
                  child: Text(
                    isProcessing ? 'Memproses...' : 'Setujui & Buat Slip',
                    textAlign: TextAlign.center,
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

class _PayrollEmployeeTile extends StatelessWidget {
  const _PayrollEmployeeTile({
    required this.result,
    required this.savedRecord,
    required this.onTap,
  });

  final PayrollResult result;
  final PayrollSavedRecord? savedRecord;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final employee = result.employee;
    final initials = employee.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    final statusLabel = !employee.isActive
        ? 'Nonaktif'
        : employee.hasSalary
        ? 'Aktif'
        : 'Gaji belum diatur';
    final statusColor = !employee.isActive
        ? const Color(0xFF64748B)
        : employee.hasSalary
        ? const Color(0xFF16834A)
        : const Color(0xFFD97706);
    final subtitle = [
      if (employee.position?.isNotEmpty ?? false) employee.position!,
      if (employee.department?.isNotEmpty ?? false) employee.department!,
    ].join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _PayrollManagementPageState._border),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  initials.isEmpty ? '?' : initials,
                  style: const TextStyle(
                    color: _PayrollManagementPageState._blue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _PayrollManagementPageState._ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle.isEmpty ? 'Jabatan belum diatur' : subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _PayrollManagementPageState._muted,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      savedRecord != null
                          ? 'Tersimpan ${_formatCurrency(savedRecord!.netSalary)}'
                          : employee.hasSalary
                          ? 'Estimasi ${_formatCurrency(result.net)}'
                          : 'Gaji pokok belum diatur',
                      style: const TextStyle(
                        color: _PayrollManagementPageState._ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (savedRecord != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _PayrollManagementPageState._payrollStatusLabel(
                          savedRecord!.status,
                        ),
                        style: const TextStyle(
                          color: _PayrollManagementPageState._blue,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatCurrency(num value) {
    final digits = value.round().toString();
    final grouped = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write('.');
      }
      grouped.write(digits[index]);
    }
    return 'Rp$grouped';
  }
}
