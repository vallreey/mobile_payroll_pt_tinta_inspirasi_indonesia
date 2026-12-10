import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/app_colors.dart';
import '../../services/attendance_service.dart';

String _attendanceTime(Object? value) {
  if (value == null) return '-';
  final time = value.toString();
  return time.length >= 5 ? time.substring(0, 5) : time;
}

String _workModeLabel(Map<String, dynamic>? attendance) {
  switch (attendance?['mode_kerja']) {
    case 'wfh':
      return 'Work From Home';
    case 'luar_kantor':
      return 'Lokasi luar kantor';
    case 'kantor':
      return 'Kehadiran di kantor';
    default:
      return 'Belum ada absensi hari ini';
  }
}

String _attendanceStatusLabel(String? status) => switch (status) {
  'hadir' => 'Hadir',
  'terlambat' => 'Terlambat',
  'alpha' => 'Alpha',
  _ => 'Belum Check-in',
};

class BerandaTab extends StatefulWidget {
  final VoidCallback onOpenMenu;
  final VoidCallback onAttendanceTap;
  final VoidCallback onRequestsTap;
  final VoidCallback onPayrollTap;
  final VoidCallback onApprovalsTap;
  final VoidCallback onOtherTap;
  final int refreshToken;

  const BerandaTab({
    super.key,
    required this.onOpenMenu,
    required this.onAttendanceTap,
    required this.onRequestsTap,
    required this.onPayrollTap,
    required this.onApprovalsTap,
    required this.onOtherTap,
    this.refreshToken = 0,
  });

  @override
  State<BerandaTab> createState() => _BerandaTabState();
}

class _BerandaTabState extends State<BerandaTab> {
  late Future<DashboardSnapshot> _snapshot;

  String _salam() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat Pagi,';
    if (h < 15) return 'Selamat Siang,';
    if (h < 18) return 'Selamat Sore,';
    return 'Selamat Malam,';
  }

  @override
  void initState() {
    super.initState();
    _snapshot = AttendanceService.getDashboardSnapshot();
  }

  @override
  void didUpdateWidget(covariant BerandaTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _snapshot = AttendanceService.getDashboardSnapshot();
    }
  }

  void _reload() => setState(() {
    _snapshot = AttendanceService.getDashboardSnapshot();
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DashboardSnapshot>(
      future: _snapshot,
      builder: (context, result) {
        final snapshot = result.data;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            _Header(
              salam: _salam(),
              nama:
                  snapshot?.employeeName ??
                  (result.hasError ? 'Data tidak tersedia' : 'Memuat data...'),
              onMenuTap: widget.onOpenMenu,
              onNotificationTap: widget.onOtherTap,
            ),
            if (result.hasError)
              _LoadError(message: result.error.toString(), onRetry: _reload),
            const SizedBox(height: 16),
            _AbsensiCard(
              attendance: snapshot?.todayAttendance.isNotEmpty == true
                  ? snapshot!.todayAttendance.first
                  : null,
              onAttendanceTap: widget.onAttendanceTap,
            ),
            const SizedBox(height: 16),
            _MenuCepat(
              onAttendanceTap: widget.onAttendanceTap,
              onRequestsTap: widget.onRequestsTap,
              onPayrollTap: widget.onPayrollTap,
              onApprovalsTap: widget.onApprovalsTap,
              onOtherTap: widget.onOtherTap,
            ),
            const SizedBox(height: 20),
            _RingkasanHariIni(
              attendance: snapshot?.todayAttendance ?? const [],
              onSeeAllTap: widget.onApprovalsTap,
            ),
            const SizedBox(height: 16),
            _AktivitasTerbaru(
              attendance: snapshot?.todayAttendance ?? const [],
              onSeeAllTap: widget.onRequestsTap,
            ),
          ],
        );
      },
    );
  }
}

