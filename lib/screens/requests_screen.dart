import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';
import '../core/format.dart';
import '../models/request_type.dart';
import '../services/payroll_service.dart';
import 'request_wizard_screen.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _requests = [];
  String _status = 'Semua';
  String? _error;
  bool _loading = true;

  static const _statuses = ['Semua', 'Pending', 'Approved', 'Rejected'];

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
      final rows = await PayrollService.getRequests();
      if (!mounted) return;
      setState(() {
        _requests = rows;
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

  Future<void> _openWizard(String? type) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RequestWizardScreen(initialType: type),
      ),
    );
    if (submitted == true) _load();
  }

  List<Map<String, dynamic>> get _visibleRequests {
    final query = _search.text.trim().toLowerCase();
    return _requests.where((request) {
      final matchesStatus =
          _status == 'Semua' || request['status'] == _status.toLowerCase();
      final searchable =
          '${request['request_type'] ?? ''} ${request['reason'] ?? ''}'
              .toLowerCase();
      return matchesStatus && (query.isEmpty || searchable.contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _visibleRequests;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            const Icon(Icons.menu_rounded, color: Color(0xFF555A64)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pengajuan',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Ajukan kebutuhan administrasi',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Buat pengajuan',
              onPressed: () => _openWizard(null),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Buat Pengajuan',
          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: RequestType.all.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.79,
          ),
          itemBuilder: (context, index) {
            final type = RequestType.all[index];
            return _RequestTypeTile(
              type: type,
              onTap: () => _openWizard(type.label),
            );
          },
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Status Pengajuan',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _status = 'Semua'),
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Cari pengajuan...',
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
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.blueGrey.shade100),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.blueGrey.shade100),
            ),
          ),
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
        const SizedBox(height: 8),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _LoadError(message: _error!, onRetry: _load)
        else if (rows.isEmpty)
          const _EmptyRequests()
        else
          for (final request in rows)
            _RequestCard(
              request: request,
              onTap: () => _showDetails(request),
            ),
      ],
    );
  }

  void _showDetails(Map<String, dynamic> request) {
    final type = request['request_type'] as String? ?? 'Pengajuan';
    final startDate = request['start_date'] as String?;
    final endDate = request['end_date'] as String?;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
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
              const SizedBox(height: 18),
              _DetailLine('Jenis', type),
              if (startDate != null)
                _DetailLine(
                  'Tanggal',
                  '$startDate${endDate == null ? '' : ' - $endDate'}',
                ),
              if (request['duration_days'] != null)
                _DetailLine('Durasi', '${request['duration_days']} hari'),
              if (request['amount'] != null)
                _DetailLine(
                  'Nominal',
                  rupiah((request['amount'] as num).toDouble()),
                ),
              _DetailLine('Alasan', request['reason'] as String? ?? '-'),
              _DetailLine(
                'Status',
                _statusLabel(request['status'] as String?),
              ),
              if (request['attachment_path'] != null)
                _DetailLine('Lampiran', 'Tersimpan di Supabase Storage'),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestTypeTile extends StatelessWidget {
  final RequestType type;
  final VoidCallback onTap;

  const _RequestTypeTile({required this.type, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            border: Border.all(color: type.color.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: type.background,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(type.icon, size: 20, color: type.color),
              ),
              const SizedBox(height: 6),
              Text(
                type.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                type.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 7, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> request;
  final VoidCallback onTap;

  const _RequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final type = RequestType.find(request['request_type'] as String?) ??
        RequestType.all.last;
    final status = request['status'] as String?;
    final createdAt = DateTime.tryParse(request['created_at'] as String? ?? '');
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      color: Colors.white,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: type.background,
          child: Icon(type.icon, color: type.color, size: 20),
        ),
        title: Text(
          request['request_type'] as String? ?? 'Pengajuan',
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            (request['reason'] as String? ?? '').trim(),
            if (createdAt != null) tanggalSingkat(createdAt.toLocal()),
          ].where((part) => part.isNotEmpty).join('\n'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 9),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusBadge(status: status),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Colors.black45),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String? status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'approved' => const Color(0xFF2FA84F),
      'rejected' => const Color(0xFFD64545),
      _ => const Color(0xFFF08A3C),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        _statusLabel(status),
        style: GoogleFonts.poppins(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  const _DetailLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(color: Colors.black54)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 42, color: Colors.black38),
            const SizedBox(height: 8),
            Text(
              'Belum ada pengajuan',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
            Text(
              'Pilih jenis pengajuan di atas untuk memulai.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      );
}

class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const Icon(Icons.cloud_off, color: Colors.redAccent),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      );
}

String _statusLabel(String? status) => switch (status) {
      'approved' => 'Approved',
      'rejected' => 'Rejected',
      'pending' => 'Pending',
      _ => status ?? 'Pending',
    };
