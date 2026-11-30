import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Hasil pengambilan lokasi perangkat beserta status izin / error.
class LocationResult {
  const LocationResult({
    this.position,
    this.errorMessage,
    this.permissionDeniedForever = false,
  });

  final LatLng? position;
  final String? errorMessage;
  final bool permissionDeniedForever;

  bool get isSuccess => position != null;
}

/// Layanan lokasi berbasis Geolocator untuk mendapatkan posisi pengguna
/// serta stream pembaruan posisi saat mode navigasi aktif.
class LocationService {
  const LocationService._();

  /// Memeriksa layanan & izin lokasi lalu mengembalikan koordinat pengguna saat ini.
  static Future<LocationResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          errorMessage: 'Layanan lokasi (GPS) nonaktif. Aktifkan GPS perangkat.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationResult(
            errorMessage: 'Izin lokasi ditolak. Izinkan akses lokasi untuk melihat rute.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
          errorMessage:
              'Izin lokasi ditolak permanen. Buka Pengaturan aplikasi untuk mengizinkan lokasi.',
          permissionDeniedForever: true,
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      return LocationResult(
        position: LatLng(pos.latitude, pos.longitude),
      );
    } catch (e) {
      return LocationResult(
        errorMessage: 'Gagal mendapatkan lokasi saat ini: $e',
      );
    }
  }

  /// Stream posisi pengguna secara berkala untuk navigasi real-time.
  static Stream<LatLng> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).map((pos) => LatLng(pos.latitude, pos.longitude));
  }

  /// Menghitung jarak garis lurus (meter) antara dua koordinat.
  static double distanceBetween(LatLng from, LatLng to) {
    return Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
  }

  /// Membuka pengaturan aplikasi jika izin ditolak permanen.
  static Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
