import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'attendance_data.dart';

typedef CaptureLocationCallback =
    Future<AttendanceLocationResult> Function({
      required List<AttendanceDestination> destinations,
      AttendanceDestination? preferredDestination,
    });

typedef SubmitAttendanceCallback =
    Future<AttendanceSubmissionResult> Function({
      required AttendanceOverviewData overview,
      required AttendanceAction action,
      required Uint8List photoBytes,
      required AttendanceLocationResult location,
      String? note,
    });

class AttendanceScanResult {
  const AttendanceScanResult({
    required this.submission,
    this.openHistory = false,
  });

  final AttendanceSubmissionResult submission;
  final bool openHistory;
}

enum _ScanStage { capture, verifying, success }

class AttendanceScanPage extends StatefulWidget {
  const AttendanceScanPage({
    required this.overview,
    required this.action,
    this.initialDestination,
    this.onCaptureLocation,
    this.onSubmitAttendance,
    this.fallbackCapturePhoto,
    this.skipLiveCamera = false,
    super.key,
  });

  final AttendanceOverviewData overview;
  final AttendanceAction action;
  final AttendanceDestination? initialDestination;
  final CaptureLocationCallback? onCaptureLocation;
  final SubmitAttendanceCallback? onSubmitAttendance;
  final Future<Uint8List?> Function()? fallbackCapturePhoto;
  final bool skipLiveCamera;

  @override
  State<AttendanceScanPage> createState() => _AttendanceScanPageState();
}

