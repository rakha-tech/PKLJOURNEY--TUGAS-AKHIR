import 'package:flutter_test/flutter_test.dart';
import 'package:pkljourney/services/admin_service.dart';
import 'package:pkljourney/services/location_service.dart';
import 'package:pkljourney/services/student_service.dart';

void main() {
  group('Placement & StudentPlacementInfo coordinates', () {
    test('Placement.fromMap parses latitude and longitude', () {
      final placement = Placement.fromMap({
        'placement_id': 'p1',
        'company_name': 'PT Teknologi Nusantara',
        'company_address': 'Jl. Sudirman No. 1',
        'latitude': -6.208763,
        'longitude': 106.845599,
      });

      expect(placement.hasCoordinates, isTrue);
      expect(placement.latitude, -6.208763);
      expect(placement.longitude, 106.845599);
    });

    test('Placement.fromMap handles missing coordinates gracefully', () {
      final placement = Placement.fromMap({
        'placement_id': 'p2',
        'company_name': 'PT Tanpa Koordinat',
      });

      expect(placement.hasCoordinates, isFalse);
      expect(placement.latitude, isNull);
      expect(placement.longitude, isNull);
    });

    test('StudentPlacementInfo.fromMap parses placement coordinates', () {
      final info = StudentPlacementInfo.fromMap({
        'placements': {
          'company_name': 'PT Teknologi Nusantara',
          'company_address': 'Jl. Sudirman No. 1',
          'latitude': -6.208763,
          'longitude': 106.845599,
        },
        'teacher': {'full_name': 'Bu Sari', 'email': 'sari@sch.id'},
        'mentor': {'full_name': 'Pak Budi', 'email': 'budi@pt.co.id'},
      });

      expect(info.hasCoordinates, isTrue);
      expect(info.latitude, -6.208763);
      expect(info.longitude, 106.845599);
    });
  });

  group('LocationService 5-meter geofence', () {
    final locationService = LocationService();

    test('maxAttendanceRadiusMeters is 5.0 meters', () {
      expect(LocationService.maxAttendanceRadiusMeters, 5.0);
    });

    test('calculates distance within 5m and outside 5m accurately', () {
      const baseLat = -6.208763;
      const baseLng = 106.845599;

      // ~3.3 meters north (0.00003 deg lat ~ 3.33m)
      final nearDistance = locationService.distanceBetween(
        startLatitude: baseLat,
        startLongitude: baseLng,
        endLatitude: baseLat + 0.00003,
        endLongitude: baseLng,
      );
      expect(nearDistance, lessThanOrEqualTo(5.0));

      // ~11.1 meters north (0.0001 deg lat ~ 11.1m)
      final farDistance = locationService.distanceBetween(
        startLatitude: baseLat,
        startLongitude: baseLng,
        endLatitude: baseLat + 0.0001,
        endLongitude: baseLng,
      );
      expect(farDistance, greaterThan(5.0));
    });
  });
}
