import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/location_service.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

class CompanySupervisorInfo {
  const CompanySupervisorInfo({
    required this.title,
    required this.name,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
    this.onContact,
  });

  final String title;
  final String name;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;
  final VoidCallback? onContact;
}

Future<void> showCompanyDetailSheet(
  BuildContext context, {
  required String companyName,
  String? companyAddress,
  double? latitude,
  double? longitude,
  List<CompanySupervisorInfo> supervisors = const [],
}) {
  final hasAddress =
      companyAddress != null && companyAddress.trim().isNotEmpty;
  final hasCoordinates = latitude != null && longitude != null;

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.business_rounded,
                    color: AppColors.maroon,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        companyName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const InfoPill(
                        label: 'TEMPAT PRAKTIK PKL',
                        color: AppColors.paleGreen,
                        textColor: AppColors.green,
                        icon: Icons.verified_rounded,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  tooltip: 'Tutup',
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Alamat & Lokasi
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ALAMAT PERUSAHAAN',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: AppColors.taupe,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 17,
                                color: AppColors.maroon,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  hasAddress
                                      ? companyAddress.trim()
                                      : 'Alamat perusahaan belum ditambahkan oleh Admin.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.45,
                                    color: hasAddress
                                        ? AppColors.ink
                                        : AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'TITIK LOKASI PRESENSI',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: AppColors.taupe,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (hasCoordinates) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                height: 165,
                                width: double.infinity,
                                child: IgnorePointer(
                                  child: FlutterMap(
                                    options: MapOptions(
                                      initialCenter: LatLng(
                                        latitude,
                                        longitude,
                                      ),
                                      initialZoom: 18,
                                      interactionOptions:
                                          const InteractionOptions(
                                        flags: InteractiveFlag.none,
                                      ),
                                    ),
                                    children: [
                                      TileLayer(
                                        urlTemplate:
                                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                        userAgentPackageName:
                                            'com.example.pkljourney',
                                      ),
                                      CircleLayer(
                                        circles: [
                                          CircleMarker(
                                            point: LatLng(latitude, longitude),
                                            radius: LocationService
                                                .maxAttendanceRadiusMeters,
                                            useRadiusInMeter: true,
                                            color: AppColors.maroon
                                                .withValues(alpha: 0.2),
                                            borderColor: AppColors.maroon,
                                            borderStrokeWidth: 2,
                                          ),
                                        ],
                                      ),
                                      MarkerLayer(
                                        markers: [
                                          Marker(
                                            point: LatLng(latitude, longitude),
                                            width: 40,
                                            height: 40,
                                            alignment: Alignment.topCenter,
                                            child: const Icon(
                                              Icons.location_pin,
                                              color: AppColors.maroon,
                                              size: 40,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Koordinat: ${latitude.toStringAsFixed(6)}, '
                              '${longitude.toStringAsFixed(6)}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Radius maksimal presensi: ${LocationService.maxAttendanceRadiusMeters.toInt()} meter dari titik ini',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.green,
                              ),
                            ),
                          ] else ...[
                            const Row(
                              children: [
                                Icon(
                                  Icons.location_off_outlined,
                                  size: 16,
                                  color: AppColors.amber,
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Titik lokasi peta belum diatur oleh Admin.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.amber,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (supervisors.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.paper,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'PEMBIMBING PKL',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: AppColors.taupe,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < supervisors.length; i++) ...[
                              if (i > 0) const Divider(height: 18),
                              _DetailSupervisorRow(
                                info: supervisors[i],
                                onCloseSheet: () =>
                                    Navigator.of(sheetContext).pop(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DetailSupervisorRow extends StatelessWidget {
  const _DetailSupervisorRow({
    required this.info,
    required this.onCloseSheet,
  });

  final CompanySupervisorInfo info;
  final VoidCallback onCloseSheet;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                info.title,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: info.accentColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                info.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                info.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        if (info.onContact != null) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              onCloseSheet();
              info.onContact!();
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: info.bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Hubungi',
                style: TextStyle(
                  color: info.accentColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