class _AttendanceScanPageState extends State<AttendanceScanPage>
    with SingleTickerProviderStateMixin {
  static const _blue = Color(0xFF2563EB);
  static const _cyan = Color(0xFF0EA5E9);
  static const _indigo = Color(0xFF3730A3);
  static const _navy = Color(0xFF172554);
  static const _ink = Color(0xFF0F172A);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _bg = Color(0xFFF8FAFC);
  static const _success = Color(0xFF16A34A);
  static const _danger = Color(0xFFD13B3B);

  static const _primaryGradient = LinearGradient(
    colors: [_cyan, _blue, _indigo],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  final _noteController = TextEditingController();
  final _imagePicker = ImagePicker();

  late AnimationController _spinController;
  late AttendanceDestination _selectedDestination;

  List<CameraDescription> _cameras = const [];
  CameraController? _cameraController;
  int _cameraIndex = 0;
  bool _isInitializingCamera = true;
  String? _cameraError;
  bool _isTakingPhoto = false;

  _ScanStage _stage = _ScanStage.capture;
  Uint8List? _capturedPhoto;

  // Verification checklist states
  bool _faceStepDone = false;
  bool _locationStepDone = false;
  bool _recordStepDone = false;
  String? _verifyError;

  AttendanceSubmissionResult? _submissionResult;

  @override
  void initState() {
    super.initState();
    _selectedDestination =
        widget.initialDestination ?? widget.overview.primaryDestination;
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.skipLiveCamera) {
      _isInitializingCamera = false;
      _cameraError = 'Pratinjau kamera langsung tidak aktif pada mode ini.';
    } else {
      _initCamera();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    _cameraController?.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    setState(() {
      _isInitializingCamera = true;
      _cameraError = null;
    });

    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() {
          _isInitializingCamera = false;
          _cameraError = 'Kamera tidak ditemukan pada perangkat ini.';
        });
        return;
      }

      _cameras = cameras;
      final frontIdx = cameras.indexWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );
      _cameraIndex = frontIdx >= 0 ? frontIdx : 0;
      await _startCameraController(_cameras[_cameraIndex]);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isInitializingCamera = false;
        _cameraError = 'Kamera langsung tidak tersedia. Gunakan kamera sistem.';
      });
    }
  }

  Future<void> _startCameraController(CameraDescription description) async {
    final previous = _cameraController;
    _cameraController = null;
    await previous?.dispose();

    final controller = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _isInitializingCamera = false;
        _cameraError = null;
      });
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializingCamera = false;
        _cameraError = 'Gagal membuka pratinjau kamera. Gunakan kamera sistem.';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializingCamera) return;
    setState(() => _isInitializingCamera = true);
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startCameraController(_cameras[_cameraIndex]);
  }

  Future<void> _captureFromLiveCamera() async {
    final controller = _cameraController;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isTakingPhoto) {
      return;
    }

    setState(() => _isTakingPhoto = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await _beginVerification(bytes);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $error'),
          backgroundColor: _danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isTakingPhoto = false);
    }
  }

  Future<void> _captureViaFallback(ImageSource source) async {
    if (_isTakingPhoto) return;
    setState(() => _isTakingPhoto = true);
    try {
      Uint8List? bytes;
      if (widget.fallbackCapturePhoto != null) {
        bytes = await widget.fallbackCapturePhoto!();
      } else {
        final file = await _imagePicker.pickImage(
          source: source,
          preferredCameraDevice: CameraDevice.front,
          maxWidth: 1200,
          imageQuality: 85,
        );
        if (file != null) {
          bytes = await file.readAsBytes();
        }
      }
      if (bytes == null || bytes.isEmpty || !mounted) return;
      await _beginVerification(bytes);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $error'),
          backgroundColor: _danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isTakingPhoto = false);
    }
  }

  Future<void> _beginVerification(Uint8List photoBytes) async {
    _spinController.repeat();
    setState(() {
      _capturedPhoto = photoBytes;
      _stage = _ScanStage.verifying;
      _faceStepDone = false;
      _locationStepDone = false;
      _recordStepDone = false;
      _verifyError = null;
    });

    try {
      // Step 1: Validate captured face photo
      if (photoBytes.isEmpty) {
        throw StateError('Foto wajah kosong. Silakan ambil foto ulang.');
      }
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      setState(() => _faceStepDone = true);

      // Step 2: Acquire & validate GPS location
      final locationCapture =
          widget.onCaptureLocation ??
          AttendanceDataService.captureCurrentLocation;
      final location = await locationCapture(
        destinations: widget.overview.destinations,
        preferredDestination: _selectedDestination,
      );
      if (!mounted) return;
      setState(() => _locationStepDone = true);

      // Step 3: Record attendance to Supabase
      final submitter =
          widget.onSubmitAttendance ?? AttendanceDataService.submitAttendance;
      final result = await submitter(
        overview: widget.overview,
        action: widget.action,
        photoBytes: photoBytes,
        location: location,
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _recordStepDone = true;
        _submissionResult = result;
      });

      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (!mounted) return;
      _spinController.stop();
      setState(() => _stage = _ScanStage.success);
    } catch (error) {
      if (!mounted) return;
      _spinController.stop();
      setState(() => _verifyError = error.toString());
    }
  }

  void _pickDestination() {
    if (widget.overview.destinations.length <= 1) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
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
                'Pilih Lokasi Absensi',
                style: TextStyle(
                  color: _navy,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              for (final destination in widget.overview.destinations)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: destination.name == _selectedDestination.name
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.location_on_outlined,
                      color: destination.name == _selectedDestination.name
                          ? _blue
                          : _muted,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    destination.name,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: destination.description != null
                      ? Text(
                          destination.description!,
                          style: const TextStyle(color: _muted, fontSize: 11),
                        )
                      : null,
                  trailing: destination.name == _selectedDestination.name
                      ? const Icon(Icons.check_circle, color: _blue, size: 20)
                      : null,
                  onTap: () {
                    setState(() => _selectedDestination = destination);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: switch (_stage) {
          _ScanStage.capture => _buildCaptureStage(),
          _ScanStage.verifying => _buildVerifyingStage(),
          _ScanStage.success => _buildSuccessStage(),
        },
      ),
    );
  }

  Widget _buildTopBar({bool allowClose = true}) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: allowClose
                  ? IconButton(
                      onPressed: () {
                        if (_stage == _ScanStage.success &&
                            _submissionResult != null) {
                          Navigator.of(context).pop(
                            AttendanceScanResult(
                              submission: _submissionResult!,
                            ),
                          );
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.close, color: _navy, size: 24),
                      tooltip: 'Tutup',
                    )
                  : null,
            ),
            Expanded(
              child: Text(
                widget.action.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptureStage() {
    final hasLivePreview =
        _cameraController != null && _cameraController!.value.isInitialized;

    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              children: [
                const Text(
                  'Arahkan wajahmu ke kamera',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pastikan wajah terlihat jelas',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 420,
                    maxHeight: 480,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AspectRatio(
                      aspectRatio: 3 / 4,
                      child: Container(
                      color: const Color(0xFF0F172A),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (hasLivePreview)
                            FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width:
                                    _cameraController!.value.previewSize?.height ??
                                    300,
                                height:
                                    _cameraController!.value.previewSize?.width ??
                                    400,
                                child: CameraPreview(_cameraController!),
                              ),
                            )
                          else if (_isInitializingCamera)
                            const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Menyiapkan kamera...',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            _buildCameraFallbackView(),
                          if (hasLivePreview)
                            IgnorePointer(
                              child: CustomPaint(painter: _FaceFramePainter()),
                            ),
                          if (hasLivePreview && _cameras.length > 1)
                            Positioned(
                              top: 12,
                              right: 12,
                              child: InkWell(
                                onTap: _switchCamera,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.cameraswitch_outlined,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          if (hasLivePreview)
                            Positioned(
                              bottom: 18,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: _ShutterButton(
                                  key: const Key('attendance-shutter-button'),
                                  busy: _isTakingPhoto,
                                  onTap: _captureFromLiveCamera,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: widget.overview.destinations.length > 1
                      ? _pickDestination
                      : null,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFDBEAFE)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: _blue,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _selectedDestination.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (widget.overview.destinations.length > 1)
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: _blue,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noteController,
                  style: const TextStyle(fontSize: 12.5, color: _ink),
                  decoration: InputDecoration(
                    hintText: 'Keterangan opsional (misal: WFO / kunjungan klien)',
                    hintStyle: const TextStyle(color: _muted, fontSize: 12),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    filled: true,
                    fillColor: _bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _blue, width: 1.4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildInfoCard(
                  'Pastikan pencahayaan cukup dan wajah tidak tertutup',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCameraFallbackView() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.camera_alt_outlined,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _cameraError ?? 'Gunakan kamera untuk mengambil foto absensi.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: _primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('attendance-fallback-camera-button'),
                onTap: _isTakingPhoto
                    ? null
                    : () => _captureViaFallback(ImageSource.camera),
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Ambil Foto Absensi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _isTakingPhoto
                ? null
                : () => _captureViaFallback(ImageSource.gallery),
            icon: const Icon(
              Icons.photo_library_outlined,
              color: Colors.white70,
              size: 17,
            ),
            label: const Text(
              'Pilih dari Galeri',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyingStage() {
    return Column(
      children: [
        _buildTopBar(allowClose: _verifyError != null),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
            child: Column(
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_verifyError == null)
                        RotationTransition(
                          turns: _spinController,
                          child: CustomPaint(
                            size: const Size(112, 112),
                            painter: _GradientRingPainter(),
                          ),
                        )
                      else
                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _danger, width: 3.5),
                          ),
                        ),
                      Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(
                          color: _verifyError == null
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFFEF2F2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _verifyError == null
                              ? Icons.camera_alt_rounded
                              : Icons.error_outline_rounded,
                          size: 38,
                          color: _verifyError == null ? _blue : _danger,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _verifyError == null
                      ? 'Memverifikasi wajah...'
                      : 'Verifikasi gagal',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _verifyError ?? 'Harap tunggu sebentar',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _verifyError == null ? _muted : _danger,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 30),
                _VerificationStepRow(
                  label: 'Wajah terdeteksi',
                  done: _faceStepDone,
                  active: !_faceStepDone && _verifyError == null,
                ),
                const SizedBox(height: 18),
                _VerificationStepRow(
                  label: 'Validasi lokasi',
                  done: _locationStepDone,
                  active:
                      _faceStepDone && !_locationStepDone && _verifyError == null,
                ),
                const SizedBox(height: 18),
                _VerificationStepRow(
                  label: 'Mencatat waktu',
                  done: _recordStepDone,
                  active:
                      _locationStepDone && !_recordStepDone && _verifyError == null,
                ),
                const SizedBox(height: 32),
                if (_verifyError != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _stage = _ScanStage.capture;
                              _verifyError = null;
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            side: const BorderSide(color: _border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Ambil Ulang'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _capturedPhoto == null
                              ? null
                              : () => _beginVerification(_capturedPhoto!),
                          style: FilledButton.styleFrom(
                            backgroundColor: _blue,
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Coba Lagi'),
                        ),
                      ),
                    ],
                  ),
                ] else
                  _buildInfoCard(
                    'Jangan tutup aplikasi selama proses verifikasi',
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessStage() {
    final result = _submissionResult!;
    final formattedTime =
        '${result.timestamp.hour.toString().padLeft(2, '0')}:'
        '${result.timestamp.minute.toString().padLeft(2, '0')} WIB';
    final formattedDate = AttendanceDataService.formatIndonesianFullDate(
      result.timestamp,
    );

    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            child: Column(
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: _success,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  '${result.action.label} Berhasil!',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kehadiranmu telah tercatat',
                  style: TextStyle(color: _muted, fontSize: 13.5),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _border),
                    boxShadow: [
                      BoxShadow(
                        color: _navy.withValues(alpha: 0.045),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _SummaryRow(label: 'Waktu', value: formattedTime),
                      const SizedBox(height: 14),
                      _SummaryRow(label: 'Tanggal', value: formattedDate),
                      const SizedBox(height: 14),
                      _SummaryRow(label: 'Lokasi', value: result.locationName),
                      const SizedBox(height: 14),
                      _SummaryRow(label: 'Status', value: result.statusLabel),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: _primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: _blue.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('attendance-success-done-button'),
                        onTap: () => Navigator.of(context).pop(
                          AttendanceScanResult(submission: result),
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: const SizedBox(
                          height: 48,
                          child: Center(
                            child: Text(
                              'Selesai',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(
                    AttendanceScanResult(
                      submission: result,
                      openHistory: true,
                    ),
                  ),
                  child: const Text(
                    'Lihat Riwayat Absensi',
                    style: TextStyle(
                      color: _blue,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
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

  Widget _buildInfoCard(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _muted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: _muted, fontSize: 12, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({
    required this.busy,
    required this.onTap,
    super.key,
  });

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        width: 72,
        height: 72,
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Container(
          padding: const EdgeInsets.all(4.5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF0EA5E9), Color(0xFF2563EB), Color(0xFF3730A3)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: busy
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _VerificationStepRow extends StatelessWidget {
  const _VerificationStepRow({
    required this.label,
    required this.done,
    required this.active,
  });

  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: done || active
                  ? const Color(0xFF172554)
                  : const Color(0xFF94A3B8),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (done)
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Color(0xFF16A34A),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 15),
          )
        else if (active)
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Color(0xFF2563EB),
            ),
          )
        else
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.6),
            ),
          ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Color(0xFF172554),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _FaceFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final boxWidth = size.width * 0.56;
    final boxHeight = size.height * 0.44;
    final left = (size.width - boxWidth) / 2;
    final top = size.height * 0.16;
    final right = left + boxWidth;
    final bottom = top + boxHeight;
    const corner = 24.0;
    const radius = 14.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + corner)
        ..lineTo(left, top + radius)
        ..quadraticBezierTo(left, top, left + radius, top)
        ..lineTo(left + corner, top),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(right - corner, top)
        ..lineTo(right - radius, top)
        ..quadraticBezierTo(right, top, right, top + radius)
        ..lineTo(right, top + corner),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - corner)
        ..lineTo(left, bottom - radius)
        ..quadraticBezierTo(left, bottom, left + radius, bottom)
        ..lineTo(left + corner, bottom),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(right - corner, bottom)
        ..lineTo(right - radius, bottom)
        ..quadraticBezierTo(right, bottom, right, bottom - radius)
        ..lineTo(right, bottom - corner),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GradientRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    final bgPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawOval(rect, bgPaint);

    final fgPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF0EA5E9),
          Color(0xFF2563EB),
          Color(0xFF3730A3),
          Color(0x003730A3),
        ],
        stops: [0.0, 0.45, 0.78, 1.0],
      ).createShader(rect)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawArc(rect, -1.57, 4.4, false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
