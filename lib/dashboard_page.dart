import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'announcement_page.dart';
import 'approval_center_page.dart';
import 'approval_data.dart';
import 'attendance_page.dart';
import 'dashboard_data.dart';
import 'employee_payroll_data.dart';
import 'employee_payroll_page.dart';
import 'leave_request_page.dart';
import 'profile_page.dart';
import 'employee_documents_page.dart';
import 'employee_management_page.dart';
import 'employee_location_tracking_service.dart';
import 'location_tracking_page.dart';
import 'notification_page.dart';
import 'payroll_page.dart';
import 'report_page.dart';

class DashboardHomePage extends StatefulWidget {
  const DashboardHomePage({
    super.key,
    this.loadDashboardData,
    this.loadEmployeePayrollSlips,
    this.loadEmployeePayrollRequest,
    this.submitEmployeePayrollRequest,
  });

  final Future<DashboardData> Function()? loadDashboardData;
  final Future<List<EmployeePayrollSlip>> Function()? loadEmployeePayrollSlips;
  final Future<EmployeePayrollRequest?> Function()? loadEmployeePayrollRequest;
  final Future<EmployeePayrollRequest> Function({required String note})?
  submitEmployeePayrollRequest;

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
  bool _showEmployeeDocuments = false;
  bool _showTracking = false;
  bool _showReport = false;
  bool _showAnnouncements = false;
  bool _showNotifications = false;
  bool _showAttendanceOnlyNotifications = false;
  bool _showPayroll = false;
  bool _showEmployeePayroll = false;
  bool _showApprovalCenter = false;
  bool _showLeaveRequests = false;
  ApprovalCategory? _approvalInitialCategory;

  @override
  void initState() {
    super.initState();
    _dashboard = _loadDashboardData();
  }

  void _reload() {
    setState(() {
      _dashboard = _loadDashboardData();
    });
  }

  Future<DashboardData> _loadDashboardData() {
    return widget.loadDashboardData?.call() ?? DashboardData.load();
  }

  void _clearOverlays() {
    _showEmployeeDocuments = false;
    _showTracking = false;
    _showReport = false;
    _showAnnouncements = false;
    _showNotifications = false;
    _showAttendanceOnlyNotifications = false;
    _showPayroll = false;
    _showEmployeePayroll = false;
    _showApprovalCenter = false;
    _showLeaveRequests = false;
    _approvalInitialCategory = null;
  }

  void _openHome() {
    setState(() {
      _clearOverlays();
      _selectedTab = 0;
    });
  }

  void _openAttendance() {
    setState(() {
      _clearOverlays();
      _selectedTab = 1;
    });
  }

  void _openEmployeeManagement() {
    setState(() {
      _clearOverlays();
      _selectedTab = 3;
    });
  }

  void _openPayroll() {
    setState(() {
      _clearOverlays();
      _selectedTab = 0;
      _showPayroll = true;
    });
  }

  void _openEmployeePayroll() {
    setState(() {
      _clearOverlays();
      _showEmployeePayroll = true;
    });
  }

  void _openEmployeeDocuments() {
    setState(() {
      _clearOverlays();
      _showEmployeeDocuments = true;
    });
  }

  void _openProfile() {
    setState(() {
      _clearOverlays();
      _selectedTab = 4;
    });
  }

  void _openLocationTracking() {
    setState(() {
      _clearOverlays();
      _showTracking = true;
    });
  }

  void _openReport() {
    setState(() {
      _clearOverlays();
      _showReport = true;
    });
  }

  void _openAnnouncements() {
    setState(() {
      _clearOverlays();
      _showAnnouncements = true;
    });
  }

  void _openNotifications() {
    setState(() {
      _clearOverlays();
      _showNotifications = true;
    });
  }

  void _openAttendanceNotifications() {
    setState(() {
      _clearOverlays();
      _showNotifications = true;
      _showAttendanceOnlyNotifications = true;
    });
  }

  void _openApprovalCenter({ApprovalCategory? category}) {
    setState(() {
      _clearOverlays();
      _showApprovalCenter = true;
      _approvalInitialCategory = category;
    });
  }

