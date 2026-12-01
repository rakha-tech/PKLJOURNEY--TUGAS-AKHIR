import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../services/location_service.dart';
import '../theme/app_theme.dart';

class MapLocationPickerScreen extends StatefulWidget {
  const MapLocationPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.companyName,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? companyName;

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  static const _defaultCenter = LatLng(-6.200000, 106.816666);

  final _mapController = MapController();
  final _searchController = TextEditingController();
  final _locationService = LocationService();

  late LatLng _selectedPoint;
  double _currentZoom = 17.5;
  bool _locating = false;
  bool _searching = false;
  List<_SearchPlaceResult> _searchResults = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _selectedPoint = LatLng(
        widget.initialLatitude!,
        widget.initialLongitude!,
      );
      _currentZoom = 18.0;
    } else {
      _selectedPoint = _defaultCenter;
      _currentZoom = 15.0;
      // Coba pusatkan peta ke lokasi pengguna saat ini jika izin tersedia.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _locateMe(silent: true);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _locateMe({bool silent = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final pos = await _locationService.getCurrentPosition();
      if (!mounted) return;
      final point = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _selectedPoint = point;
        _currentZoom = 18.5;
        _locating = false;
      });
      _mapController.move(point, _currentZoom);
    } catch (e) {
      if (!mounted) return;
      setState(() => _locating = false);
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _searchPlace() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _searchResults = [];
    });

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'json',
        'limit': '5',
      });
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'com.example.pkljourney/1.0'},
      );
      if (!mounted) return;
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        final parsed = list
            .map((e) {
              final m = e as Map<String, dynamic>;
              final lat = double.tryParse(m['lat']?.toString() ?? '');
              final lon = double.tryParse(m['lon']?.toString() ?? '');
              final name = m['display_name']?.toString() ?? '';
              if (lat == null || lon == null) return null;
              return _SearchPlaceResult(
                displayName: name,
                point: LatLng(lat, lon),
              );
            })
            .whereType<_SearchPlaceResult>()
            .toList();
        setState(() {
          _searchResults = parsed;
          _searching = false;
        });
        if (parsed.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Lokasi tidak ditemukan. Coba kata kunci lain.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        setState(() => _searching = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _searching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mencari alamat. Periksa koneksi internet.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _selectSearchResult(_SearchPlaceResult result) {
    setState(() {
      _selectedPoint = result.point;
      _currentZoom = 18.0;
      _searchResults = [];
    });
    _mapController.move(result.point, _currentZoom);
  }

  void _zoomBy(double delta) {
    final nextZoom = (_currentZoom + delta).clamp(3.0, 20.0);
    setState(() => _currentZoom = nextZoom);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.companyName != null &&
            widget.companyName!.trim().isNotEmpty)
        ? 'Titik Lokasi: ${widget.companyName}'
        : 'Pilih Titik Lokasi PKL';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        elevation: 0.5,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPoint,
              initialZoom: _currentZoom,
              maxZoom: 20,
              minZoom: 3,
              onTap: (_, point) {
                setState(() {
                  _selectedPoint = point;
                  _searchResults = [];
                });
              },
              onPositionChanged: (camera, _) {
                _currentZoom = camera.zoom;
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.pkljourney',
              ),
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _selectedPoint,
                    radius: LocationService.maxAttendanceRadiusMeters,
                    useRadiusInMeter: true,
                    color: AppColors.maroon.withValues(alpha: 0.2),
                    borderColor: AppColors.maroon,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPoint,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_pin,
                      color: AppColors.maroon,
                      size: 48,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Search Bar & Results
          Positioned(
            top: 12,
            left: 14,
            right: 14,
            child: Column(
              children: [
                Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.white,
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchPlace(),
                    decoration: InputDecoration(
                      hintText: 'Cari nama tempat atau alamat...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.maroon,
                      ),
                      suffixIcon: _searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.maroon,
                                ),
                              ),
                            )
                          : IconButton(
                              onPressed: _searchPlace,
                              icon: const Icon(
                                Icons.arrow_forward_rounded,
                                color: AppColors.maroon,
                              ),
                            ),
                    ),
                  ),
                ),
                if (_searchResults.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.white,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 210),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (ctx, idx) {
                          final item = _searchResults[idx];
                          return ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.place_outlined,
                              color: AppColors.maroon,
                              size: 20,
                            ),
                            title: Text(
                              item.displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onTap: () => _selectSearchResult(item),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Map Controls (Zoom & Locate Me)
          Positioned(
            right: 14,
            bottom: 205,
            child: Column(
              children: [
                _MapCircleButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Perbesar',
                  onTap: () => _zoomBy(1),
                ),
                const SizedBox(height: 8),
                _MapCircleButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Perkecil',
                  onTap: () => _zoomBy(-1),
                ),
                const SizedBox(height: 8),
                _MapCircleButton(
                  icon: _locating ? null : Icons.my_location_rounded,
                  tooltip: 'Gunakan Lokasi Saat Ini',
                  onTap: _locating ? null : () => _locateMe(),
                  child: _locating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.maroon,
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),

          // Bottom Confirmation Card
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ketuk pada peta untuk menandai titik lokasi tempat PKL.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.cream,
                            child: Icon(
                              Icons.pin_drop_rounded,
                              color: AppColors.maroon,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lat: ${_selectedPoint.latitude.toStringAsFixed(6)}, '
                                  'Lng: ${_selectedPoint.longitude.toStringAsFixed(6)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Batas radius presensi murid: maks. ${LocationService.maxAttendanceRadiusMeters.toInt()} meter',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.green,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context, _selectedPoint),
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Gunakan Titik Lokasi Ini'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchPlaceResult {
  const _SearchPlaceResult({
    required this.displayName,
    required this.point,
  });

  final String displayName;
  final LatLng point;
}

class _MapCircleButton extends StatelessWidget {
  const _MapCircleButton({
    this.icon,
    required this.tooltip,
    required this.onTap,
    this.child,
  });

  final IconData? icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 3,
      shape: const CircleBorder(),
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: child ??
                  Icon(
                    icon,
                    color: AppColors.maroon,
                    size: 22,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