class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFEEEE),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Gagal memuat data: $message',
            style: GoogleFonts.poppins(fontSize: 10, color: Colors.red),
          ),
        ),
        IconButton(
          tooltip: 'Muat ulang',
          onPressed: onRetry,
          icon: const Icon(Icons.refresh, color: Colors.red),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- Header
class _Header extends StatelessWidget {
  final String salam;
  final String nama;
  final VoidCallback onMenuTap;
  final VoidCallback onNotificationTap;

  const _Header({
    required this.salam,
    required this.nama,
    required this.onMenuTap,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Buka menu',
          onPressed: onMenuTap,
          icon: const Icon(Icons.menu_rounded),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                salam,
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.black87),
              ),
              Text(
                '$nama 👋',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: onNotificationTap,
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF2F6BFF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------- Kartu absensi
class _AbsensiCard extends StatelessWidget {
  final Map<String, dynamic>? attendance;
  final VoidCallback onAttendanceTap;

  const _AbsensiCard({required this.attendance, required this.onAttendanceTap});

  @override
  Widget build(BuildContext context) {
    final status = attendance?['status'] as String?;
    final isLate = status == 'terlambat';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.link, width: 1),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      _CircleIcon(
                        icon: Icons.access_time_rounded,
                        color: const Color(0xFF2F6BFF),
                        bg: const Color(0xFFE3EEFF),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                Text(
                                  'Absensi Hari Ini',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: Colors.black54,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE3F5E6),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _attendanceStatusLabel(status),
                                    style: GoogleFonts.poppins(
                                      fontSize: 8,
                                      color: status == null
                                          ? Colors.black54
                                          : isLate
                                          ? const Color(0xFFF2A81D)
                                          : status == 'alpha'
                                              ? const Color(0xFFD64545)
                                              : const Color(0xFF2FA84F),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _attendanceTime(attendance?['jam_masuk']) == '-'
                                  ? '-'
                                  : '${_attendanceTime(attendance?['jam_masuk'])} WIB',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1B5FD1),
                              ),
                            ),
                            Text(
                              status == 'alpha' ? 'Tidak hadir' : 'Check-in',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                VerticalDivider(color: Colors.grey.shade300, width: 20),
                Expanded(
                  child: Row(
                    children: [
                      _CircleIcon(
                        icon: Icons.logout_rounded,
                        color: Colors.black54,
                        bg: const Color(0xFFEDEDED),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _attendanceTime(attendance?['jam_keluar']),
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Check-out',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Color(0xFF1B5FD1),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _workModeLabel(attendance),
                  style: GoogleFonts.poppins(fontSize: 10),
                ),
              ),
              InkWell(
                onTap: onAttendanceTap,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3EEFF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Lihat Detail',
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          color: const Color(0xFF1B5FD1),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 14,
                        color: Color(0xFF1B5FD1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bg;
  const _CircleIcon({
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
    child: Icon(icon, color: color, size: 20),
  );
}

// ------------------------------------------------------------ Menu cepat
class _MenuItem {
  final String label;
  final IconData icon;
  final Color fg;
  final Color bg;
  const _MenuItem(this.label, this.icon, this.fg, this.bg);
}

class _MenuCepat extends StatelessWidget {
  final VoidCallback onAttendanceTap;
  final VoidCallback onRequestsTap;
  final VoidCallback onPayrollTap;
  final VoidCallback onApprovalsTap;
  final VoidCallback onOtherTap;

  const _MenuCepat({
    required this.onAttendanceTap,
    required this.onRequestsTap,
    required this.onPayrollTap,
    required this.onApprovalsTap,
    required this.onOtherTap,
  });

  // TODO: tampilkan/sembunyikan menu sesuai role (Karyawan vs HRD/Supervisor/dst.)
  static const _menus = [
    _MenuItem(
      'Absensi',
      Icons.access_time_filled_rounded,
      Color(0xFF2F6BFF),
      Color(0xFFE3EEFF),
    ),
    _MenuItem(
      'Tracking\nLokasi',
      Icons.navigation_rounded,
      Color(0xFF2FA84F),
      Color(0xFFE4F5E6),
    ),
    _MenuItem(
      'Penggajian',
      Icons.account_balance_wallet_rounded,
      Color(0xFF8E4FD1),
      Color(0xFFEEE3FA),
    ),
    _MenuItem(
      'Izin & Cuti',
      Icons.event_busy_rounded,
      Color(0xFFF08A3C),
      Color(0xFFFDEBDD),
    ),
    _MenuItem(
      'Pengajuan',
      Icons.description_rounded,
      Color(0xFF2BB5C4),
      Color(0xFFDDF4F6),
    ),
    _MenuItem(
      'Karyawan',
      Icons.groups_rounded,
      Color(0xFFD64545),
      Color(0xFFFBE3E3),
    ),
    _MenuItem(
      'Laporan',
      Icons.bar_chart_rounded,
      Color(0xFFC9A227),
      Color(0xFFF4F0D9),
    ),
    _MenuItem(
      'Other',
      Icons.grid_view_rounded,
      Color(0xFF333333),
      Color(0xFFF0F0F0),
    ),
  ];

  void _openMenu(String label) {
    switch (label) {
      case 'Absensi':
      case 'Tracking\nLokasi':
        onAttendanceTap();
        return;
      case 'Izin & Cuti':
      case 'Pengajuan':
        onRequestsTap();
        return;
      case 'Penggajian':
      case 'Laporan':
        onPayrollTap();
        return;
      case 'Karyawan':
        onApprovalsTap();
        return;
      default:
        onOtherTap();
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Menu Cepat',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            childAspectRatio: 0.82,
            children: [
              for (final m in _menus)
                InkWell(
                  key: Key(
                    'quick-${m.label.replaceAll('\n', '-').replaceAll(' ', '-').toLowerCase()}',
                  ),
                  onTap: () => _openMenu(m.label),
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: m.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(m.icon, color: m.fg, size: 22),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        m.label,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 9, height: 1.3),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------- Ringkasan hari ini
class _RingkasanHariIni extends StatelessWidget {
  final List<Map<String, dynamic>> attendance;
  final VoidCallback onSeeAllTap;

  const _RingkasanHariIni({
    required this.attendance,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    final approvedOrPending = attendance
        .where((row) => row['status_persetujuan'] != 'rejected')
        .toList();
    final hadir = approvedOrPending
        .where((row) => row['status'] == 'hadir')
        .length;
    final terlambat = approvedOrPending
        .where((row) => row['status'] == 'terlambat')
        .length;
    final alpha = approvedOrPending
        .where((row) => row['status'] == 'alpha')
        .length;
    final wfh = approvedOrPending
        .where((row) => row['mode_kerja'] == 'wfh')
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ringkasan Hari ini',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            TextButton(
              onPressed: onSeeAllTap,
              child: Text(
                'Lihat Semua',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: const Color(0xFF1B5FD1),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _StatCard(
              '$hadir',
              'Kehadiran',
              Icons.person_rounded,
              Color(0xFF2FA84F),
              Color(0xFFE4F5E6),
            ),
            SizedBox(width: 8),
            _StatCard(
              '$terlambat',
              'Terlambat',
              Icons.access_time_rounded,
              Color(0xFFF2A81D),
              Color(0xFFFFF1D6),
            ),
            SizedBox(width: 8),
            _StatCard(
              '$alpha',
              'Absent',
              Icons.person_off_rounded,
              Color(0xFFD64545),
              Color(0xFFFBE3E3),
            ),
            SizedBox(width: 8),
            _StatCard(
              '$wfh',
              'WFH',
              Icons.home_rounded,
              Color(0xFF2F6BFF),
              Color(0xFFE3EEFF),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  const _StatCard(this.value, this.label, this.icon, this.color, this.bg);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(18),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
            Text(label, style: GoogleFonts.poppins(fontSize: 9)),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------ Aktivitas terbaru
class _AktivitasTerbaru extends StatelessWidget {
  final List<Map<String, dynamic>> attendance;
  final VoidCallback onSeeAllTap;

  const _AktivitasTerbaru({
    required this.attendance,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    final activities = attendance.take(3).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aktivitas Terbaru',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          if (activities.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada aktivitas absensi hari ini.',
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.black54),
              ),
            ),
          for (final activity in activities)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE4F5E6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: Color(0xFF2FA84F),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity['nama_karyawan'] as String? ??
                              'Karyawan #${activity['id_karyawan']}',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Check-in ${_workModeLabel(activity)}',
                          style: GoogleFonts.poppins(fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _attendanceTime(activity['jam_masuk']),
                    style: GoogleFonts.poppins(fontSize: 9),
                  ),
                ],
              ),
            ),
          const Divider(height: 1),
          Center(
            child: TextButton(
              onPressed: onSeeAllTap,
              child: Text(
                'Lihat Semua Aktifitas  ›',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: const Color(0xFF1B5FD1),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
