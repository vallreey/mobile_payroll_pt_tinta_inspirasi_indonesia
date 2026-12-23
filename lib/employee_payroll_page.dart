import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'employee_payroll_data.dart';

class EmployeePayrollPage extends StatefulWidget {
  const EmployeePayrollPage({
    required this.onBack,
    this.onLoadSlips,
    this.onLoadRequest,
    this.onSubmitRequest,
    super.key,
  });

  final VoidCallback onBack;
  final Future<List<EmployeePayrollSlip>> Function()? onLoadSlips;
  final Future<EmployeePayrollRequest?> Function()? onLoadRequest;
  final Future<EmployeePayrollRequest> Function({required String note})?
  onSubmitRequest;

  @override
  State<EmployeePayrollPage> createState() => _EmployeePayrollPageState();
}

class _EmployeePayrollPageState extends State<EmployeePayrollPage> {
  static const _ink = Color(0xFF172033);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _blue = Color(0xFF2563EB);

  late Future<List<EmployeePayrollSlip>> _slips;
  late Future<EmployeePayrollRequest?> _request;
  final _requestNoteController = TextEditingController();
  bool _isSubmittingRequest = false;

  @override
  void initState() {
    super.initState();
    _slips = _loadSlips();
    _request = _loadRequest();
  }

  @override
  void dispose() {
    _requestNoteController.dispose();
    super.dispose();
  }

