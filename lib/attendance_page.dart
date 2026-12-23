import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'attendance_data.dart';
import 'attendance_scan_page.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({
    this.onBack,
    this.onOpenNotifications,
    this.onOpenReport,
    this.onDataChanged,
    this.initialData,
    this.onLoadData,
    this.onCaptureLocation,
    this.onSubmitAttendance,
    this.fallbackCapturePhoto,
    this.skipLiveCamera = false,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenReport;
  final VoidCallback? onDataChanged;
  final AttendanceOverviewData? initialData;
  final Future<AttendanceOverviewData> Function()? onLoadData;
  final CaptureLocationCallback? onCaptureLocation;
  final SubmitAttendanceCallback? onSubmitAttendance;
  final Future<Uint8List?> Function()? fallbackCapturePhoto;
  final bool skipLiveCamera;

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  static const _blue = Color(0xFF2563EB);
  static const _cyan = Color(0xFF0EA5E9);
  static const _indigo = Color(0xFF3730A3);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _bg = Color(0xFFF8FAFC);
  static const _success = Color(0xFF16A34A);
  static const _warning = Color(0xFFD97706);
  static const _danger = Color(0xFFD13B3B);

  static const _primaryGradient = LinearGradient(
    colors: [_cyan, _blue, _indigo],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  late Future<AttendanceOverviewData> _dataFuture;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  AttendanceDestination? _selectedDestination;

  @override
  void initState() {
    super.initState();
    _dataFuture = _load();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<AttendanceOverviewData> _load() {
    if (widget.initialData != null && widget.onLoadData == null) {
      return Future.value(widget.initialData!);
    }
    final loader = widget.onLoadData ?? AttendanceDataService.load;
    return loader();
  }

  void _reload() {
    setState(() {
      _now = DateTime.now();
      _dataFuture = _load();
    });
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _now = DateTime.now();
      _dataFuture = future;
    });
    await future;
  }

  Future<void> _openScanFlow(
    AttendanceOverviewData data,
    AttendanceAction action,
  ) async {
    final result = await Navigator.of(context).push<AttendanceScanResult>(
      MaterialPageRoute(
        builder: (context) => AttendanceScanPage(
          overview: data,
          action: action,
          initialDestination: _selectedDestination ?? data.primaryDestination,
          onCaptureLocation: widget.onCaptureLocation,
          onSubmitAttendance: widget.onSubmitAttendance,
          fallbackCapturePhoto: widget.fallbackCapturePhoto,
          skipLiveCamera: widget.skipLiveCamera,
        ),
      ),
    );
    if (result == null || !mounted) return;
    widget.onDataChanged?.call();
    _reload();
    if (result.openHistory) {
      _showHistorySheet(data);
    }
  }

  void _openDestinationPicker(AttendanceOverviewData data) {
    if (data.destinations.length <= 1) return;
    final active = _selectedDestination ?? data.primaryDestination;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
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
              const Text(
                'Lokasi Absensi',
                style: TextStyle(
                  color: _navy,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              for (final dest in data.destinations)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: dest.name == active.name
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.location_on_outlined,
                      color: dest.name == active.name ? _blue : _muted,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    dest.name,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: dest.description != null
                      ? Text(
                          dest.description!,
                          style: const TextStyle(color: _muted, fontSize: 11),
                        )
                      : null,
                  trailing: dest.name == active.name
                      ? const Icon(Icons.check_circle, color: _blue, size: 20)
                      : null,
                  onTap: () {
                    setState(() => _selectedDestination = dest);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHistorySheet(AttendanceOverviewData data) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Riwayat Absensi',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Catatan kehadiran terbaru',
                          style: TextStyle(color: _muted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: _muted),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: _border),
            Expanded(
              child: data.recentRecords.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada riwayat absensi.',
                        style: TextStyle(color: _muted, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: data.recentRecords.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _HistoryRowCard(
                        record: data.recentRecords[index],
                        showEmployeeName: !data.canRecordAttendance,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: FutureBuilder<AttendanceOverviewData>(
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

  Widget _buildHeader(AttendanceOverviewData? data) {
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
              child: const Icon(Icons.schedule_rounded, color: _blue, size: 20),
            ),
            const SizedBox(width: 11),
          ],
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Absensi',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Catat kehadiran',
                  style: TextStyle(color: _muted, fontSize: 11),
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
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      color: _navy,
                      size: 21,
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

  Widget _buildBody(AttendanceOverviewData data) {
    return RefreshIndicator(
      color: _blue,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _buildHeroCard(data),
          const SizedBox(height: 16),
          _buildStatusCard(data),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 12, child: _buildWeeklyCard(data)),
                const SizedBox(width: 12),
                Expanded(flex: 9, child: _buildBalanceCard(data)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildRecentActivityCard(data),
        ],
      ),
    );
  }

  Widget _buildHeroCard(AttendanceOverviewData data) {
    final today = data.todayRecord;
    final activeDestination = _selectedDestination ?? data.primaryDestination;
    final locationLabel = today?.locationName ?? activeDestination.name;

    final timeDisplay =
        '${_now.hour.toString().padLeft(2, '0')}:'
        '${_now.minute.toString().padLeft(2, '0')} WIB';

    final (pillText, pillBg, pillFg) = today != null
        ? switch (today.status) {
            'terlambat' => (
              'Terlambat',
              const Color(0xFFFEF3C7),
              const Color(0xFFB45309),
            ),
            'alpha' => (
              'Alpha',
              const Color(0xFFFEE2E2),
              _danger,
            ),
            _ => ('On-Time', const Color(0xFFDCFCE7), _success),
          }
        : (
            data.canRecordAttendance
                ? (AttendanceDataService.computeAttendanceStatus(
                            _now,
                            workStartHour: data.workStartHour,
                            workStartMinute: data.workStartMinute,
                          ) ==
                          'terlambat'
                      ? 'Lewat Jam Masuk'
                      : 'On-Time')
                : '${data.todayTeamPresentCount} Hadir',
            const Color(0xFFDCFCE7),
            _success,
          );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEFF6FF), Color(0xFFE5EEFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDBEAFE)),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AttendanceDataService.formatIndonesianFullDate(_now),
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      timeDisplay,
                      style: const TextStyle(
                        color: _blue,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        pillText,
                        style: TextStyle(
                          color: pillFg,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: data.destinations.length > 1
                      ? () => _openDestinationPicker(data)
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: _blue,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (data.destinations.length > 1) ...[
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: _blue,
                          size: 16,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.fingerprint_rounded,
                  size: 46,
                  color: Color(0xFF2563EB),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: Color(0xFF16A34A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(AttendanceOverviewData data) {
    final today = data.todayRecord;
    final nextAction = data.nextAction;

    final (badgeText, badgeBg, badgeFg) = today == null
        ? (
            data.canRecordAttendance ? 'Belum Check-in' : 'Mode Admin',
            const Color(0xFFF1F5F9),
            _muted,
          )
        : today.hasCheckedOut
        ? ('Absensi Selesai', const Color(0xFFEFF6FF), _blue)
        : ('Kehadiran Tercatat', const Color(0xFFDCFCE7), _success);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status Kehadiran',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 13.5,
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
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatusMetricTile(
                  icon: Icons.login_rounded,
                  label: 'Check-in',
                  value: today?.checkIn ?? '—',
                  valueColor: today != null ? _success : _muted,
                ),
              ),
              Expanded(
                child: _StatusMetricTile(
                  icon: Icons.logout_rounded,
                  label: 'Check-out',
                  value: today?.checkOut ?? '—',
                  valueColor: today?.hasCheckedOut == true ? _blue : _muted,
                ),
              ),
              Expanded(
                child: _StatusMetricTile(
                  icon: Icons.timelapse_rounded,
                  label: 'Durasi',
                  value: today?.formattedWorkDuration ?? '—',
                  valueColor: today?.hasCheckedOut == true ? _navy : _muted,
                ),
              ),
              Expanded(
                child: _StatusMetricTile(
                  icon: Icons.verified_outlined,
                  label: 'Validasi',
                  value: today?.approvalLabel ?? '—',
                  valueColor: today == null
                      ? _muted
                      : switch (today.approvalStatus) {
                          'approved' => _success,
                          'rejected' => _danger,
                          _ => _warning,
                        },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!data.canRecordAttendance)
            _buildAdminNotice(data)
          else if (nextAction != null)
            _buildCameraCta(data, nextAction)
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: _success,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Absensi hari ini sudah lengkap',
                    style: TextStyle(
                      color: _success,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraCta(AttendanceOverviewData data, AttendanceAction action) {
    final isCheckOut = action == AttendanceAction.checkOut;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isCheckOut ? _primaryGradient : null,
        color: isCheckOut ? null : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(13),
        border: isCheckOut ? null : Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: (isCheckOut ? _blue : _navy).withValues(
              alpha: isCheckOut ? 0.24 : 0.04,
            ),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('attendance-camera-cta'),
          onTap: () => _openScanFlow(data, action),
          borderRadius: BorderRadius.circular(13),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.camera_alt_outlined,
                  color: isCheckOut ? Colors.white : _blue,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCheckOut ? 'Check-out Sekarang' : 'Check-in Sekarang',
                      style: TextStyle(
                        color: isCheckOut ? Colors.white : _navy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      isCheckOut
                          ? 'Ambil foto untuk mencatat jam pulang'
                          : 'Gunakan kamera untuk absensi',
                      style: TextStyle(
                        color: isCheckOut
                            ? Colors.white.withValues(alpha: 0.88)
                            : _muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdminNotice(AttendanceOverviewData data) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _blue, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Akun admin ini tidak terhubung ke data karyawan. Pantau rekap tim di bawah.',
              style: TextStyle(color: _navy, fontSize: 11.5, height: 1.35),
            ),
          ),
          if (widget.onOpenReport != null)
            TextButton(
              onPressed: widget.onOpenReport,
              child: const Text('Laporan', style: TextStyle(fontSize: 11.5)),
            ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCard(AttendanceOverviewData data) {
    return _card(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Riwayat Mingguan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _showHistorySheet(data),
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(
                    color: _blue,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniCounter(
                value: data.weeklyPresentCount.toString(),
                label: 'Hadir',
                color: _success,
              ),
              _MiniCounter(
                value: data.weeklyLateCount.toString(),
                label: 'Terlambat',
                color: _warning,
              ),
              _MiniCounter(
                value: data.weeklyAbsentCount.toString(),
                label: 'Absent',
                color: _danger,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 82,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in data.weeklyStats)
                  Expanded(child: _WeeklyBarColumn(day: day)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(AttendanceOverviewData data) {
    return _card(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saldo Kehadiran',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _navy,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _BalanceRow(
            icon: Icons.calendar_today_outlined,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: _blue,
            label: 'Cuti',
            days: data.leaveBalance,
          ),
          const SizedBox(height: 10),
          _BalanceRow(
            icon: Icons.description_outlined,
            iconBg: const Color(0xFFFEF3C7),
            iconColor: _warning,
            label: 'Izin',
            days: data.monthlyPermitCount,
          ),
          const SizedBox(height: 10),
          _BalanceRow(
            icon: Icons.favorite_outline_rounded,
            iconBg: const Color(0xFFFEE2E2),
            iconColor: _danger,
            label: 'Sakit',
            days: data.monthlySickCount,
          ),
          const Spacer(),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => _showHistorySheet(data),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Detail',
                      style: TextStyle(
                        color: _blue,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, color: _blue, size: 14),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivityCard(AttendanceOverviewData data) {
    final items = data.recentRecords.take(4).toList(growable: false);

    return _card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Aktivitas Terbaru',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _showHistorySheet(data),
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Lihat Semua',
                    style: TextStyle(color: _blue, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 18),
              child: Text(
                'Belum ada aktivitas absensi tercatat.',
                style: TextStyle(color: _muted, fontSize: 12.5),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 56, color: _border),
              _RecentActivityTile(
                record: items[i],
                showEmployeeName: !data.canRecordAttendance,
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
              'Data absensi tidak dapat dimuat',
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

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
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
}

class _StatusMetricTile extends StatelessWidget {
  const _StatusMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Color(0xFFEFF6FF),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: const Color(0xFF2563EB), size: 20),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 10.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: valueColor,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MiniCounter extends StatelessWidget {
  const _MiniCounter({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
        ),
      ],
    );
  }
}

class _WeeklyBarColumn extends StatelessWidget {
  const _WeeklyBarColumn({required this.day});

  final WeeklyDayStat day;

  @override
  Widget build(BuildContext context) {
    final hasBar = day.status != null && day.fillRatio > 0;
    final barColor = switch (day.status) {
      'terlambat' => const Color(0xFFF59E0B),
      'alpha' => const Color(0xFFEF4444),
      _ => const Color(0xFF16A34A),
    };
    const maxBarHeight = 56.0;
    final barHeight = hasBar ? (maxBarHeight * day.fillRatio).clamp(16.0, maxBarHeight) : 8.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (hasBar)
          Container(
            width: 8,
            height: barHeight,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(5),
            ),
            alignment: Alignment.bottomCenter,
            child: Container(
              width: 8,
              height: barHeight * 0.85,
              decoration: BoxDecoration(
                color: barColor,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          )
        else
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: day.isWeekend
                  ? const Color(0xFF1E293B)
                  : const Color(0xFFCBD5E1),
              shape: BoxShape.circle,
            ),
          ),
        const SizedBox(height: 7),
        Text(
          day.shortLabel,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
        ),
      ],
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.days,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final int days;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 15),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF172554),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              days.toString(),
              style: const TextStyle(
                color: Color(0xFF172554),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
            const Text(
              'hari',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecentActivityTile extends StatelessWidget {
  const _RecentActivityTile({
    required this.record,
    required this.showEmployeeName,
  });

  final DailyAttendanceRecord record;
  final bool showEmployeeName;

  @override
  Widget build(BuildContext context) {
    final isLate = record.status == 'terlambat';
    final title = showEmployeeName && record.employeeName != null
        ? '${record.employeeName} • ${record.hasCheckedOut ? 'Check-out' : 'Check-in'}'
        : (record.hasCheckedOut ? 'Check-in & Check-out' : 'Check-in');
    final subtitle = [
      record.locationName ?? 'Lokasi tidak tercatat',
      AttendanceDataService.formatShortDate(record.date),
    ].join(' • ');
    final timeText = record.hasCheckedOut
        ? '${record.checkIn} - ${record.checkOut}'
        : record.checkIn;

    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 11, 15, 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isLate
                  ? const Color(0xFFFEF3C7)
                  : const Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isLate ? Icons.schedule_rounded : Icons.check_circle_rounded,
              color: isLate
                  ? const Color(0xFFD97706)
                  : const Color(0xFF16A34A),
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF172554),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
          Text(
            timeText,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRowCard extends StatelessWidget {
  const _HistoryRowCard({
    required this.record,
    required this.showEmployeeName,
  });

  final DailyAttendanceRecord record;
  final bool showEmployeeName;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = switch (record.status) {
      'terlambat' => (const Color(0xFFFEF3C7), const Color(0xFFD97706)),
      'alpha' => (const Color(0xFFFEE2E2), const Color(0xFFD13B3B)),
      _ => (const Color(0xFFDCFCE7), const Color(0xFF16A34A)),
    };

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showEmployeeName && record.employeeName != null
                      ? '${record.employeeName} (${AttendanceDataService.formatShortDate(record.date)})'
                      : AttendanceDataService.formatShortDate(record.date),
                  style: const TextStyle(
                    color: Color(0xFF172554),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Masuk ${record.checkIn} • Pulang ${record.checkOut ?? '—'}',
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 11.5,
                  ),
                ),
                if (record.locationName != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    record.locationName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10.5,
                    ),
                  ),
                ],
                TextButton.icon(
                  onPressed: () =>
                      _showAttendanceLocationDetails(context, record),
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.only(top: 5),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    alignment: Alignment.centerLeft,
                  ),
                  icon: const Icon(Icons.location_on_outlined, size: 14),
                  label: const Text('Detail absensi'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  record.statusLabel,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                record.approvalLabel,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

void _showAttendanceLocationDetails(
  BuildContext context,
  DailyAttendanceRecord record,
) {
  String coordinateLabel(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) {
      return 'Koordinat tidak tersedia';
    }
    return '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
  }

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail absensi • ${AttendanceDataService.formatShortDate(record.date)}',
              style: const TextStyle(
                color: Color(0xFF172554),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (record.employeeName != null) ...[
              const SizedBox(height: 4),
              Text(
                record.employeeName!,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ],
            const Divider(height: 24),
            _AttendanceDetailLine(
              label: 'Lokasi',
              value: record.locationName ?? 'Tidak tercatat',
            ),
            _AttendanceDetailLine(
              label: 'Check-in · ${record.checkIn}',
              value: coordinateLabel(record.latIn, record.longIn),
            ),
            _AttendanceDetailLine(
              label: 'Check-out · ${record.checkOut ?? '—'}',
              value: coordinateLabel(record.latOut, record.longOut),
            ),
            _AttendanceDetailLine(label: 'Status', value: record.statusLabel),
            _AttendanceDetailLine(
              label: 'Persetujuan',
              value: record.approvalLabel,
            ),
            if (record.note != null)
              _AttendanceDetailLine(label: 'Catatan', value: record.note!),
          ],
        ),
      ),
    ),
  );
}

class _AttendanceDetailLine extends StatelessWidget {
  const _AttendanceDetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(color: Color(0xFF172554), fontSize: 12),
          ),
        ),
      ],
    ),
  );
}
