import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/format.dart';
import 'scan_screen.dart';

/// Tab Absensi. Data di sini MASIH DUMMY; nanti dari API Laravel.
class AbsensiTab extends StatefulWidget {
  const AbsensiTab({super.key});

  @override
  State<AbsensiTab> createState() => _AbsensiTabState();
}

class _AbsensiTabState extends State<AbsensiTab> {
  Timer? _timer;
  DateTime _now = nowWib();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = nowWib());
    });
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        _header(),
        const SizedBox(height: 16),
        _banner(),
        const SizedBox(height: 16),
        _statusKehadiran(context),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 600) {
              return Column(
                children: [
                  _riwayatMingguan(),
                  const SizedBox(height: 12),
                  _saldo(),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 11, child: _riwayatMingguan()),
                const SizedBox(width: 12),
                Expanded(flex: 8, child: _saldo()),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _aktivitas(),
      ],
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

  Widget _banner() => Container(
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
                      'On-Time',
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: const Color(0xFF2FA84F),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    size: 16,
                    color: Color(0xFF1B5FD1),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Kantor Pusat - Purwokerto',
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

  Widget _statusKehadiran(BuildContext context) => Container(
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F0E6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Kehadiran Tercatat',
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
          children: const [
            _Slot('Check-in', '09:02', Icons.access_time_rounded, true),
            _Slot('Check-out', '-', Icons.access_time_rounded, false),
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
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ScanScreen()),
            ),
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
                        'Check-in Sekarang',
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

  Widget _riwayatMingguan() {
    // (hari, tinggi hijau, tinggi abu-abu di atasnya) — dummy
    const data = [
      ('Sen', 80.0, 8.0),
      ('Sel', 80.0, 0.0),
      ('Rab', 56.0, 0.0),
      ('Kam', 80.0, 14.0),
      ('Jum', 80.0, 0.0),
      ('Sab', 0.0, 0.0),
      ('Min', 0.0, 0.0),
    ];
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
            children: const [
              _Count('5', 'Hadir', Color(0xFF22C55E)),
              _Count('0', 'Terlambat', Color(0xFFF2A81D)),
              _Count('0', 'Absent', Color(0xFFD64545)),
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
                          height: d.$3,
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
                          height: d.$2,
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

  Widget _saldo() => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Saldo Kehadiran',
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 14),
        const _Saldo(
          'Cuti',
          '12',
          Icons.event_available_rounded,
          Color(0xFF2F6BFF),
          Color(0xFFE3EEFF),
        ),
        const SizedBox(height: 14),
        const _Saldo(
          'Izin',
          '3',
          Icons.assignment_rounded,
          Color(0xFFF2A81D),
          Color(0xFFFFF1D6),
        ),
        const SizedBox(height: 14),
        const _Saldo(
          'Sakit',
          '5',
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

  Widget _aktivitas() => Container(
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
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFFD3F4DE),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle, color: Color(0xFF22C55E)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Check-In',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Kantor Pusat - Purwokerto',
                    style: GoogleFonts.poppins(fontSize: 9),
                  ),
                ],
              ),
            ),
            Text('09:12', style: GoogleFonts.poppins(fontSize: 9)),
          ],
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