  Future<List<EmployeePayrollSlip>> _loadSlips() {
    final loader = widget.onLoadSlips ?? EmployeePayrollData.load;
    final completer = Completer<List<EmployeePayrollSlip>>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.sync(loader).then(
        completer.complete,
        onError: (Object error, StackTrace stackTrace) {
          completer.completeError(error, stackTrace);
        },
      );
    });
    return completer.future;
  }

  Future<EmployeePayrollRequest?> _loadRequest() {
    final loader =
        widget.onLoadRequest ?? EmployeePayrollData.loadCurrentRequest;
    final completer = Completer<EmployeePayrollRequest?>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.sync(loader).then(
        completer.complete,
        onError: (Object error, StackTrace stackTrace) {
          completer.completeError(error, stackTrace);
        },
      );
    });
    return completer.future;
  }

  void _reload() {
    setState(() {
      _slips = _loadSlips();
      _request = _loadRequest();
    });
  }

  Future<void> _refresh() async {
    final slips = _loadSlips();
    final request = _loadRequest();
    setState(() {
      _slips = slips;
      _request = request;
    });
    await Future.wait([slips, request]);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: FutureBuilder<List<EmployeePayrollSlip>>(
            future: _slips,
            builder: (context, snapshot) {
              if (snapshot.hasError) return _buildError(snapshot.error!);
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _blue),
                );
              }
              return _buildSlips(snapshot.data!);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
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
                  'Slip Gaji',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Riwayat penggajian pribadi',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh, color: _ink),
            tooltip: 'Muat ulang slip gaji',
          ),
        ],
      ),
    );
  }

  Widget _buildSlips(List<EmployeePayrollSlip> slips) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildRequestPanel(),
          const SizedBox(height: 16),
          if (slips.isEmpty) ...[
            const SizedBox(height: 52),
            const Icon(Icons.receipt_long_outlined, color: _muted, size: 44),
            const SizedBox(height: 12),
            const Text(
              'Belum ada slip gaji',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Slip akan muncul setelah pengajuan disetujui dan diterbitkan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ] else
            for (var index = 0; index < slips.length; index++) ...[
              if (index > 0) const SizedBox(height: 12),
              _buildSlipCard(slips[index]),
            ],
        ],
      ),
    );
  }

  Widget _buildRequestPanel() {
    return FutureBuilder<EmployeePayrollRequest?>(
      future: _request,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _requestPanel(
            children: [
              const Text(
                'Status pengajuan tidak dapat dimuat.',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                snapshot.error.toString(),
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _request = _loadRequest();
                }),
                child: const Text('Coba lagi'),
              ),
            ],
          );
        }
        if (!snapshot.hasData &&
            snapshot.connectionState != ConnectionState.done) {
          return _requestPanel(
            children: const [
              LinearProgressIndicator(minHeight: 2),
              SizedBox(height: 10),
              Text('Memuat status pengajuan gaji...'),
            ],
          );
        }
        return _buildRequestCard(snapshot.data);
      },
    );
  }

  Widget _buildRequestCard(EmployeePayrollRequest? request) {
    final now = DateTime.now();
    final canSubmit = request == null || request.status == 'rejected';
    final statusMessage = switch (request?.status) {
      'pending' => 'Menunggu persetujuan superadmin.',
      'approved' => 'Disetujui. Slip akan muncul setelah diterbitkan.',
      'rejected' =>
        'Pengajuan ditolak.'
            '${request?.rejectionReason == null ? '' : ' ${request!.rejectionReason}'}',
      _ => 'Minta superadmin memproses gaji periode ini.',
    };

    return _requestPanel(
      children: [
        Row(
          children: [
            const Icon(Icons.request_quote_outlined, color: _blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pengajuan gaji ${_monthName(now.month)} ${now.year}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          statusMessage,
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        if (canSubmit) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _requestNoteController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Catatan untuk superadmin (opsional)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nominal gaji dihitung sistem berdasarkan data karyawan dan aturan payroll.',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSubmittingRequest ? null : _submitRequest,
              icon: _isSubmittingRequest
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(
                _isSubmittingRequest
                    ? 'Mengirim pengajuan...'
                    : request?.status == 'rejected'
                    ? 'Ajukan Kembali'
                    : 'Ajukan Penggajian',
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _requestPanel({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Future<void> _submitRequest() async {
    setState(() => _isSubmittingRequest = true);
    try {
      final submitter =
          widget.onSubmitRequest ?? EmployeePayrollData.submitCurrentRequest;
      await submitter(note: _requestNoteController.text.trim());
      if (!mounted) return;
      _requestNoteController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan gaji berhasil dikirim.')),
      );
      setState(() {
        _request = _loadRequest();
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengajukan gaji: ${error.message}')),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengajukan gaji: $error')));
    } finally {
      if (mounted) setState(() => _isSubmittingRequest = false);
    }
  }

  Widget _buildSlipCard(EmployeePayrollSlip slip) {
    final isPaid = slip.status == 'paid';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_monthName(slip.month)} ${slip.year}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isPaid ? 'Sudah Dibayar' : 'Disetujui',
                  style: TextStyle(
                    color: isPaid
                        ? const Color(0xFF166534)
                        : const Color(0xFF1D4ED8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _amountRow('Gaji Pokok', slip.baseSalary),
          _amountRow('Tunjangan', slip.allowances),
          _amountRow(
            'Potongan Absensi',
            slip.attendanceDeduction,
            isDeduction: true,
          ),
          _amountRow('PPh 21', slip.pph21, isDeduction: true),
          _amountRow('BPJS Ketenagakerjaan', slip.bpjsTk, isDeduction: true),
          _amountRow('BPJS Kesehatan', slip.bpjsKes, isDeduction: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: _border),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Gaji Bersih',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _formatCurrency(slip.netSalary),
                style: const TextStyle(
                  color: _blue,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (slip.paymentDate != null) ...[
            const SizedBox(height: 10),
            Text(
              'Tanggal dibayar: ${_formatDate(slip.paymentDate!)}',
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ],
          if (slip.slipSentAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Slip dikirim: ${_formatDate(slip.slipSentAt!)}',
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _amountRow(String label, num amount, {bool isDeduction = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          Text(
            '${isDeduction ? '- ' : ''}${_formatCurrency(amount)}',
            style: const TextStyle(color: _ink, fontSize: 12),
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
            const Icon(Icons.cloud_off_outlined, color: Colors.red, size: 40),
            const SizedBox(height: 12),
            const Text(
              'Slip gaji tidak dapat dimuat',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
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

  static String _formatCurrency(num value) {
    final digits = value.round().toString();
    final buffer = StringBuffer('Rp');
    for (var index = 0; index < digits.length; index++) {
      buffer.write(digits[index]);
      final remaining = digits.length - index - 1;
      if (remaining > 0 && remaining % 3 == 0) buffer.write('.');
    }
    return buffer.toString();
  }

  static String _formatDate(DateTime date) =>
      '${date.day} ${_monthName(date.month)} ${date.year}';
}
