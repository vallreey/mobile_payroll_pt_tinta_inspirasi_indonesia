import 'package:flutter/material.dart';

import 'approval_data.dart';
import 'leave_request_data.dart';
import 'leave_request_wizard_page.dart';

class LeaveRequestPage extends StatefulWidget {
  const LeaveRequestPage({
    this.onBack,
    this.onOpenNotifications,
    this.onOpenApprovalCenter,
    this.onDataChanged,
    this.initialData,
    this.onLoadData,
    this.onPickAttachment,
    this.onSubmit,
    this.onCancelPending,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenApprovalCenter;
  final VoidCallback? onDataChanged;
  final LeaveHubData? initialData;
  final Future<LeaveHubData> Function()? onLoadData;
  final PickLeaveAttachmentCallback? onPickAttachment;
  final SubmitLeaveRequestCallback? onSubmit;
  final Future<void> Function(int idIzin)? onCancelPending;

  @override
  State<LeaveRequestPage> createState() => _LeaveRequestPageState();
}

class _LeaveRequestPageState extends State<LeaveRequestPage> {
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
  static const _warning = Color(0xFFF59E0B);

  static const _activeTabGradient = LinearGradient(
    colors: [_cyan, _blue, _indigo],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  final _searchController = TextEditingController();
  late Future<LeaveHubData> _dataFuture;

  ApprovalStatus? _selectedStatus;
  String? _selectedJenisFilter;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _dataFuture = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<LeaveHubData> _load() {
    if (widget.initialData != null && widget.onLoadData == null) {
      return Future.value(widget.initialData!);
    }
    final loader = widget.onLoadData ?? LeaveRequestService.load;
    return loader();
  }

  void _reload() {
    setState(() {
      _dataFuture = _load();
    });
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _dataFuture = future;
    });
    await future;
  }

  bool get _hasFilters =>
      _selectedStatus != null ||
      _selectedJenisFilter != null ||
      _searchQuery.isNotEmpty;

  void _resetFilters() {
    setState(() {
      _selectedStatus = null;
      _selectedJenisFilter = null;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Future<void> _openWizard(
    LeaveHubData data, {
    LeaveTypeOption? initialType,
  }) async {
    if (!data.canSubmit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akun ini belum terhubung ke data karyawan untuk membuat pengajuan.',
          ),
        ),
      );
      return;
    }

    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => LeaveRequestWizardPage(
          hub: data,
          initialType: initialType,
          onPickAttachment: widget.onPickAttachment,
          onSubmit: widget.onSubmit,
        ),
      ),
    );
    if (submitted != true || !mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Pengajuan izin/cuti berhasil dikirim.'),
          backgroundColor: _success,
        ),
      );
    widget.onDataChanged?.call();
    _reload();
  }

  void _openFilterSheet(LeaveHubData data) {
    var tempJenis = _selectedJenisFilter;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Filter Jenis Pengajuan',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setSheetState(() => tempJenis = null),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChipPill(
                      label: 'Semua Jenis',
                      selected: tempJenis == null,
                      onTap: () => setSheetState(() => tempJenis = null),
                    ),
                    for (final type in data.types)
                      _FilterChipPill(
                        label: type.nama,
                        selected: tempJenis == type.kode,
                        onTap: () => setSheetState(() => tempJenis = type.kode),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: _activeTabGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          setState(() => _selectedJenisFilter = tempJenis);
                          Navigator.pop(context);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: const SizedBox(
                          height: 45,
                          child: Center(
                            child: Text(
                              'Terapkan Filter',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showRequestDetail(
    LeaveHubData hub,
    LeaveRequestRecord record,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.title,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!hub.canSubmit && record.employeeName != null)
                          Text(
                            record.employeeName!,
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  _StatusBadgePill(status: record.status),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  children: [
                    _DetailPair(
                      label: 'Tanggal',
                      value: record.formattedDateRange,
                    ),
                    const SizedBox(height: 10),
                    _DetailPair(
                      label: 'Durasi',
                      value: '${record.totalHari} Hari',
                    ),
                    const SizedBox(height: 10),
                    _DetailPair(
                      label: 'Diajukan',
                      value: ApprovalCenterData.formatDateTime(
                        record.submittedAt,
                      ),
                    ),
                    if (record.alasan.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _DetailPair(
                        label: 'Alasan',
                        value: record.alasan,
                        multiline: true,
                      ),
                    ],
                    if (record.dokumen != null) ...[
                      const SizedBox(height: 10),
                      _DetailPair(
                        label: 'Lampiran',
                        value: record.dokumen!.split('/').last,
                      ),
                    ],
                  ],
                ),
              ),
              if (record.catatanApproval != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: record.status == ApprovalStatus.rejected
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: record.status == ApprovalStatus.rejected
                          ? const Color(0xFFFECACA)
                          : const Color(0xFFBBF7D0),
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
                              : _success,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.catatanApproval!,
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
              if (hub.canSubmit && record.isPending) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  key: const Key('leave-cancel-pending-button'),
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await _confirmCancel(record);
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Batalkan Pengajuan'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: _danger,
                    backgroundColor: const Color(0xFFFEF2F2),
                    side: const BorderSide(color: Color(0xFFFECACA)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancel(LeaveRequestRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Batalkan Pengajuan?',
          style: TextStyle(
            color: _navy,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Pengajuan ${record.title} (${record.formattedDateRange}) akan dihapus.',
          style: const TextStyle(color: _muted, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: _danger),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final handler =
          widget.onCancelPending ?? LeaveRequestService.cancelPending;
      await handler(record.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengajuan berhasil dibatalkan.'),
          backgroundColor: _navy,
        ),
      );
      widget.onDataChanged?.call();
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membatalkan: $error'),
          backgroundColor: _danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: FutureBuilder<LeaveHubData>(
        future: _dataFuture,
        builder: (context, snapshot) {
          final data = snapshot.data;
          return Column(
            children: [
              _buildHeader(data),
              Expanded(
                child: snapshot.hasError
                    ? _buildError(snapshot.error!)
                    : data == null
                    ? const Center(
                        child: CircularProgressIndicator(color: _blue),
                      )
                    : _buildBody(data),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(LeaveHubData? data) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          if (widget.onBack != null) ...[
            IconButton(
              onPressed: widget.onBack,
              icon: const Icon(Icons.chevron_left, color: _navy, size: 28),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              tooltip: 'Kembali',
            ),
            const SizedBox(width: 6),
          ] else ...[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.event_note_outlined,
                color: Color(0xFFEA580C),
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
          ],
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Izin & Cuti',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Ajukan kebutuhan izin & cuti',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          if (data?.canApprove == true && widget.onOpenApprovalCenter != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton.icon(
                onPressed: widget.onOpenApprovalCenter,
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFEFF6FF),
                  foregroundColor: _blue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 15),
                label: const Text(
                  'Persetujuan',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh, color: _navy, size: 20),
            tooltip: 'Muat ulang',
          ),
          if (widget.onOpenNotifications != null)
            InkWell(
              onTap: widget.onOpenNotifications,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      color: _navy,
                      size: 20,
                    ),
                    Positioned(
                      right: 8,
                      top: 7,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _blue,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(width: 7, height: 7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(LeaveHubData data) {
    final filtered = LeaveRequestService.filterRequests(
      requests: data.requests,
      status: _selectedStatus,
      jenisKode: _selectedJenisFilter,
      search: _searchQuery,
    );

    return RefreshIndicator(
      color: _blue,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _buildSearchRow(data),
          const SizedBox(height: 14),
          if (data.canSubmit)
            _buildQuotaCard(data)
          else
            _buildAdminBanner(data),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Buat Pengajuan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (data.canSubmit)
                TextButton(
                  onPressed: () => _openWizard(data),
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Semua Jenis',
                    style: TextStyle(color: _blue, fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _buildQuickTypeGrid(data),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status Pengajuan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _hasFilters ? _resetFilters : null,
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Lihat Semua',
                  style: TextStyle(
                    color: _hasFilters ? _blue : _blue.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildStatusSegmentedBar(),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            _buildEmptyState()
          else
            for (final record in filtered) ...[
              _LeaveRequestCard(
                record: record,
                showEmployeeName: !data.canSubmit,
                onTap: () => _showRequestDetail(data, record),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildSearchRow(LeaveHubData data) {
    final hasFilter = _selectedJenisFilter != null;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: TextField(
              key: const Key('leave-search-input'),
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              style: const TextStyle(fontSize: 13, color: _ink),
              decoration: InputDecoration(
                hintText: 'Cari pengajuan...',
                hintStyle: const TextStyle(color: _muted, fontSize: 12.5),
                prefixIcon: const Icon(Icons.search, color: _muted, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close, color: _muted, size: 18),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        InkWell(
          onTap: () => _openFilterSheet(data),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: hasFilter ? const Color(0xFFEFF6FF) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: hasFilter ? _blue : _border),
            ),
            child: Icon(
              Icons.filter_alt_outlined,
              color: hasFilter ? _blue : _navy,
              size: 21,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuotaCard(LeaveHubData data) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEFF6FF), Color(0xFFE5EEFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.event_available_outlined,
              color: _blue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sisa Cuti Tahunan',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
                Text(
                  '${data.leaveBalance} / ${data.annualQuota} Hari',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${data.pendingCount} Pending',
              style: const TextStyle(
                color: Color(0xFFD97706),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminBanner(LeaveHubData data) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _blue, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Menampilkan ringkasan pengajuan karyawan. Buka Pusat Persetujuan untuk menyetujui atau menolak.',
              style: TextStyle(color: _navy, fontSize: 11.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTypeGrid(LeaveHubData data) {
    final quickTypes = data.types.take(3).toList(growable: false);
    final tiles = [
      for (final type in quickTypes)
        _QuickTypeTile(
          key: Key('leave-type-${type.kode}'),
          title: type.nama,
          subtitle: type.subtitle,
          kode: type.kode,
          onTap: () => _openWizard(data, initialType: type),
        ),
      _QuickTypeTile(
        key: const Key('leave-type-lainnya'),
        title: 'Lainnya',
        subtitle: 'Pilih jenis pengajuan',
        kode: 'lainnya',
        onTap: () => _openWizard(data),
      ),
    ];

    return GridView.builder(
      itemCount: tiles.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        mainAxisExtent: 108,
      ),
      itemBuilder: (context, index) => tiles[index],
    );
  }

  Widget _buildStatusSegmentedBar() {
    const tabs = [
      (null, 'Semua', null),
      (ApprovalStatus.pending, 'Pending', _warning),
      (ApprovalStatus.approved, 'Approved', Color(0xFF16A34A)),
      (ApprovalStatus.rejected, 'Rejected', Color(0xFFDC2626)),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          for (final tab in tabs)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedStatus = tab.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: _selectedStatus == tab.$1
                        ? _activeTabGradient
                        : null,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (tab.$3 != null) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _selectedStatus == tab.$1
                                ? Colors.white
                                : tab.$3,
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          tab.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _selectedStatus == tab.$1
                                ? Colors.white
                                : _navy,
                            fontSize: 11,
                            fontWeight: _selectedStatus == tab.$1
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_note_outlined,
              color: _blue,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada pengajuan',
            style: TextStyle(
              color: _navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _hasFilters
                ? 'Tidak ada pengajuan yang sesuai dengan filter.'
                : 'Ketuk salah satu menu di atas untuk membuat pengajuan izin atau cuti.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
          if (_hasFilters) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: _resetFilters,
              child: const Text('Reset Filter'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: _danger, size: 44),
            const SizedBox(height: 14),
            const Text(
              'Data izin & cuti tidak dapat dimuat',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12.5),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _reload,
              style: FilledButton.styleFrom(backgroundColor: _blue),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTypeTile extends StatelessWidget {
  const _QuickTypeTile({
    required this.title,
    required this.subtitle,
    required this.kode,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final String kode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = leaveTypeVisual(kode);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDBEAFE)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172554).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: fg, size: 19),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF172554),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 8.5,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LeaveRequestCard extends StatelessWidget {
  const _LeaveRequestCard({
    required this.record,
    required this.showEmployeeName,
    required this.onTap,
  });

  final LeaveRequestRecord record;
  final bool showEmployeeName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, iconBg, iconFg) = leaveTypeVisual(record.jenis);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172554).withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 13, 10, 13),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: iconFg, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showEmployeeName && record.employeeName != null
                            ? '${record.employeeName} • ${record.title}'
                            : record.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF172554),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${record.formattedDateRange} • ${record.totalHari} Hari',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ApprovalCenterData.formatRelativeTime(
                          record.submittedAt,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadgePill(status: record.status),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF64748B),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadgePill extends StatelessWidget {
  const _StatusBadgePill({required this.status});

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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFEFF6FF)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? const Color(0xFF2563EB)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? const Color(0xFF2563EB)
                : const Color(0xFF334155),
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DetailPair extends StatelessWidget {
  const _DetailPair({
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
          width: 86,
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: multiline ? TextAlign.left : TextAlign.right,
            style: const TextStyle(
              color: Color(0xFF172554),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
