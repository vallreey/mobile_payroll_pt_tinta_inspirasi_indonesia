import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';
import '../core/format.dart';
import '../models/request_type.dart';
import '../services/payroll_service.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  List<Map<String, dynamic>> _steps = [];
  String _status = 'Semua';
  bool _loading = true;
  String? _error;
  String? _actingOn;

  static const _statuses = ['Semua', 'Pending', 'Approved', 'Rejected'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final steps = await PayrollService.getApprovals();
      if (!mounted) return;
      setState(() {
        _steps = steps;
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

  List<Map<String, dynamic>> get _visibleSteps => _steps.where((step) {
        final request = _requestFrom(step);
        final status = step['status'] as String?;
        final requestStatus = request['status'] as String?;
        final effectiveStatus =
            requestStatus == 'rejected' ? 'rejected' : status;
        return _status == 'Semua' ||
            effectiveStatus == _status.toLowerCase();
      }).toList();

  @override
  Widget build(BuildContext context) {
    final visible = _visibleSteps;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            const Icon(Icons.manage_accounts_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Persetujuan',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Tinjau pengajuan karyawan',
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
        const SizedBox(height: 18),
        TextField(
          decoration: InputDecoration(
            hintText: 'Cari pengajuan...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.blueGrey.shade100),
            ),
          ),
          onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final status in _statuses)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(status),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                    selectedColor: AppColors.cyan.withValues(alpha: 0.18),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _ErrorPanel(message: _error!, onRetry: _load)
        else if (visible.isEmpty)
          const _EmptyApprovals()
        else
          for (final step in visible)
            if (_matchesQuery(step))
              _ApprovalCard(
                step: step,
                busy: _actingOn == step['id'],
                onTap: () => _showDetails(step),
              ),
      ],
    );
  }

  String _query = '';

  bool _matchesQuery(Map<String, dynamic> step) {
    final request = _requestFrom(step);
    final searchable =
        '${request['request_type'] ?? ''} ${request['reason'] ?? ''}'
            .toLowerCase();
    return _query.isEmpty || searchable.contains(_query);
  }

  Future<void> _showDetails(Map<String, dynamic> step) async {
    final request = _requestFrom(step);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Detail Pengajuan',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              _DetailLine('Jenis', request['request_type'] as String? ?? '-'),
              _DetailLine('Alasan', request['reason'] as String? ?? '-'),
              if (request['start_date'] != null)
                _DetailLine(
                  'Tanggal',
                  '${request['start_date']}'
                      '${request['end_date'] == null ? '' : ' - ${request['end_date']}'}',
                ),
              if (request['duration_days'] != null)
                _DetailLine('Durasi', '${request['duration_days']} hari'),
              if (request['amount'] != null)
                _DetailLine(
                  'Nominal',
                  rupiah((request['amount'] as num).toDouble()),
                ),
              _DetailLine('Status', _statusLabel(request['status'] as String?)),
              const SizedBox(height: 16),
              if ((step['status'] as String?) == 'pending' &&
                  (request['status'] as String?) == 'pending')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _actingOn == step['id']
                            ? null
                            : () => _review(step, approve: false),
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _actingOn == step['id']
                            ? null
                            : () => _review(step, approve: true),
                        icon: const Icon(Icons.check),
                        label: const Text('Setujui'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _review(
    Map<String, dynamic> step, {
    required bool approve,
  }) async {
    final note = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(approve ? 'Setujui pengajuan?' : 'Tolak pengajuan?'),
        content: TextField(
          controller: note,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Catatan (opsional)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(approve ? 'Setujui' : 'Tolak'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) {
      note.dispose();
      return;
    }
    final id = step['id'] as String;
    setState(() => _actingOn = id);
    try {
      await PayrollService.reviewRequest(
        stepId: id,
        approve: approve,
        note: note.text.trim().isEmpty ? null : note.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve ? 'Pengajuan disetujui.' : 'Pengajuan ditolak.',
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _actingOn = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses: $error')),
      );
    } finally {
      note.dispose();
    }
  }
}

class _ApprovalCard extends StatelessWidget {
  final Map<String, dynamic> step;
  final bool busy;
  final VoidCallback onTap;

  const _ApprovalCard({
    required this.step,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final request = _requestFrom(step);
    final type = RequestType.find(request['request_type'] as String?) ??
        RequestType.all.last;
    final createdAt =
        DateTime.tryParse(request['created_at'] as String? ?? '');
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      color: Colors.white,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: type.background,
          child: Icon(type.icon, color: type.color),
        ),
        title: Text(
          request['request_type'] as String? ?? 'Pengajuan',
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            request['reason'] as String? ?? '',
            if (createdAt != null) 'Diajukan ${tanggalSingkat(createdAt.toLocal())}',
          ].where((part) => part.isNotEmpty).join('\n'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 9),
        ),
        trailing: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_right, color: Colors.black45),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  const _DetailLine(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 80,
              child: Text(label, style: const TextStyle(color: Colors.black54)),
            ),
            Expanded(child: Text(value)),
          ],
        ),
      );
}

class _EmptyApprovals extends StatelessWidget {
  const _EmptyApprovals();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Icon(
              Icons.task_alt_rounded,
              size: 44,
              color: Colors.black38,
            ),
            const SizedBox(height: 8),
            Text(
              'Tidak ada pengajuan untuk ditinjau',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 12),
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

Map<String, dynamic> _requestFrom(Map<String, dynamic> step) {
  final request = step['payroll_requests'];
  return request is Map ? Map<String, dynamic>.from(request) : {};
}

String _statusLabel(String? status) => switch (status) {
      'approved' => 'Approved',
      'rejected' => 'Rejected',
      'pending' => 'Pending',
      _ => status ?? 'Pending',
    };
