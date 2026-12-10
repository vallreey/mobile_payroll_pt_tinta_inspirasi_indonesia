import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/app_colors.dart';
import '../../core/format.dart';
import '../../services/attendance_service.dart';
import '../../services/location_service.dart';
import 'success_screen.dart';

enum _Step { pending, loading, done, error }

class DetectScreen extends StatefulWidget {
  final XFile foto;
  const DetectScreen({super.key, required this.foto});

  @override
  State<DetectScreen> createState() => _DetectScreenState();
}

class _DetectScreenState extends State<DetectScreen> {
  final List<_Step> _steps = [_Step.loading, _Step.pending, _Step.pending];
  String? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _set(int i, _Step s) {
    if (mounted) setState(() => _steps[i] = s);
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _steps
        ..[0] = _Step.loading
        ..[1] = _Step.pending
        ..[2] = _Step.pending;
    });

    // 1) Foto wajah. TODO: deteksi wajah sungguhan (mis. google_mlkit_face_detection).
    await Future.delayed(const Duration(milliseconds: 700));
    _set(0, _Step.done);

    // 2) Lokasi GPS
    _set(1, _Step.loading);
    final double lat, lng;
    try {
      final pos = await LocationService.current();
      lat = pos.latitude;
      lng = pos.longitude;
    } catch (e) {
      _set(1, _Step.error);
      if (mounted) setState(() => _error = e.toString());
      return;
    }
    _set(1, _Step.done);

    // Server records the official local date/time and rejects duplicate check-ins.
    _set(2, _Step.loading);
    final Map<String, dynamic> attendance;
    try {
      attendance = await AttendanceService.checkIn(
        photoBytes: await widget.foto.readAsBytes(),
        latitude: lat,
        longitude: lng,
      );
    } catch (e) {
      _set(2, _Step.error);
      if (mounted) {
        setState(() => _error = 'Absensi gagal disimpan: $e');
      }
      return;
    }
    _set(2, _Step.done);

    if (!mounted) return;
    final attendanceDate = DateTime.parse(attendance['tanggal'] as String);
    final attendanceTime = attendance['jam_masuk'] as String;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SuccessScreen(
          waktu: '${attendanceTime.substring(0, 5)} WIB',
          tanggal: tanggalPanjang(attendanceDate),
          lokasi: '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 28),
                  ),
                  Expanded(
                    child: Text(
                      'Check-in',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 56),
              SizedBox(
                width: 130,
                height: 130,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 128,
                      height: 128,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF4F7FC),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(
                      width: 122,
                      height: 122,
                      child: CircularProgressIndicator(
                        value: _error == null ? null : 0,
                        strokeWidth: 4,
                        color: AppColors.link,
                        backgroundColor: const Color(0xFFE3EEFF),
                      ),
                    ),
                    const Icon(
                      Icons.photo_camera_rounded,
                      size: 42,
                      color: AppColors.link,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _error == null ? 'Memverifikasi wajah...' : 'Verifikasi gagal',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _error ?? 'Harap tunggu sebentar',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: _error == null ? AppColors.textGrey : Colors.red,
                ),
              ),
              const SizedBox(height: 36),
              _StepRow('Wajah terdeteksi', _steps[0]),
              _StepRow('Validasi lokasi', _steps[1]),
              _StepRow('Mencatat waktu', _steps[2]),
              const SizedBox(height: 16),
              if (_error != null)
                OutlinedButton(onPressed: _run, child: const Text('Coba Lagi'))
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(30),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.grey.shade600,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Jangan tutup aplikasi selama proses verifikasi',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final String label;
  final _Step step;
  const _StepRow(this.label, this.step);

  @override
  Widget build(BuildContext context) {
    Widget trailing;
    switch (step) {
      case _Step.done:
        trailing = const Icon(
          Icons.check_circle,
          color: Color(0xFF22C55E),
          size: 28,
        );
        break;
      case _Step.loading:
        trailing = const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        );
        break;
      case _Step.error:
        trailing = const Icon(Icons.error, color: Colors.red, size: 28);
        break;
      case _Step.pending:
        trailing = Icon(
          Icons.radio_button_unchecked,
          color: Colors.grey.shade400,
          size: 26,
        );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