  void _openLeaveRequests() {
    setState(() {
      _clearOverlays();
      _showLeaveRequests = true;
    });
  }

  Future<void> _signOut() async {
    await EmployeeLocationTrackingService.instance.stop();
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
    final isApprovalPending = error is AccountApprovalPendingException;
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
                  Icon(
                    isApprovalPending
                        ? Icons.hourglass_top_rounded
                        : Icons.cloud_off_outlined,
                    color: isApprovalPending
                        ? Color(0xFFA56A07)
                        : Color(0xFFD13B3B),
                    size: 44,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isApprovalPending
                        ? 'Menunggu persetujuan admin'
                        : 'Data dashboard tidak dapat dimuat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isApprovalPending
                        ? 'Akun Anda belum dapat digunakan. Silakan coba lagi '
                              'setelah admin menyetujui pendaftaran.'
                        : error.toString(),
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
      drawer: _buildNavigationDrawer(data),
      body: SafeArea(
        bottom: false,
        child: _showEmployeeDocuments
            ? const EmployeeDocumentsPage()
            : _showReport
            ? AttendanceReportPage(
                onBack: () => setState(() => _showReport = false),
              )
            : _showTracking
            ? LocationTrackingPage(
                isSuperAdmin: data.isSuperAdmin,
                onBack: () => setState(() => _showTracking = false),
              )
            : _showNotifications
            ? NotificationsPage(
                notifications: data.pendingAttendanceApprovals,
                isSuperAdmin: data.isSuperAdmin,
                payrollNotifications: data.payrollNotifications,
                onOpenPayroll: data.isSuperAdmin ? null : _openEmployeePayroll,
                showAnnouncements: !_showAttendanceOnlyNotifications,
                onClose: () => setState(() => _showNotifications = false),
              )
            : _showAnnouncements
            ? AnnouncementPage(
                isSuperAdmin: data.isSuperAdmin,
                onBack: () => setState(() => _showAnnouncements = false),
              )
            : _showLeaveRequests
            ? LeaveRequestPage(
                onBack: () => setState(() => _showLeaveRequests = false),
                onOpenNotifications: _openNotifications,
                onOpenApprovalCenter:
                    ApprovalCenterData.isApproverRole(data.role)
                    ? () =>
                          _openApprovalCenter(category: ApprovalCategory.leave)
                    : null,
                onDataChanged: _reload,
              )
            : _showApprovalCenter
            ? ApprovalCenterPage(
                key: ValueKey(_approvalInitialCategory),
                initialCategory: _approvalInitialCategory,
                onBack: () => setState(() => _showApprovalCenter = false),
                onOpenNotifications: _openNotifications,
                onDataChanged: _reload,
              )
            : !data.isSuperAdmin && _showEmployeePayroll
            ? EmployeePayrollPage(
                onBack: () => setState(() => _showEmployeePayroll = false),
                onLoadSlips: widget.loadEmployeePayrollSlips,
                onLoadRequest: widget.loadEmployeePayrollRequest,
                onSubmitRequest: widget.submitEmployeePayrollRequest,
              )
            : data.isSuperAdmin && _showPayroll
            ? PayrollManagementPage(
                onBack: () => setState(() => _showPayroll = false),
              )
            : _selectedTab == 1
            ? AttendancePage(
                onOpenNotifications: _openAttendanceNotifications,
                onOpenReport: _openReport,
                onDataChanged: _reload,
              )
            : _selectedTab == 2
            ? (ApprovalCenterData.isApproverRole(data.role)
                  ? ApprovalCenterPage(
                      onOpenNotifications: _openNotifications,
                      onDataChanged: _reload,
                    )
                  : LeaveRequestPage(
                      onOpenNotifications: _openNotifications,
                      onDataChanged: _reload,
                    ))
            : _selectedTab == 4
            ? ProfilePage(onSignOut: _signOut)
            : data.isSuperAdmin && _selectedTab == 3
            ? EmployeeManagementPage(
                onBack: () => setState(() => _selectedTab = 0),
              )
            : !data.isSuperAdmin && _selectedTab == 3
            ? NotificationsPage(
                notifications: data.pendingAttendanceApprovals,
                isSuperAdmin: false,
                payrollNotifications: data.payrollNotifications,
                onOpenPayroll: _openEmployeePayroll,
              )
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
                          const SizedBox(height: 16),
                          _buildQuickMenu(data),
                          const SizedBox(height: 24),
                          _buildSectionHeading('Ringkasan Bulan Ini'),
                          const SizedBox(height: 12),
                          _buildSummary(data),
                          const SizedBox(height: 24),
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
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Builder(
            builder: (context) => IconButton(
              tooltip: 'Buka menu navigasi',
              onPressed: () => Scaffold.of(context).openDrawer(),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: _border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.menu, color: _navy),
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
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Notifikasi',
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _openNotifications,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: _border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.notifications_none,
                    color: _navy,
                    size: 21,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationDrawer(DashboardData data) {
    final isApprover = ApprovalCenterData.isApproverRole(data.role);
    final roleLabel = data.isSuperAdmin
        ? 'Administrator'
        : (data.jobTitle?.trim().isNotEmpty == true
              ? data.jobTitle!
              : 'Karyawan');

    Widget menuItem(
      String title,
      IconData icon,
      VoidCallback onTap, {
      bool selected = false,
    }) {
      return ListTile(
        leading: Icon(icon, color: selected ? _blue : _muted, size: 21),
        title: Text(
          title,
          style: TextStyle(
            color: selected ? _blue : _navy,
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        selected: selected,
        selectedTileColor: const Color(0xFFEFF6FF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onTap: () {
          Navigator.of(context).pop();
          onTap();
        },
      );
    }

    final hasOverlay =
        _showEmployeeDocuments ||
        _showTracking ||
        _showReport ||
        _showAnnouncements ||
        _showNotifications ||
        _showPayroll ||
        _showEmployeePayroll ||
        _showApprovalCenter ||
        _showLeaveRequests;

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              decoration: const BoxDecoration(
                color: Color(0xFFEFF6FF),
                border: Border(bottom: BorderSide(color: _border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person_outline, color: _blue),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    data.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    roleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                children: [
                  menuItem(
                    'Beranda',
                    Icons.home_filled,
                    _openHome,
                    selected: !hasOverlay && _selectedTab == 0,
                  ),
                  menuItem(
                    'Absensi',
                    Icons.schedule,
                    _openAttendance,
                    selected: !hasOverlay && _selectedTab == 1,
                  ),
                  menuItem(
                    'Tracking Lokasi',
                    Icons.near_me,
                    _openLocationTracking,
                    selected: _showTracking,
                  ),
                  menuItem(
                    'Izin & Cuti',
                    Icons.event_busy_outlined,
                    _openLeaveRequests,
                    selected: _showLeaveRequests,
                  ),
                  if (isApprover)
                    menuItem(
                      'Persetujuan',
                      Icons.fact_check_outlined,
                      _openApprovalCenter,
                      selected: _showApprovalCenter,
                    ),
                  menuItem(
                    'Notifikasi',
                    Icons.notifications_none,
                    _openNotifications,
                    selected:
                        _showNotifications ||
                        (!data.isSuperAdmin &&
                            !hasOverlay &&
                            _selectedTab == 3),
                  ),
                  menuItem(
                    'Laporan',
                    Icons.assessment_outlined,
                    _openReport,
                    selected: _showReport,
                  ),
                  if (data.isSuperAdmin) ...[
                    const Divider(height: 20),
                    menuItem(
                      'Penggajian',
                      Icons.payments_outlined,
                      _openPayroll,
                      selected: _showPayroll,
                    ),
                    menuItem(
                      'Pengumuman',
                      Icons.campaign_outlined,
                      _openAnnouncements,
                      selected: _showAnnouncements,
                    ),
                    menuItem(
                      'Manajemen Karyawan',
                      Icons.groups_outlined,
                      _openEmployeeManagement,
                      selected: !hasOverlay && _selectedTab == 3,
                    ),
                  ] else ...[
                    const Divider(height: 20),
                    menuItem(
                      'Slip Gaji',
                      Icons.receipt_long_outlined,
                      _openEmployeePayroll,
                      selected: _showEmployeePayroll,
                    ),
                    menuItem(
                      'Dokumen Saya',
                      Icons.folder_open_outlined,
                      _openEmployeeDocuments,
                      selected: _showEmployeeDocuments,
                    ),
                  ],
                  menuItem(
                    'Profil',
                    Icons.person_outline,
                    _openProfile,
                    selected: !hasOverlay && _selectedTab == 4,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: _muted, size: 21),
              title: const Text(
                'Keluar',
                style: TextStyle(color: _navy, fontSize: 14),
              ),
              onTap: () {
                Navigator.of(context).pop();
                _signOut();
              },
            ),
          ],
        ),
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
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              border: Border(bottom: BorderSide(color: _border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: _blue,
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Absensi Hari Ini',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 13,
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
                Container(width: 1, height: 48, color: _border),
                const SizedBox(width: 16),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(top: BorderSide(color: _border)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined, color: _blue, size: 17),
                const SizedBox(width: 6),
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
      _MenuItem(
        'Absensi',
        Icons.schedule,
        const Color(0xFFEFF6FF),
        _blue,
        onTap: _openAttendance,
      ),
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
        onTap: data.isSuperAdmin ? _openPayroll : _openEmployeePayroll,
      ),
      _MenuItem(
        'Izin & Cuti',
        Icons.event_busy_outlined,
        const Color(0xFFFFF7ED),
        const Color(0xFFEA580C),
        onTap: _openLeaveRequests,
      ),
      _MenuItem(
        data.isSuperAdmin ? 'Pengumuman' : 'Persetujuan',
        data.isSuperAdmin ? Icons.campaign_outlined : Icons.fact_check_outlined,
        data.isSuperAdmin ? const Color(0xFFFFF7ED) : const Color(0xFFECFEFF),
        data.isSuperAdmin ? const Color(0xFFEA580C) : const Color(0xFF0891B2),
        onTap: data.isSuperAdmin ? _openAnnouncements : _openApprovalCenter,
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
              mainAxisExtent: 78,
              crossAxisSpacing: 8,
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
        mainAxisExtent: 132,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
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
    final isApprover = ApprovalCenterData.isApproverRole(data.role);
    final hasOverlay =
        _showEmployeeDocuments ||
        _showTracking ||
        _showReport ||
        _showAnnouncements ||
        _showNotifications ||
        _showPayroll ||
        _showEmployeePayroll ||
        _showApprovalCenter ||
        _showLeaveRequests;
    final tabs = data.isSuperAdmin
        ? const [
            _NavItem('Beranda', Icons.home_filled),
            _NavItem('Absensi', Icons.schedule),
            _NavItem('Persetujuan', Icons.fact_check_outlined),
            _NavItem('Karyawan', Icons.manage_accounts_outlined),
            _NavItem('Profil', Icons.person_outline),
          ]
        : [
            const _NavItem('Beranda', Icons.home_filled),
            const _NavItem('Absensi', Icons.schedule),
            _NavItem(
              isApprover ? 'Persetujuan' : 'Pengajuan',
              isApprover
                  ? Icons.fact_check_outlined
                  : Icons.description_outlined,
            ),
            const _NavItem('Notifikasi', Icons.notifications_none),
            const _NavItem('Profil', Icons.person_outline),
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
                      _clearOverlays();
                      _selectedTab = index;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: !hasOverlay && _selectedTab == index
                                ? const Color(0xFFEFF6FF)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            tabs[index].icon,
                            size: 21,
                            color: !hasOverlay && _selectedTab == index
                                ? _blue
                                : _muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tabs[index].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            color: !hasOverlay && _selectedTab == index
                                ? _blue
                                : _muted,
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
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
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
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: _DashboardHomePageState._navy.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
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
              color: _DashboardHomePageState._navy,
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
