import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';
import '../core/format.dart';
import '../services/payroll_service.dart';
import 'request_wizard_screen.dart';

class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _records = [];
  String _status = 'Semua';
  String? _userId;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final records = await PayrollService.getPayrollRecords();
      if (!mounted) return;
      setState(() {
        _records = records;
        _userId = PayrollService.currentUser?.id;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _visibleRecords {
    final query = _search.text.trim().toLowerCase();
    return _records.where((record) {
      final status = record['status'] as String? ?? 'processing';
      final matchesStatus =
          _status == 'Semua' ||
          (_status == 'Diproses' && status == 'processing') ||
          (_status == 'Dibayar' && status == 'paid');
      final profile = record['profiles'];
      final name = profile is Map ? profile['full_name'] ?? '' : '';
      final searchable =
          '$name ${record['period_start'] ?? ''} ${record['period_end'] ?? ''}'
              .toLowerCase();
      return matchesStatus && (query.isEmpty || searchable.contains(query));
    }).toList();
  }

  Map<String, dynamic>? get _myLatestRecord {
    for (final record in _records) {
      if (record['employee_id'] == _userId) return record;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleRecords;
    final totalPayroll = _records.fold<num>(
      0,
      (total, row) => total + ((row['net_salary'] as num?) ?? 0),
    );
    final myRecord = _myLatestRecord;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                const Icon(Icons.menu_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Penggajian',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Kelola data gaji karyawan',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 118,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _SummaryCard(
                    title: 'Total Payroll',
                    value: rupiah(totalPayroll),
                    icon: Icons.payments_outlined,
                    color: AppColors.link,
                  ),
                  const SizedBox(width: 10),
                  _SummaryCard(
                    title: 'Karyawan',
                    value:
                        '${_records.map((e) => e['employee_id']).toSet().length}',
                    icon: Icons.groups_2_outlined,
                    color: const Color(0xFF2FA84F),
                  ),
                  const SizedBox(width: 10),
                  _SummaryCard(
                    title: 'Diproses',
                    value:
                        '${_records.where((e) => e['status'] == 'processing').length}',
                    icon: Icons.pending_actions_outlined,
                    color: const Color(0xFFF08A3C),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _MySalaryCard(
              record: myRecord,
              onWithdraw: () async {
                final submitted = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) =>
                        const RequestWizardScreen(initialType: 'Ambil Gaji'),
                  ),
                );
                if (submitted == true) {
                  _showMessage('Pengajuan pencairan gaji berhasil dikirim.');
                }
              },
            ),
            const SizedBox(height: 18),
            Text(
              'Daftar Penggajian',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama atau periode...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Hapus pencarian',
                  onPressed: () {
                    _search.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.blueGrey.shade100),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final status in ['Semua', 'Diproses', 'Dibayar'])
                  ChoiceChip(
                    label: Text(status),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                    selectedColor: AppColors.cyan.withValues(alpha: 0.18),
                  ),
              ],
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _ErrorPanel(message: _error!, onRetry: _load)
            else if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada data penggajian untuk ditampilkan.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final record in visible)
                _PayrollRecordCard(
                  record: record,
                  onTap: () => _showDetails(record),
                ),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _showDetails(Map<String, dynamic> record) {
    final profile = record['profiles'];
    final name = profile is Map ? profile['full_name'] as String? : null;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Rincian Penggajian',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              _DetailLine('Karyawan', name ?? 'Saya'),
              _DetailLine(
                'Periode',
                '${record['period_start']} - ${record['period_end']}',
              ),
              _DetailLine('Gaji Pokok', rupiah(record['base_salary'] as num)),
              _DetailLine('Tunjangan', rupiah(record['allowances'] as num)),
              _DetailLine('Potongan', rupiah(record['deductions'] as num)),
              _DetailLine(
                'Gaji Bersih',
                rupiah(record['net_salary'] as num),
                emphasize: true,
              ),
              _DetailLine(
                'Status',
                record['status'] == 'paid' ? 'Dibayar' : 'Diproses',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: color),
        Text(title, style: GoogleFonts.poppins(fontSize: 10)),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _MySalaryCard extends StatelessWidget {
  final Map<String, dynamic>? record;
  final VoidCallback onWithdraw;

  const _MySalaryCard({required this.record, required this.onWithdraw});

  @override
  Widget build(BuildContext context) {
    final amount = record?['net_salary'] as num? ?? 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1557BE), Color(0xFF2F6BCE)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Gaji Saya',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(
                Icons.payments_outlined,
                color: Colors.white,
                size: 34,
              ),
            ],
          ),
          Text(
            record == null
                ? 'Periode terbaru belum tersedia'
                : 'Periode ${record!['period_start']}',
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 10),
          ),
          const SizedBox(height: 14),
          Text(
            'NOMINAL',
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 9),
          ),
          Text(
            rupiah(amount),
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onWithdraw,
            style: FilledButton.styleFrom(
              foregroundColor: AppColors.link,
              backgroundColor: Colors.white,
            ),
            child: const Text('Ambil Gaji'),
          ),
        ],
      ),
    );
  }
}

class _PayrollRecordCard extends StatelessWidget {
  final Map<String, dynamic> record;
  final VoidCallback onTap;

  const _PayrollRecordCard({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final profile = record['profiles'];
    final name = profile is Map
        ? profile['full_name'] as String? ?? 'Karyawan'
        : 'Saya';
    final status = record['status'] == 'paid' ? 'Dibayar' : 'Diproses';
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(
          name,
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${record['period_start']} - ${record['period_end']}\n'
          '${rupiah(record['net_salary'] as num)}',
          style: GoogleFonts.poppins(fontSize: 9),
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              status,
              style: GoogleFonts.poppins(
                fontSize: 8,
                color: status == 'Dibayar'
                    ? const Color(0xFF2FA84F)
                    : AppColors.link,
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.black45),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;

  const _DetailLine(this.label, this.value, {this.emphasize = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: emphasize ? Colors.black87 : Colors.black54,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ],
    ),
  );
}

class _ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorPanel({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(message, textAlign: TextAlign.center),
      TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Coba lagi'),
      ),
    ],
  );
}
