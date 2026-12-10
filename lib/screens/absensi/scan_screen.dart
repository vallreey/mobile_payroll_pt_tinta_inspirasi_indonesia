import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/app_colors.dart';
import 'detect_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  static const _cameraStartTimeout = Duration(seconds: 10);

  CameraController? _cam;
  String? _error;
  bool _taking = false;
  bool _loading = true;
  bool _initializing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (_initializing) return;
    _initializing = true;
    setState(() {
      _error = null;
      _loading = true;
    });

    CameraController? controller;
    try {
      final cams = await availableCameras().timeout(_cameraStartTimeout);
      if (!mounted) return;
      if (cams.isEmpty) {
        setState(() {
          _error = 'Kamera tidak ditemukan di perangkat.';
          _loading = false;
        });
        return;
      }
      final cam = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );
      controller = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize().timeout(_cameraStartTimeout);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cam = controller;
        _loading = false;
      });
    } on CameraException catch (e) {
      await controller?.dispose();
      if (!mounted) return;
      final message = e.code.startsWith('CameraAccessDenied')
          ? 'Izin kamera ditolak. Aktifkan izin kamera di Pengaturan aplikasi.'
          : e.code == 'CameraAccessRestricted'
          ? 'Akses kamera dibatasi oleh perangkat.'
          : 'Kamera gagal dibuka (${e.code}).';
      setState(() {
        _error = message;
        _loading = false;
      });
    } on TimeoutException {
      await controller?.dispose();
      if (!mounted) return;
      setState(() {
        _error = 'Kamera terlalu lama merespons. Periksa izin kamera lalu coba lagi.';
        _loading = false;
      });
    } catch (e) {
      await controller?.dispose();
      if (!mounted) return;
      setState(() {
        _error = 'Kamera gagal dibuka: $e';
        _loading = false;
      });
    } finally {
      _initializing = false;
    }
  }

  Future<void> _capture() async {
    final c = _cam;
    if (c == null || _taking || !c.value.isInitialized) return;
    setState(() => _taking = true);
    try {
      final foto = await c.takePicture();
      if (!mounted) return;
      final checkedIn = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => DetectScreen(foto: foto)),
      );
      if (checkedIn == true && mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _taking = false);
        final message = e is CameraException
            ? 'Gagal mengambil foto (${e.code}). Coba lagi.'
            : 'Gagal mengambil foto: $e';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  void dispose() {
    _cam?.dispose();
    super.dispose();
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
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                'Arahkan wajahmu ke kamera',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Pastikan wajah terlihat jelas',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textGrey,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: Colors.black12, child: _preview()),
                      Align(
                        alignment: const Alignment(0, -0.35),
                        child: SizedBox(
                          width: 150,
                          height: 150,
                          child: CustomPaint(painter: _FramePainter()),
                        ),
                      ),
                      Align(
                        alignment: const Alignment(0, 0.85),
                        child: GestureDetector(
                          onTap: _cam == null || _taking ? null : _capture,
                          child: Container(
                            width: 68,
                            height: 68,
                            padding: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppColors.gradient,
                              ),
                              padding: const EdgeInsets.all(6),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: _taking
                                    ? const Padding(
                                        padding: EdgeInsets.all(14),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _Tip('Pastikan pencahayaan cukup dan wajah tidak tertutup'),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _loading ? null : _initCamera,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    final c = _cam;
    if (_loading || c == null || !c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    final previewSize = c.value.previewSize;
    if (previewSize == null) {
      return const Center(child: Text('Preview kamera tidak tersedia.'));
    }
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: previewSize.height,
        height: previewSize.width,
        child: CameraPreview(c),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  final String text;
  const _Tip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FD),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(25),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.grey.shade600, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const r = 18.0, l = 34.0;
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, l)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(l, 0)
      ..moveTo(w - l, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, l)
      ..moveTo(w, h - l)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(w - l, h)
      ..moveTo(l, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, h - l);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
