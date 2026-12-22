import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dashboard_data.dart';
import 'profile_page.dart';
import 'employee_documents_page.dart';
import 'employee_management_page.dart';
import 'location_tracking_page.dart';
import 'notification_page.dart';
import 'payroll_page.dart';
import 'report_page.dart';

class DashboardHomePage extends StatefulWidget {
  const DashboardHomePage({super.key});

  @override
  State<DashboardHomePage> createState() => _DashboardHomePageState();
}

class _DashboardHomePageState extends State<DashboardHomePage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  late Future<DashboardData> _dashboard;
  int _selectedTab = 0;
  bool _showTracking = false;
  bool _showReport = false;

  @override
  void initState() {
    super.initState();
    _dashboard = DashboardData.load();
  }

  void _reload() {
    setState(() => _dashboard = DashboardData.load());
  }

  void _openEmployeeManagement() {
    setState(() => _selectedTab = 3);
  }

  void _openPayroll() {
    setState(() => _selectedTab = 2);
  }

  void _openEmployeeDocuments() {
    setState(() => _selectedTab = 4);
  }

  void _openLocationTracking() {
    setState(() {
      _showTracking = true;
      _showReport = false;
    });
  }

  void _openReport() {
    setState(() {
      _showTracking = false;
      _showReport = true;
    });
  }

  void _showNotifications(
    List<AttendanceRecord> notifications,
    bool isSuperAdmin,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.82,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: ColoredBox(
            color: Colors.white,
            child: NotificationsPage(
              notifications: notifications,
              isSuperAdmin: isSuperAdmin,
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal keluar: ${error.message}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DashboardData>(
      future: _dashboard,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildError(snapshot.error!);
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Color(0xFFF8FAFC),
            body: Center(child: CircularProgressIndicator(color: _blue)),
          );
        }
        return _buildDashboard(snapshot.data!);
      },
    );
  }

  Widget _buildError(Object error) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: Color(0xFFD13B3B),
                    size: 44,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Data dashboard tidak dapat dimuat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                  TextButton(onPressed: _signOut, child: const Text('Keluar')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(DashboardData data) {
    final greeting = _greeting(DateTime.now().hour);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        bottom: false,
        child: _showReport
            ? AttendanceReportPage(
                onBack: () => setState(() => _showReport = false),
              )
            : _showTracking
            ? LocationTrackingPage(
                isSuperAdmin: data.isSuperAdmin,
                onBack: () => setState(() => _showTracking = false),
              )
            : data.isSuperAdmin && _selectedTab == 2
            ? PayrollManagementPage(
                onBack: () => setState(() => _selectedTab = 0),
              )
            : data.isSuperAdmin && _selectedTab == 4
            ? ProfilePage(onSignOut: _signOut)
            : data.isSuperAdmin && _selectedTab == 3
            ? EmployeeManagementPage(
                onBack: () => setState(() => _selectedTab = 0),
              )
            : !data.isSuperAdmin && _selectedTab == 3
            ? NotificationsPage(
                notifications: data.pendingAttendanceApprovals,
                isSuperAdmin: false,
              )
            : !data.isSuperAdmin && _selectedTab == 4
            ? const EmployeeDocumentsPage()
            : Column(
                children: [
                  _buildHeader(data, greeting),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildAttendanceCard(data),
                          const SizedBox(height: 20),
                          _buildQuickMenu(data),
                          const SizedBox(height: 24),
                          _buildSectionHeading('Ringkasan Bulan Ini'),
                          const SizedBox(height: 12),
                          _buildSummary(data),
                          const SizedBox(height: 20),
                          _buildRecentActivity(data.recentAttendance),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: _buildBottomNavigation(data),
    );
  }

  Widget _buildHeader(DashboardData data, String greeting) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          PopupMenuButton<String>(
            tooltip: 'Menu akun',
            onSelected: (value) {
              if (value == 'logout') _signOut();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18),
                    SizedBox(width: 10),
                    Text('Keluar'),
                  ],
                ),
              ),
            ],
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                border: Border.all(color: _border),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.menu, color: _navy),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting,',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                Text(
                  data.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  data.jobTitle ?? data.role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => _showNotifications(
              data.pendingAttendanceApprovals,
              data.isSuperAdmin,
            ),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none, color: _navy),
                if (data.pendingAttendanceApprovals.isNotEmpty)
                  Positioned(
                    top: -4,
                    right: -5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFDC2626),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        data.pendingAttendanceApprovals.length > 99
                            ? '99+'
                            : '${data.pendingAttendanceApprovals.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang dashboard',
            onPressed: _reload,
            icon: const Icon(Icons.refresh, color: _navy),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard(DashboardData data) {
    final attendance = data.todayAttendance;
    final status = data.isSuperAdmin
        ? (
            data.todayPresentCount == 0
                ? 'Belum ada absensi'
                : '${data.todayPresentCount} hadir',
            data.todayPresentCount == 0 ? _muted : const Color(0xFF12883E),
          )
        : _attendanceStatus(attendance?.status);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            color: const Color(0xFFEFF6FF),
            child: Row(
              children: [
                const Icon(Icons.verified_user, color: _blue, size: 19),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Absensi Hari Ini',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _StatusBadge(label: status.$1, color: status.$2),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _AttendanceTime(
                    icon: Icons.schedule,
                    label: data.isSuperAdmin ? 'Sudah absen' : 'Check-in',
                    time: data.isSuperAdmin
                        ? data.todayPresentCount.toString()
                        : attendance?.checkIn ?? '—',
                    color: _blue,
                  ),
                ),
                Container(width: 1, height: 44, color: _border),
                Expanded(
                  child: _AttendanceTime(
                    icon: Icons.logout,
                    label: data.isSuperAdmin ? 'Belum absen' : 'Check-out',
                    time: data.isSuperAdmin
                        ? data.notCheckedInCount.toString()
                        : attendance?.checkOut ?? '—',
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(top: BorderSide(color: _border)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined, color: _blue, size: 18),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    data.isSuperAdmin
                        ? '${data.activeEmployeeCount} karyawan aktif'
                        : attendance?.location ?? 'Belum ada absensi hari ini',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickMenu(DashboardData data) {
    final items = [
      const _MenuItem('Absensi', Icons.schedule, Color(0xFFEFF6FF), _blue),
      _MenuItem(
        'Tracking Lokasi',
        Icons.near_me,
        Color(0xFFDCFCE7),
        Color(0xFF12883E),
        onTap: _openLocationTracking,
      ),
      _MenuItem(
        'Penggajian',
        Icons.payments_outlined,
        Color(0xFFF3E8FF),
        Color(0xFF7E22CE),
        onTap: _openPayroll,
      ),
      const _MenuItem(
        'Izin & Cuti',
        Icons.event_busy_outlined,
        Color(0xFFFFF7ED),
        Color(0xFFEA580C),
      ),
      const _MenuItem(
        'Pengajuan',
        Icons.description_outlined,
        Color(0xFFECFEFF),
        Color(0xFF0891B2),
      ),
      if (data.isSuperAdmin)
        _MenuItem(
          'Karyawan',
          Icons.groups_outlined,
          const Color(0xFFFFF1F2),
          const Color(0xFFE11D48),
          onTap: _openEmployeeManagement,
        )
      else
        _MenuItem(
          'Dokumen',
          Icons.folder_open_outlined,
          const Color(0xFFF1F5F9),
          _muted,
          onTap: _openEmployeeDocuments,
        ),
      _MenuItem(
        'Laporan',
        Icons.assessment_outlined,
        const Color(0xFFFEFCE8),
        const Color(0xFFCA8A04),
        onTap: _openReport,
      ),
      const _MenuItem('Lainnya', Icons.grid_view, Color(0xFFF1F5F9), _muted),
    ];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Menu Cepat',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            itemCount: items.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisExtent: 82,
            ),
            itemBuilder: (context, index) => _QuickMenuTile(item: items[index]),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextButton(onPressed: _reload, child: const Text('Muat ulang')),
      ],
    );
  }

  Widget _buildSummary(DashboardData data) {
    final items = [
      _SummaryItem(
        data.attendanceCount.toString(),
        'Kehadiran',
        Icons.person_add_alt_1,
        const Color(0xFF12883E),
        const Color(0xFFDCFCE7),
      ),
      _SummaryItem(
        data.lateCount.toString(),
        'Terlambat',
        Icons.access_time,
        const Color(0xFFA56A07),
        const Color(0xFFFEF3C7),
      ),
      _SummaryItem(
        data.absentCount.toString(),
        'Tidak hadir',
        Icons.person_off_outlined,
        const Color(0xFFD13B3B),
        const Color(0xFFFEE2E2),
      ),
      data.isSuperAdmin
          ? _SummaryItem(
              data.activeEmployeeCount.toString(),
              'Karyawan aktif',
              Icons.groups_outlined,
              _blue,
              const Color(0xFFEFF6FF),
            )
          : _SummaryItem(
              data.leaveBalance.toString(),
              'Sisa cuti',
              Icons.event_available_outlined,
              _blue,
              const Color(0xFFEFF6FF),
            ),
    ];

    return GridView.builder(
      itemCount: items.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 126,
      ),
      itemBuilder: (context, index) => _SummaryCard(item: items[index]),
    );
  }

  Widget _buildRecentActivity(List<AttendanceRecord> attendance) {
    return _card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'Aktivitas Absensi Terbaru',
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (attendance.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Text(
                'Belum ada data absensi bulan ini.',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
            )
          else
            for (final record in attendance.take(3)) ...[
              const Divider(height: 1, color: _border),
              _ActivityRow(record: record),
            ],
        ],
      ),
    );
  }

  Widget _buildBottomNavigation(DashboardData data) {
    final tabs = data.isSuperAdmin
        ? const [
            _NavItem('Beranda', Icons.home_filled),
            _NavItem('Absensi', Icons.schedule),
            _NavItem('Penggajian', Icons.payments_outlined),
            _NavItem('Karyawan', Icons.manage_accounts_outlined),
            _NavItem('Profil', Icons.person_outline),
          ]
        : [
            const _NavItem('Beranda', Icons.home_filled),
            const _NavItem('Absensi', Icons.schedule),
            const _NavItem('Pengajuan', Icons.description_outlined),
            const _NavItem('Notifikasi', Icons.notifications_none),
            const _NavItem('Dokumen', Icons.folder_open_outlined),
          ];

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _border)),
        ),
        child: Row(
          children: [
            for (var index = 0; index < tabs.length; index++)
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _showTracking = false;
                      _showReport = false;
                      _selectedTab = index;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tabs[index].icon,
                          size: 21,
                          color: _selectedTab == index ? _blue : _muted,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tabs[index].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            color: _selectedTab == index ? _blue : _muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(16),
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

  static String _greeting(int hour) {
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  static (String, Color) _attendanceStatus(String? status) {
    return switch (status) {
      'hadir' => ('Hadir', const Color(0xFF12883E)),
      'terlambat' => ('Terlambat', const Color(0xFFA56A07)),
      'alpha' => ('Tidak hadir', const Color(0xFFD13B3B)),
      _ => ('Belum absen', _muted),
    };
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AttendanceTime extends StatelessWidget {
  const _AttendanceTime({
    required this.icon,
    required this.label,
    required this.time,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String time;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              time,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: _DashboardHomePageState._muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MenuItem {
  const _MenuItem(
    this.label,
    this.icon,
    this.background,
    this.foreground, {
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;
}

class _QuickMenuTile extends StatelessWidget {
  const _QuickMenuTile({required this.item});

  final _MenuItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: item.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: item.foreground, size: 22),
          ),
          const SizedBox(height: 7),
          Text(
            item.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF334155),
              fontSize: 10,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem {
  const _SummaryItem(
    this.value,
    this.label,
    this.icon,
    this.foreground,
    this.background,
  );

  final String value;
  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.item});

  final _SummaryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _DashboardHomePageState._border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: item.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, color: item.foreground, size: 20),
          ),
          Text(
            item.value,
            style: TextStyle(
              color: item.foreground,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _DashboardHomePageState._muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final status = _statusLabel(record.status);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: status.$2.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle_outline, color: status.$2, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record.employeeName ?? 'Absensi'} • ${status.$1}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _DashboardHomePageState._navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${record.date} • ${record.location ?? 'Lokasi tidak tersedia'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _DashboardHomePageState._muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            record.checkIn,
            style: const TextStyle(
              color: _DashboardHomePageState._muted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  static (String, Color) _statusLabel(String status) {
    return switch (status) {
      'hadir' => ('Hadir', const Color(0xFF12883E)),
      'terlambat' => ('Terlambat', const Color(0xFFA56A07)),
      'alpha' => ('Tidak hadir', const Color(0xFFD13B3B)),
      _ => ('Absensi', _DashboardHomePageState._muted),
    };
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon);

  final String label;
  final IconData icon;
}
