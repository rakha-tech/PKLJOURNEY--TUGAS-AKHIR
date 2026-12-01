import 'package:geolocator/geolocator.dart';

class LocationCheckResult {
  const LocationCheckResult({
    required this.position,
    required this.distanceMeters,
    required this.isWithinRadius,
  });

  final Position position;
  final double distanceMeters;
  final bool isWithinRadius;
}

class LocationService {
  static const double maxAttendanceRadiusMeters = 5.0;

  /// Memastikan layanan lokasi aktif dan izin diberikan, lalu mengambil koordinat GPS terbaru.
  Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Layanan lokasi (GPS) tidak aktif. Mohon aktifkan GPS perangkat Anda.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception(
          'Izin akses lokasi ditolak. Mohon izinkan akses lokasi untuk melanjutkan.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin akses lokasi ditolak permanen. Mohon aktifkan izin lokasi di pengaturan aplikasi.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
      ),
    );
  }

  /// Menghitung jarak (dalam meter) antara dua titik koordinat.
  double distanceBetween({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  /// Mengecek apakah posisi perangkat saat ini berada dalam radius maksimal [maxMeters] meter
  /// dari lokasi target PKL.
  Future<LocationCheckResult> verifyProximity({
    required double targetLatitude,
    required double targetLongitude,
    double maxMeters = maxAttendanceRadiusMeters,
  }) async {
    final position = await getCurrentPosition();
    final distance = distanceBetween(
      startLatitude: position.latitude,
      startLongitude: position.longitude,
      endLatitude: targetLatitude,
      endLongitude: targetLongitude,
    );

    return LocationCheckResult(
      position: position,
      distanceMeters: distance,
      isWithinRadius: distance <= maxMeters,
    );
  }
}
