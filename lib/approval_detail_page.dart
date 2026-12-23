import 'package:flutter/material.dart';

import 'approval_data.dart';

typedef ApprovalDecisionCallback =
    Future<void> Function({
      required ApprovalRecord record,
      required ApprovalStatus decision,
      String? note,
    });

class ApprovalDetailPage extends StatefulWidget {
  const ApprovalDetailPage({
    required this.record,
    required this.currentUserName,
    required this.currentUserRole,
    this.onDecide,
    super.key,
  });

  final ApprovalRecord record;
  final String currentUserName;
  final String currentUserRole;
  final ApprovalDecisionCallback? onDecide;

  @override
  State<ApprovalDetailPage> createState() => _ApprovalDetailPageState();
}

class _ApprovalDetailPageState extends State<ApprovalDetailPage> {
  static const _blue = Color(0xFF2563EB);
  static const _cyan = Color(0xFF0EA5E9);
  static const _indigo = Color(0xFF3730A3);
  static const _navy = Color(0xFF172554);
  static const _ink = Color(0xFF0F172A);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _bg = Color(0xFFF8FAFC);
  static const _danger = Color(0xFFD13B3B);
  static const _success = Color(0xFF12883E);
  static const _warning = Color(0xFFD97706);

  static const _primaryGradient = LinearGradient(
    colors: [_cyan, _blue, _indigo],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  final _noteController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleDecision(ApprovalStatus decision) async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final isReject = decision == ApprovalStatus.rejected;
    var note = _noteController.text.trim();

    if (isReject && note.isEmpty) {
      final dialogNote = await _askRejectReason();
      if (dialogNote == null || !mounted) return;
      note = dialogNote;
      _noteController.text = note;
    } else {
      final confirmed = await _confirmDecision(decision, note);
      if (confirmed != true || !mounted) return;
    }

    setState(() => _isSubmitting = true);
    try {
      final handler = widget.onDecide ?? ApprovalCenterData.decide;
      await handler(
        record: widget.record,
        decision: decision,
        note: note.isEmpty ? null : note,
      );
      if (!mounted) return;
      Navigator.of(context).pop(decision);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal memproses persetujuan: $error'),
            backgroundColor: _danger,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<bool?> _confirmDecision(ApprovalStatus decision, String note) {
    final isApprove = decision == ApprovalStatus.approved;
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isApprove ? 'Setujui Pengajuan?' : 'Tolak Pengajuan?',
          style: const TextStyle(
            color: _navy,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isApprove
                  ? 'Pengajuan ${widget.record.title} dari ${widget.record.employeeName} akan disetujui.'
                  : 'Pengajuan ${widget.record.title} dari ${widget.record.employeeName} akan ditolak.',
              style: const TextStyle(color: _muted, fontSize: 13, height: 1.4),
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border),
                ),
                child: Text(
                  'Catatan: $note',
                  style: const TextStyle(color: _ink, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: isApprove ? _blue : _danger,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(isApprove ? 'Ya, Setujui' : 'Ya, Tolak'),
          ),
        ],
      ),
    );
  }

  Future<String?> _askRejectReason() {
    return showDialog<String>(
      context: context,
      builder: (context) => _RejectReasonDialog(
        employeeName: widget.record.employeeName,
      ),
    );
  }

  void _previewAttachment(String rawUrl) {
    final lower = rawUrl.toLowerCase();
    final isImage =
        (lower.startsWith('http://') || lower.startsWith('https://')) &&
        (lower.endsWith('.jpg') ||
            lower.endsWith('.jpeg') ||
            lower.endsWith('.png') ||
            lower.endsWith('.webp'));

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Lampiran Pengajuan',
          style: TextStyle(
            color: _navy,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: isImage
            ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  rawUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Text(
                    rawUrl,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
              )
            : SelectableText(
                rawUrl,
                style: const TextStyle(color: _ink, fontSize: 12, height: 1.4),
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

  @override
  Widget build(BuildContext context) {
    final record = widget.record;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(record),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildApplicantCard(record),
                    const SizedBox(height: 16),
                    _buildDetailCard(record),
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.only(left: 2, bottom: 10),
                      child: Text(
                        'Alur Persetujuan',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _buildApprovalFlowCard(record),
                  ],
                ),
              ),
            ),
            if (record.canAct && record.status == ApprovalStatus.pending)
              _buildActionFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ApprovalRecord record) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.chevron_left, color: _navy, size: 28),
            tooltip: 'Kembali',
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail Persetujuan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  record.category.label,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          _StatusPill(status: record.status),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildApplicantCard(ApprovalRecord record) {
    final roleBits = [
      if (record.employeePosition != null &&
          record.employeePosition!.isNotEmpty)
        record.employeePosition!,
      if (record.departmentName != null && record.departmentName!.isNotEmpty)
        record.departmentName!,
    ];

    return _surfaceCard(
      child: Row(
        children: [
          _ApprovalAvatar(
            photoUrl: record.employeePhotoUrl,
            initials: record.initials,
            size: 48,
          ),
          const SizedBox(width: 12),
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
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (roleBits.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    roleBits.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 11.5),
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (record.employeeNik != null &&
                        record.employeeNik!.isNotEmpty)
                      _MetaChip(
                        label: 'NIK: ${record.employeeNik}',
                        bg: const Color(0xFFF1F5F9),
                        fg: _muted,
                      ),
                    if (record.category == ApprovalCategory.leave &&
                        record.remainingLeaveQuota != null)
                      _MetaChip(
                        label: 'Sisa cuti: ${record.remainingLeaveQuota} hari',
                        bg: const Color(0xFFEFF6FF),
                        fg: _blue,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(ApprovalRecord record) {
    final attachment = record.attachmentUrl ?? record.attendancePhotoUrl;
    return _surfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail Pengajuan',
            style: TextStyle(
              color: _navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          if (record.category == ApprovalCategory.leave) ...[
            _DetailRow(label: 'Jenis Pengajuan', value: record.title),
            if (record.leaveSubType != null &&
                record.leaveSubType!.isNotEmpty &&
                record.leaveSubType != record.title) ...[
              const SizedBox(height: 12),
              _DetailRow(label: 'Sub Jenis', value: record.leaveSubType!),
            ],
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Tanggal',
              value: ApprovalCenterData.formatDateRange(
                record.startDate,
                record.endDate,
              ),
            ),
            if (record.durationDays != null) ...[
              const SizedBox(height: 12),
              _DetailRow(label: 'Durasi', value: '${record.durationDays} Hari'),
            ],
            if (record.deductsLeaveQuota != null) ...[
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Potong Kuota',
                value: record.deductsLeaveQuota! ? 'Ya' : 'Tidak',
              ),
            ],
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Diajukan',
              value: ApprovalCenterData.formatDateTime(record.submittedAt),
            ),
            if (record.reason != null) ...[
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Alasan',
                value: record.reason!,
                multiline: true,
              ),
            ],
          ] else if (record.category == ApprovalCategory.attendance) ...[
            _DetailRow(
              label: 'Status Kehadiran',
              value: ApprovalCenterData.attendanceStatusLabel(
                record.attendanceStatus,
              ),
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Tanggal',
              value: ApprovalCenterData.formatSingleDate(record.startDate),
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Check-in',
              value: record.checkIn != null ? '${record.checkIn} WIB' : '—',
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Check-out',
              value: record.checkOut != null ? '${record.checkOut} WIB' : '—',
            ),
            if (record.attendanceLocation != null) ...[
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Lokasi',
                value: record.attendanceLocation!,
                multiline: true,
              ),
            ],
            if (record.reason != null) ...[
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Keterangan',
                value: record.reason!,
                multiline: true,
              ),
            ],
          ] else if (record.category == ApprovalCategory.payroll) ...[
            _DetailRow(label: 'Periode', value: record.title),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Status Slip',
              value: ApprovalCenterData.payrollStatusLabel(
                record.payrollRawStatus,
              ),
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Gaji Pokok',
              value: ApprovalCenterData.formatRupiah(
                record.payrollBaseSalary ?? 0,
              ),
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Tunjangan',
              value: ApprovalCenterData.formatRupiah(
                record.payrollAllowance ?? 0,
              ),
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Pot. Absensi',
              value:
                  '-${ApprovalCenterData.formatRupiah(record.payrollAttendanceDeduction ?? 0)}',
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'PPh 21',
              value:
                  '-${ApprovalCenterData.formatRupiah(record.payrollPph21 ?? 0)}',
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'BPJS TK',
              value:
                  '-${ApprovalCenterData.formatRupiah(record.payrollBpjsTk ?? 0)}',
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'BPJS Kesehatan',
              value:
                  '-${ApprovalCenterData.formatRupiah(record.payrollBpjsKes ?? 0)}',
            ),
            if (record.payrollPayDate != null) ...[
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Tanggal Bayar',
                value: ApprovalCenterData.formatSingleDate(
                  record.payrollPayDate,
                ),
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: _border),
            ),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Gaji Bersih',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  ApprovalCenterData.formatRupiah(record.payrollNetSalary ?? 0),
                  style: const TextStyle(
                    color: _blue,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ] else ...[
            _DetailRow(
              label: 'Username',
              value: record.accountUsername ?? '—',
            ),
            const SizedBox(height: 12),
            _DetailRow(label: 'Email', value: record.accountEmail ?? '—'),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Role',
              value: ApprovalCenterData.roleLabel(record.accountRole),
            ),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Terdaftar',
              value: ApprovalCenterData.formatDateTime(record.submittedAt),
            ),
          ],
          if (attachment != null && attachment.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  width: 112,
                  child: Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'Lampiran',
                      style: TextStyle(color: _muted, fontSize: 12.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => _previewAttachment(attachment),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _blue.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              attachment.toLowerCase().endsWith('.pdf')
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.insert_drive_file_outlined,
                              color: attachment.toLowerCase().endsWith('.pdf')
                                  ? _danger
                                  : _blue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _fileName(attachment),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _navy,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Text(
                                  'Ketuk untuk lihat lampiran',
                                  style: TextStyle(color: _muted, fontSize: 10),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildApprovalFlowCard(ApprovalRecord record) {
    final steps = <_FlowStep>[
      _FlowStep(
        title: 'Pengajuan Dikirim',
        subtitle:
            '${record.employeeName} • ${ApprovalCenterData.formatRelativeTime(record.submittedAt)}',
        dotColor: _success,
        initials: record.initials,
        photoUrl: record.employeePhotoUrl,
        badgeLabel: 'Terkirim',
        badgeColor: _success,
        badgeBg: const Color(0xFFDCFCE7),
      ),
      if (record.supervisorName != null &&
          record.supervisorName!.isNotEmpty) ...[
        _FlowStep(
          title: 'Atasan Langsung',
          subtitle: record.supervisorName!,
          dotColor: record.status == ApprovalStatus.pending
              ? _warning
              : record.status == ApprovalStatus.approved
              ? _success
              : _danger,
          initials: _initialsOf(record.supervisorName!),
          badgeLabel: record.status == ApprovalStatus.pending
              ? 'Menunggu...'
              : record.status == ApprovalStatus.approved
              ? 'Disetujui'
              : 'Ditolak',
          badgeColor: record.status == ApprovalStatus.pending
              ? _warning
              : record.status == ApprovalStatus.approved
              ? _success
              : _danger,
          badgeBg: record.status == ApprovalStatus.pending
              ? const Color(0xFFFEF3C7)
              : record.status == ApprovalStatus.approved
              ? const Color(0xFFDCFCE7)
              : const Color(0xFFFEE2E2),
        ),
      ],
      _FlowStep(
        title: record.status == ApprovalStatus.pending
            ? ApprovalCenterData.roleLabel(widget.currentUserRole)
            : 'Keputusan Persetujuan',
        subtitle: record.status == ApprovalStatus.pending
            ? (record.canAct
                  ? 'Anda – ${widget.currentUserName}'
                  : 'Menunggu verifikasi admin')
            : '${record.approverName ?? 'Admin'}${record.approvedAt != null ? ' • ${ApprovalCenterData.formatDateTime(record.approvedAt!)}' : ''}',
        dotColor: record.status == ApprovalStatus.pending
            ? (record.supervisorName != null
                  ? const Color(0xFFCBD5E1)
                  : _warning)
            : record.status == ApprovalStatus.approved
            ? _success
            : _danger,
        initials: _initialsOf(
          record.status == ApprovalStatus.pending
              ? widget.currentUserName
              : (record.approverName ?? 'AD'),
        ),
        badgeLabel: record.status == ApprovalStatus.pending
            ? (record.supervisorName == null ? 'Menunggu...' : null)
            : record.status == ApprovalStatus.approved
            ? 'Approved'
            : 'Rejected',
        badgeColor: record.status == ApprovalStatus.pending
            ? _warning
            : record.status == ApprovalStatus.approved
            ? _success
            : _danger,
        badgeBg: record.status == ApprovalStatus.pending
            ? const Color(0xFFFEF3C7)
            : record.status == ApprovalStatus.approved
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEE2E2),
      ),
    ];

    return _surfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++)
            _FlowStepRow(
              step: steps[i],
              isLast: i == steps.length - 1,
            ),
          if (record.approvalNote != null &&
              record.approvalNote!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: record.status == ApprovalStatus.rejected
                    ? const Color(0xFFFEF2F2)
                    : _bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: record.status == ApprovalStatus.rejected
                      ? const Color(0xFFFECACA)
                      : _border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.status == ApprovalStatus.rejected
                        ? 'Alasan Penolakan'
                        : 'Catatan Persetujuan',
                    style: TextStyle(
                      color: record.status == ApprovalStatus.rejected
                          ? _danger
                          : _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    record.approvalNote!,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12.5,
                      height: 1.4,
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

  Widget _buildActionFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _border)),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('approval-note-input'),
              controller: _noteController,
              enabled: !_isSubmitting,
              maxLines: 2,
              minLines: 1,
              style: const TextStyle(fontSize: 12.5, color: _ink),
              decoration: InputDecoration(
                hintText: 'Catatan persetujuan (wajib jika menolak)...',
                hintStyle: const TextStyle(color: _muted, fontSize: 12),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                filled: true,
                fillColor: _bg,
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
                  borderSide: const BorderSide(color: _blue, width: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('approval-reject-button'),
                    onPressed: _isSubmitting
                        ? null
                        : () => _handleDecision(ApprovalStatus.rejected),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text(
                      'Tolak',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      foregroundColor: _danger,
                      backgroundColor: const Color(0xFFFEF2F2),
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: _isSubmitting ? null : _primaryGradient,
                      color: _isSubmitting ? _border : null,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: _isSubmitting
                          ? null
                          : [
                              BoxShadow(
                                color: _blue.withValues(alpha: 0.28),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('approval-approve-button'),
                        onTap: _isSubmitting
                            ? null
                            : () => _handleDecision(ApprovalStatus.approved),
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: 46,
                          child: Center(
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: _blue,
                                    ),
                                  )
                                : const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 19,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Setujui Pengajuan',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _surfaceCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  static String _fileName(String path) {
    final clean = path.split('?').first;
    final segments = clean.split('/');
    return segments.isNotEmpty && segments.last.isNotEmpty
        ? segments.last
        : path;
  }

  static String _initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TI';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({required this.employeeName});

  final String employeeName;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Alasan Penolakan',
        style: TextStyle(
          color: Color(0xFF172554),
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Masukkan alasan penolakan untuk ${widget.employeeName}.',
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('reject-reason-dialog-input'),
            controller: _controller,
            maxLines: 3,
            autofocus: true,
            style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
            decoration: InputDecoration(
              hintText: 'Contoh: Jadwal bentrok dengan shift tim...',
              hintStyle: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
              errorText: _errorText,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF2563EB),
                  width: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) {
              setState(() => _errorText = 'Alasan penolakan wajib diisi.');
              return;
            }
            Navigator.pop(context, text);
          },
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFD13B3B),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Tolak Pengajuan'),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.multiline = false,
  });

  final String label;
  final String value;
  final bool multiline;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: multiline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: multiline ? TextAlign.left : TextAlign.right,
            style: const TextStyle(
              color: Color(0xFF172554),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _FlowStep {
  const _FlowStep({
    required this.title,
    required this.subtitle,
    required this.dotColor,
    required this.initials,
    this.photoUrl,
    this.badgeLabel,
    this.badgeColor,
    this.badgeBg,
  });

  final String title;
  final String subtitle;
  final Color dotColor;
  final String initials;
  final String? photoUrl;
  final String? badgeLabel;
  final Color? badgeColor;
  final Color? badgeBg;
}

class _FlowStepRow extends StatelessWidget {
  const _FlowStepRow({required this.step, required this.isLast});

  final _FlowStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 16,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: step.dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
            child: _ApprovalAvatar(
              photoUrl: step.photoUrl,
              initials: step.initials,
              size: 36,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 1, bottom: isLast ? 0 : 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: const TextStyle(
                            color: Color(0xFF172554),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          step.subtitle,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (step.badgeLabel != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: step.badgeBg ?? const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        step.badgeLabel!,
                        style: TextStyle(
                          color: step.badgeColor ?? const Color(0xFF64748B),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final ApprovalStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      ApprovalStatus.pending => (
        const Color(0xFFFEF3C7),
        const Color(0xFFD97706),
      ),
      ApprovalStatus.approved => (
        const Color(0xFFDCFCE7),
        const Color(0xFF12883E),
      ),
      ApprovalStatus.rejected => (
        const Color(0xFFFEE2E2),
        const Color(0xFFD13B3B),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _ApprovalAvatar extends StatelessWidget {
  const _ApprovalAvatar({
    required this.initials,
    this.photoUrl,
    this.size = 44,
  });

  final String initials;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.startsWith('http');
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFEFF6FF),
        border: Border.all(color: const Color(0xFFDBEAFE), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? Image.network(
              photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _fallback(),
            )
          : _fallback(),
    );
  }

  Widget _fallback() {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: const Color(0xFF2563EB),
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
