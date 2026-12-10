import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/format.dart';
import '../../services/attendance_service.dart';
import 'scan_screen.dart';

String _time(Object? value) {
  if (value == null) return '-';
  final time = value.toString();
  return time.length >= 5 ? time.substring(0, 5) : time;
}

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _workMode(Object? value) {
  switch (value) {
    case 'wfh':
      return 'Work From Home';
    case 'luar_kantor':
      return 'Lokasi luar kantor';
    case 'kantor':
      return 'Kehadiran di kantor';
    default:
      return 'Mode kerja tidak tersedia';
  }
}

String _attendanceStatus(String? value) => switch (value) {
  'hadir' => 'Hadir',
  'terlambat' => 'Terlambat',
  'alpha' => 'Alpha',
  _ => 'Status tidak tersedia',
};

/// Riwayat dan status absensi karyawan yang sedang login.
class AbsensiTab extends StatefulWidget {
  const AbsensiTab({super.key});

  @override
  State<AbsensiTab> createState() => _AbsensiTabState();
}

class _AbsensiTabState extends State<AbsensiTab> {
  Timer? _timer;
  DateTime _now = nowWib();
  late Future<AttendanceOverview> _overview;

  @override
  void initState() {
    super.initState();
    _overview = AttendanceService.getAttendanceOverview();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = nowWib());
    });
  }

  void _reload() {
    setState(() => _overview = AttendanceService.getAttendanceOverview());
  }

  Future<void> _openCheckIn() async {
    final checkedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
    if (checkedIn == true && mounted) _reload();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  BoxDecoration get _card => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withAlpha(20),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AttendanceOverview>(
      future: _overview,
      builder: (context, result) {
        final overview = result.data;
        if (result.hasError) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _header(),
              const SizedBox(height: 16),
              Text(
                'Gagal memuat absensi: ${result.error}',
                style: GoogleFonts.poppins(color: Colors.red, fontSize: 12),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ),
            ],
          );
        }
        if (overview == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            _header(),
            const SizedBox(height: 16),
            _banner(overview),
            const SizedBox(height: 16),
            _statusKehadiran(context, overview),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 600) {
                  return Column(
                    children: [
                      _riwayatMingguan(overview),
                      const SizedBox(height: 12),
                      _saldo(overview),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: _riwayatMingguan(overview)),
                    const SizedBox(width: 12),
                    Expanded(flex: 8, child: _saldo(overview)),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            _aktivitas(overview),
          ],
        );
      },
    );
  }

  Widget _header() => Row(
    children: [
      IconButton(onPressed: () {}, icon: const Icon(Icons.menu_rounded)),
      const SizedBox(width: 4),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Absensi',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Catat kehadiran',
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.notifications_none_rounded),
      ),
    ],
  );

  Widget _banner(AttendanceOverview overview) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFE6E9FB),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tanggalPanjang(_now),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [
                  Text(
                    jamWib(_now),
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1B5FD1),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F5E6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      overview.today == null
                          ? 'Belum Check-in'
                          : _attendanceStatus(
                              overview.today!['status'] as String?,
                            ),
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: overview.today == null
                            ? Colors.black54
                            : overview.today!['status'] == 'terlambat'
                            ? const Color(0xFFF2A81D)
                            : overview.today!['status'] == 'alpha'
                            ? const Color(0xFFD64545)
                            : const Color(0xFF2FA84F),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.badge_outlined,
                    size: 16,
                    color: Color(0xFF1B5FD1),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      (overview.employee['jabatan'] as String?) ??
                          'Jabatan belum diatur',
                      style: GoogleFonts.poppins(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Icon(
          Icons.access_time_filled_rounded,
          size: 72,
          color: Color(0xFFB9C2F2),
        ),
      ],
    ),
  );

  Widget _statusKehadiran(BuildContext context, AttendanceOverview overview) {
    final today = overview.today;
    final approvalStatus = today?['status_persetujuan'] as String?;
    final statusLabel = today == null
        ? 'Belum ada absensi hari ini'
        : approvalStatus == 'pending'
        ? 'Menunggu persetujuan'
        : approvalStatus == 'rejected'
        ? 'Absensi ditolak'
        : 'Kehadiran tercatat';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card,
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                'Status Kehadiran',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F0E6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: const Color(0xFF3F6B3A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Slot(
                'Check-in',
                _time(today?['jam_masuk']),
                Icons.access_time_rounded,
                today != null,
              ),
              _Slot(
                'Check-out',
                _time(today?['jam_keluar']),
                Icons.access_time_rounded,
                today?['jam_keluar'] != null,
              ),
              _Slot('Istirahat', '-', Icons.access_time_rounded, false),
              _Slot('Lembur', '-', Icons.access_time_rounded, false),
            ],
          ),
          const SizedBox(height: 20),
          Material(
            color: const Color(0xFFF3F5F9),
            borderRadius: BorderRadius.circular(10),
            elevation: 1.5,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: today == null ? _openCheckIn : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      size: 30,
                      color: Color(0xFF1B5FD1),
                    ),
                    const SizedBox(width: 18),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          today == null
                              ? 'Check-in Sekarang'
                              : 'Check-in sudah tercatat',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Gunakan kamera untuk absensi',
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _riwayatMingguan(AttendanceOverview overview) {
    const labels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final firstDay = _now.subtract(Duration(days: _now.weekday - 1));
    final validWeekly = overview.weekly
        .where((row) => row['status_persetujuan'] != 'rejected')
        .toList();
    final data = List.generate(7, (index) {
      final date = firstDay.add(Duration(days: index));
      final key = _dateKey(date);
      final rows = validWeekly.where((row) => row['tanggal'] == key);
      return (
        labels[index],
        rows.where((row) => row['status'] == 'hadir').length,
        rows.where((row) => row['status'] == 'terlambat').length,
      );
    });
    final maxDaily = data.fold<int>(
      1,
      (max, day) => (day.$2 + day.$3) > max ? day.$2 + day.$3 : max,
    );
    final hadir = validWeekly.where((row) => row['status'] == 'hadir').length;
    final terlambat = validWeekly
        .where((row) => row['status'] == 'terlambat')
        .length;
    final alpha = validWeekly.where((row) => row['status'] == 'alpha').length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Riwayat Mingguan',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Lihat Semua',
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  color: const Color(0xFF1B5FD1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Count('$hadir', 'Hadir', Color(0xFF22C55E)),
              _Count('$terlambat', 'Terlambat', Color(0xFFF2A81D)),
              _Count('$alpha', 'Absent', Color(0xFFD64545)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 118,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final d in data)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (d.$3 > 0)
                        Container(
                          width: 9,
                          height: 80 * d.$3 / maxDaily,
                          decoration: const BoxDecoration(
                            color: Color(0xFFB0B0B0),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(5),
                            ),
                          ),
                        ),
                      if (d.$2 > 0)
                        Container(
                          width: 9,
                          height: 80 * d.$2 / maxDaily,
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(d.$3 > 0 ? 0 : 5),
                              bottom: const Radius.circular(5),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Colors.black,
                            shape: BoxShape.circle,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(d.$1, style: GoogleFonts.poppins(fontSize: 8)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _saldo(AttendanceOverview overview) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ringkasan Izin & Cuti',
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 14),
        _Saldo(
          'Cuti',
          '${overview.employee['sisa_cuti'] ?? 0}',
          Icons.event_available_rounded,
          Color(0xFF2F6BFF),
          Color(0xFFE3EEFF),
        ),
        const SizedBox(height: 14),
        _Saldo(
          'Izin disetujui',
          '${overview.approvedLeaveDays['izin'] ?? 0}',
          Icons.assignment_rounded,
          Color(0xFFF2A81D),
          Color(0xFFFFF1D6),
        ),
        const SizedBox(height: 14),
        _Saldo(
          'Sakit disetujui',
          '${overview.approvedLeaveDays['sakit'] ?? 0}',
          Icons.favorite_rounded,
          Color(0xFFD64545),
          Color(0xFFFBE3E3),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE3EEFF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Detail',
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
  );

  Widget _aktivitas(AttendanceOverview overview) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Aktivitas Terbaru',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              'Lihat Semua',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: const Color(0xFF1B5FD1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (overview.recent.isEmpty)
          Text(
            'Belum ada riwayat absensi.',
            style: GoogleFonts.poppins(fontSize: 10, color: Colors.black54),
          ),
        for (final attendance in overview.recent)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD3F4DE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Color(0xFF22C55E),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        attendance['status'] == 'terlambat'
                            ? 'Check-in terlambat'
                            : 'Check-in ${attendance['status']}',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        _workMode(attendance['mode_kerja']),
                        style: GoogleFonts.poppins(fontSize: 9),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${attendance['tanggal']} ${_time(attendance['jam_masuk'])}',
                  style: GoogleFonts.poppins(fontSize: 9),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Slot extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool aktif;
  const _Slot(this.label, this.value, this.icon, this.aktif);

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: Color(0xFFE9F0FB),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF1B5FD1), size: 24),
      ),
      const SizedBox(height: 8),
      Text(label, style: GoogleFonts.poppins(fontSize: 10)),
      Text(
        value,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: aktif ? const Color(0xFF22C55E) : Colors.black87,
        ),
      ),
    ],
  );
}

class _Count extends StatelessWidget {
  final String n;
  final String label;
  final Color color;
  const _Count(this.n, this.label, this.color);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        n,
        style: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
      Text(label, style: GoogleFonts.poppins(fontSize: 8)),
    ],
  );
}

class _Saldo extends StatelessWidget {
  final String label;
  final String hari;
  final IconData icon;
  final Color fg;
  final Color bg;
  const _Saldo(this.label, this.hari, this.icon, this.fg, this.bg);

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: fg, size: 16),
      ),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: GoogleFonts.poppins(fontSize: 10))),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            hari,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text('hari', style: GoogleFonts.poppins(fontSize: 8)),
        ],
      ),
    ],
  );
}
