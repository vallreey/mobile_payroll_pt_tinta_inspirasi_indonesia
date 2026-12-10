import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  final String message;
  LocationException(this.message);
  @override
  String toString() => message;
}

class LocationService {
  /// Ambil posisi GPS saat ini; melempar [LocationException] bila gagal.
  static Future<Position> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException('GPS tidak aktif. Aktifkan lokasi lalu coba lagi.');
    }
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied) {
      throw LocationException('Izin lokasi ditolak.');
    }
    if (izin == LocationPermission.deniedForever) {
      throw LocationException(
          'Izin lokasi ditolak permanen. Aktifkan di Pengaturan > Aplikasi.');
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } catch (_) {
      throw LocationException('Lokasi tidak berhasil didapat. Coba lagi.');
    }
  }
}
