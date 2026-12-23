import 'package:flutter/material.dart';

import 'approval_data.dart';
import 'approval_detail_page.dart';

class ApprovalCenterPage extends StatefulWidget {
  const ApprovalCenterPage({
    this.onBack,
    this.onOpenNotifications,
    this.onDataChanged,
    this.initialCategory,
    this.initialData,
    this.onLoadData,
    this.onDecide,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onDataChanged;
  final ApprovalCategory? initialCategory;
  final ApprovalCenterData? initialData;
  final Future<ApprovalCenterData> Function()? onLoadData;
  final ApprovalDecisionCallback? onDecide;

  @override
  State<ApprovalCenterPage> createState() => _ApprovalCenterPageState();
}

class _ApprovalCenterPageState extends State<ApprovalCenterPage> {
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
  late Future<ApprovalCenterData> _dataFuture;

  ApprovalStatus? _selectedStatus;
  ApprovalCategory? _selectedCategory;
  String? _selectedDepartment;
  bool _newestFirst = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _dataFuture = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<ApprovalCenterData> _load() {
    if (widget.initialData != null && widget.onLoadData == null) {
      return Future.value(widget.initialData!);
    }
    final loader = widget.onLoadData ?? ApprovalCenterData.load;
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

  bool get _hasExtraFilters =>
      _selectedCategory != null ||
      _selectedDepartment != null ||
      !_newestFirst ||
      _searchQuery.isNotEmpty ||
      _selectedStatus != null;

  void _resetFilters() {
    setState(() {
      _selectedStatus = null;
      _selectedCategory = null;
      _selectedDepartment = null;
      _newestFirst = true;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Future<void> _openDetail(
    ApprovalCenterData data,
    ApprovalRecord record,
  ) async {
    final decision = await Navigator.of(context).push<ApprovalStatus>(
      MaterialPageRoute(
        builder: (context) => ApprovalDetailPage(
          record: record,
          currentUserName: data.currentUserName,
          currentUserRole: data.currentUserRole,
          onDecide: widget.onDecide,
        ),
      ),
    );
    if (decision == null || !mounted) return;

    final message = decision == ApprovalStatus.approved
        ? 'Pengajuan ${record.employeeName} berhasil disetujui.'
        : 'Pengajuan ${record.employeeName} telah ditolak.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: decision == ApprovalStatus.approved
              ? _success
              : _navy,
        ),
      );
    widget.onDataChanged?.call();
    _reload();
  }

  Future<void> _openFilterSheet(ApprovalCenterData data) async {
    var tempCategory = _selectedCategory;
    var tempDepartment = _selectedDepartment;
    var tempNewestFirst = _newestFirst;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                          'Filter Pengajuan',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempCategory = null;
                            tempDepartment = null;
                            tempNewestFirst = true;
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterOptionChip(
                        label: 'Semua Kategori',
                        selected: tempCategory == null,
                        onTap: () => setSheetState(() => tempCategory = null),
                      ),
                      for (final category in ApprovalCategory.values)
                        _FilterOptionChip(
                          label: category.label,
                          selected: tempCategory == category,
                          onTap: () =>
                              setSheetState(() => tempCategory = category),
                        ),
                    ],
                  ),
                  if (data.departments.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Departemen',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterOptionChip(
                          label: 'Semua',
                          selected: tempDepartment == null,
                          onTap: () =>
                              setSheetState(() => tempDepartment = null),
                        ),
                        for (final dept in data.departments)
                          _FilterOptionChip(
                            label: dept,
                            selected: tempDepartment == dept,
                            onTap: () =>
                                setSheetState(() => tempDepartment = dept),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    'Urutkan',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _FilterOptionChip(
                        label: 'Terbaru',
                        selected: tempNewestFirst,
                        onTap: () =>
                            setSheetState(() => tempNewestFirst = true),
                      ),
                      _FilterOptionChip(
                        label: 'Terlama',
                        selected: !tempNewestFirst,
                        onTap: () =>
                            setSheetState(() => tempNewestFirst = false),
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
                            setState(() {
                              _selectedCategory = tempCategory;
                              _selectedDepartment = tempDepartment;
                              _newestFirst = tempNewestFirst;
                            });
                            Navigator.pop(context);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: const SizedBox(
                            height: 46,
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
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: FutureBuilder<ApprovalCenterData>(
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

  Widget _buildHeader(ApprovalCenterData? data) {
    final pendingCount = data?.pendingCount ?? 0;
    final subtitle = data == null || data.canApprove
        ? 'Persetujuan izin, absensi, gaji & akun'
        : 'Pantau status pengajuan Anda';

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
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.fact_check_outlined,
                color: _blue,
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pusat Persetujuan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh, color: _navy, size: 21),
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
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: _navy,
                      size: 21,
                    ),
                    if (pendingCount > 0)
                      Positioned(
                        right: 8,
                        top: 7,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _blue,
                            shape: BoxShape.circle,
                          ),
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

  Widget _buildBody(ApprovalCenterData data) {
    final filtered = ApprovalCenterData.filterRecords(
      records: data.items,
      status: _selectedStatus,
      category: _selectedCategory,
      department: _selectedDepartment,
      search: _searchQuery,
      newestFirst: _newestFirst,
    );

    final availableCategories = [
      ApprovalCategory.leave,
      ApprovalCategory.attendance,
      if (ApprovalCenterData.isGlobalApproverRole(data.currentUserRole)) ...[
        ApprovalCategory.payroll,
        ApprovalCategory.account,
      ],
    ];

    return RefreshIndicator(
      color: _blue,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _buildSearchAndFilterRow(data),
          const SizedBox(height: 14),
          _buildCategoryChips(data, availableCategories),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status Pengajuan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _hasExtraFilters ? _resetFilters : null,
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
                    color: _hasExtraFilters ? _blue : _blue.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildStatusSegmentedBar(),
          if (data.warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildWarningNotice(data.warnings),
          ],
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            _buildEmptyState(data)
          else
            for (final record in filtered) ...[
              _ApprovalItemCard(
                record: record,
                showCategoryTag: _selectedCategory == null,
                onTap: () => _openDetail(data, record),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterRow(ApprovalCenterData data) {
    final hasSheetFilter =
        _selectedDepartment != null || !_newestFirst;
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
              key: const Key('approval-search-input'),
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
          key: const Key('approval-filter-button'),
          onTap: () => _openFilterSheet(data),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: hasSheetFilter ? const Color(0xFFEFF6FF) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasSheetFilter ? _blue : _border,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.filter_alt_outlined,
                  color: hasSheetFilter ? _blue : _navy,
                  size: 21,
                ),
                if (hasSheetFilter)
                  Positioned(
                    right: 9,
                    top: 9,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips(
    ApprovalCenterData data,
    List<ApprovalCategory> categories,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _CategoryChip(
            label: 'Semua',
            pendingCount: data.pendingCount,
            selected: _selectedCategory == null,
            onTap: () => setState(() => _selectedCategory = null),
          ),
          for (final category in categories) ...[
            const SizedBox(width: 8),
            _CategoryChip(
              label: category.label,
              pendingCount: data.pendingCountForCategory(category),
              selected: _selectedCategory == category,
              onTap: () => setState(() => _selectedCategory = category),
            ),
          ],
        ],
      ),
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
              child: _StatusSegmentTab(
                label: tab.$2,
                dotColor: tab.$3,
                selected: _selectedStatus == tab.$1,
                gradient: _activeTabGradient,
                onTap: () => setState(() => _selectedStatus = tab.$1),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWarningNotice(List<String> warnings) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFB45309),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              warnings.join('\n'),
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ApprovalCenterData data) {
    final statusText = _selectedStatus == null
        ? ''
        : ' dengan status ${_selectedStatus!.label}';
    final categoryText = _selectedCategory == null
        ? ''
        : ' pada kategori ${_selectedCategory!.label}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_outlined,
              color: _blue,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum ada pengajuan',
            style: TextStyle(
              color: _navy,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _searchQuery.isNotEmpty
                ? 'Tidak ada hasil untuk "$_searchQuery".'
                : 'Belum ada data pengajuan$categoryText$statusText saat ini.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
          if (_hasExtraFilters) ...[
            const SizedBox(height: 14),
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
            const Icon(
              Icons.cloud_off_outlined,
              color: _danger,
              size: 44,
            ),
            const SizedBox(height: 14),
            const Text(
              'Data persetujuan tidak dapat dimuat',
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

class _StatusSegmentTab extends StatelessWidget {
  const _StatusSegmentTab({
    required this.label,
    required this.selected,
    required this.gradient,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final Color? dotColor;
  final bool selected;
  final LinearGradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          gradient: selected ? gradient : null,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : dotColor,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF172554),
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.pendingCount,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int pendingCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFF2563EB)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFF2563EB)
                    : const Color(0xFF475569),
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            if (pendingCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF2563EB)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  pendingCount.toString(),
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : const Color(0xFFB45309),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterOptionChip extends StatelessWidget {
  const _FilterOptionChip({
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

class _ApprovalItemCard extends StatelessWidget {
  const _ApprovalItemCard({
    required this.record,
    required this.showCategoryTag,
    required this.onTap,
  });

  final ApprovalRecord record;
  final bool showCategoryTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = switch (record.status) {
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
                _CardAvatar(
                  photoUrl: record.employeePhotoUrl,
                  initials: record.initials,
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
                          color: Color(0xFF172554),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              record.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (showCategoryTag) ...[
                            const SizedBox(width: 6),
                            _CategoryTag(category: record.category),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.category == ApprovalCategory.payroll
                            ? '${record.subtitle} • ${ApprovalCenterData.formatRelativeTime(record.submittedAt)}'
                            : ApprovalCenterData.formatRelativeTime(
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    record.status.label,
                    style: TextStyle(
                      color: badgeFg,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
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

class _CategoryTag extends StatelessWidget {
  const _CategoryTag({required this.category});

  final ApprovalCategory category;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (category) {
      ApprovalCategory.leave => (
        const Color(0xFFFFF7ED),
        const Color(0xFFEA580C),
      ),
      ApprovalCategory.attendance => (
        const Color(0xFFEFF6FF),
        const Color(0xFF2563EB),
      ),
      ApprovalCategory.payroll => (
        const Color(0xFFF3E8FF),
        const Color(0xFF7E22CE),
      ),
      ApprovalCategory.account => (
        const Color(0xFFECFEFF),
        const Color(0xFF0891B2),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        category.label,
        style: TextStyle(
          color: fg,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CardAvatar extends StatelessWidget {
  const _CardAvatar({required this.initials, this.photoUrl});

  final String initials;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.startsWith('http');
    return Container(
      width: 44,
      height: 44,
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
        style: const TextStyle(
          color: Color(0xFF2563EB),
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
