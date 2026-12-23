import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EmployeeLocationTrackingService {
  EmployeeLocationTrackingService._();

  static final instance = EmployeeLocationTrackingService._();

  final isTracking = ValueNotifier(false);
  final errorMessage = ValueNotifier<String?>(null);
  final warningMessage = ValueNotifier<String?>(null);

  StreamSubscription<Position>? _subscription;
  DateTime? _lastRecordedAt;
  int? _employeeId;

  Future<void> start(int employeeId) async {
    if (isTracking.value && _employeeId == employeeId) return;
    await stop();
    errorMessage.value = null;
    warningMessage.value = null;
    try {
      await _requestPermissions();
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Aktifkan layanan lokasi perangkat terlebih dahulu.');
      }

      final settings = switch (defaultTargetPlatform) {
        TargetPlatform.android => AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
          intervalDuration: const Duration(seconds: 10),
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'Pelacakan lokasi aktif',
            notificationText:
                'Lokasi Anda dibagikan kepada admin selama tracking aktif.',
            notificationChannelName: 'Pelacakan lokasi karyawan',
            enableWakeLock: true,
            setOngoing: true,
          ),
        ),
        TargetPlatform.iOS => AppleSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
          activityType: ActivityType.otherNavigation,
          allowBackgroundLocationUpdates: true,
          showBackgroundLocationIndicator: true,
        ),
        _ => throw UnsupportedError(
          'Pelacakan latar hanya didukung pada Android dan iOS.',
        ),
      };

      _employeeId = employeeId;
      _lastRecordedAt = null;
      _subscription = Geolocator.getPositionStream(locationSettings: settings)
          .listen(
            _recordPosition,
            onError: (Object error) {
              errorMessage.value = 'Pembaruan GPS gagal: $error';
              isTracking.value = false;
              _subscription?.cancel();
              _subscription = null;
              _employeeId = null;
            },
            cancelOnError: true,
          );
      isTracking.value = true;
    } catch (error) {
      errorMessage.value = error.toString();
      await stop();
      rethrow;
    }
  }

  Future<void> stop() async {
    final subscription = _subscription;
    _subscription = null;
    _employeeId = null;
    _lastRecordedAt = null;
    isTracking.value = false;
    await subscription?.cancel();
  }

  Future<void> _requestPermissions() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      var whenInUse = await Permission.locationWhenInUse.status;
      if (!whenInUse.isGranted) {
        whenInUse = await Permission.locationWhenInUse.request();
      }
      if (!whenInUse.isGranted) {
        throw StateError('Izin lokasi saat aplikasi digunakan diperlukan.');
      }

      var always = await Permission.locationAlways.status;
      if (!always.isGranted) {
        always = await Permission.locationAlways.request();
      }
      if (!always.isGranted) {
        throw StateError(
          'Pilih izin lokasi "Selalu" di Pengaturan agar tracking tetap '
          'berjalan saat aplikasi di latar.',
        );
      }
      return;
    }

    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError(
        'Pelacakan lokasi hanya didukung pada Android dan iOS.',
      );
    }

    var location = await Geolocator.checkPermission();
    if (location == LocationPermission.denied) {
      location = await Geolocator.requestPermission();
    }
    if (location == LocationPermission.denied ||
        location == LocationPermission.deniedForever) {
      throw StateError('Izin lokasi diperlukan untuk memulai tracking.');
    }

    try {
      var notifications = await Permission.notification.status;
      if (!notifications.isGranted) {
        notifications = await Permission.notification.request();
      }
      if (!notifications.isGranted) {
        throw StateError(
          'Izin notifikasi diperlukan agar status tracking latar terlihat.',
        );
      }
    } on MissingPluginException {
      warningMessage.value =
          'Izin notifikasi belum dapat diperiksa. Tracking tetap berjalan, '
          'tetapi notifikasi mungkin tidak terlihat sampai aplikasi dipasang '
          'ulang dengan build terbaru.';
    }
  }

  Future<void> _recordPosition(Position position) async {
    final employeeId = _employeeId;
    if (employeeId == null) return;
    final recordedAt = DateTime.now();
    final lastRecordedAt = _lastRecordedAt;
    if (lastRecordedAt != null &&
        recordedAt.difference(lastRecordedAt) < const Duration(seconds: 10)) {
      return;
    }
    try {
      await Supabase.instance.client.from('tbl_tracking_lokasi').insert({
        'id_karyawan': employeeId,
        'tanggal': _dateKey(recordedAt),
        'waktu': _timeKey(recordedAt),
        'latitude': double.parse(position.latitude.toStringAsFixed(7)),
        'longitude': double.parse(position.longitude.toStringAsFixed(7)),
        'keterangan': 'Lokasi real-time',
      });
      _lastRecordedAt = recordedAt;
      errorMessage.value = null;
    } catch (error) {
      errorMessage.value = 'Gagal menyimpan titik GPS: $error';
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _timeKey(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}:'
      '${date.second.toString().padLeft(2, '0')}';
}
