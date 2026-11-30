import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';
import 'location_service.dart';
import 'routing_service.dart';
import 'wisata_model.dart';

/// Layar Peta & Navigasi berbasis OpenStreetMap + OSRM.
/// Menampilkan lokasi wisata, lokasi pengguna, garis rute, jarak,
/// estimasi waktu perjalanan, dan mode navigasi langsung.
class RouteNavigationScreen extends StatefulWidget {
  const RouteNavigationScreen({super.key, required this.wisata});

  final Wisata wisata;

  @override
  State<RouteNavigationScreen> createState() => _RouteNavigationScreenState();
}

class _RouteNavigationScreenState extends State<RouteNavigationScreen> {
  final MapController _mapController = MapController();

  LatLng? _userLocation;
  RouteResult? _route;
  bool _isLoading = true;
  bool _isNavigating = false;
  bool _permissionDeniedForever = false;
  String? _errorMessage;

  StreamSubscription<LatLng>? _positionSub;
  LatLng? _lastRoutedOrigin;

  LatLng get _destination => LatLng(widget.wisata.lat, widget.wisata.lon);

  @override
  void initState() {
    super.initState();
    _loadLocationAndRoute();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadLocationAndRoute() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _permissionDeniedForever = false;
    });

    final locResult = await LocationService.getCurrentLocation();
    if (!mounted) return;

    if (!locResult.isSuccess) {
      setState(() {
        _isLoading = false;
        _errorMessage = locResult.errorMessage;
        _permissionDeniedForever = locResult.permissionDeniedForever;
      });
      return;
    }

    final userPos = locResult.position!;
    setState(() => _userLocation = userPos);

    await _fetchRouteFrom(userPos, fitCamera: true);
  }

  Future<void> _fetchRouteFrom(LatLng origin, {bool fitCamera = false}) async {
    try {
      final result = await RoutingService.getRoute(
        origin: origin,
        destination: _destination,
      );
      if (!mounted) return;

      setState(() {
        _route = result;
        _lastRoutedOrigin = origin;
        _isLoading = false;
        _errorMessage = null;
      });

      if (fitCamera) {
        _fitRouteBounds(origin, result.points);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _fitRouteBounds(LatLng userPos, List<LatLng> points) {
    final allPoints = <LatLng>[userPos, _destination, ...points];
    if (allPoints.length < 2) return;

    final bounds = LatLngBounds.fromPoints(allPoints);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(48, 120, 48, 250),
        ),
      );
    });
  }

  void _toggleNavigation() {
    if (_isNavigating) {
      _stopNavigation();
    } else {
      _startNavigation();
    }
  }

  void _startNavigation() {
    final currentPos = _userLocation;
    if (currentPos == null) return;

    setState(() => _isNavigating = true);
    _mapController.move(currentPos, 16.5);

    _positionSub?.cancel();
    _positionSub = LocationService.getPositionStream().listen((newPos) {
      if (!mounted) return;
      setState(() => _userLocation = newPos);
      _mapController.move(newPos, 16.5);

      // Hitung ulang rute bila pengguna berpindah cukup jauh (> 40 m)
      final lastOrigin = _lastRoutedOrigin;
      if (lastOrigin == null ||
          LocationService.distanceBetween(lastOrigin, newPos) > 40) {
        _fetchRouteFrom(newPos);
      }
    });
  }

  void _stopNavigation() {
    _positionSub?.cancel();
    _positionSub = null;
    setState(() => _isNavigating = false);

    final userPos = _userLocation;
    final route = _route;
    if (userPos != null && route != null) {
      _fitRouteBounds(userPos, route.points);
    }
  }

  RouteStep? _currentStep() {
    final route = _route;
    final userPos = _userLocation;
    if (route == null || route.steps.isEmpty) return null;
    if (userPos == null) return route.steps.first;

    // Pilih langkah pertama yang masih > 20 m dari posisi user
    for (final step in route.steps) {
      if (LocationService.distanceBetween(userPos, step.location) > 20) {
        return step;
      }
    }
    return route.steps.last;
  }

  @override
  Widget build(BuildContext context) {
    final userPos = _userLocation;
    final route = _route;
    final activeStep = _isNavigating ? _currentStep() : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Rute ke ${widget.wisata.nama}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (userPos != null && route != null)
            IconButton(
              tooltip: 'Lihat seluruh rute',
              icon: const Icon(Icons.fit_screen_rounded),
              onPressed: () => _fitRouteBounds(userPos, route.points),
            ),
          IconButton(
            tooltip: 'Muat ulang rute',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadLocationAndRoute,
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _destination,
              initialZoom: 14,
              minZoom: 3,
              maxZoom: 19,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.wisata_nusantara',
              ),
              if (route != null && route.points.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: route.points,
                      strokeWidth: 5.5,
                      color: AppColors.accent,
                      borderColor: Colors.white,
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Marker lokasi wisata (tujuan)
                  Marker(
                    point: _destination,
                    width: 56,
                    height: 56,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on_rounded,
                      size: 52,
                      color: AppColors.danger,
                    ),
                  ),
                  // Marker lokasi pengguna
                  if (userPos != null)
                    Marker(
                      point: userPos,
                      width: 28,
                      height: 28,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue.shade600,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blue.withValues(alpha: 0.35),
                              blurRadius: 10,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Banner instruksi navigasi aktif
          if (activeStep != null)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(18),
                color: AppColors.accent,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.turn_right_rounded,
                        color: AppColors.accentText,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeStep.instruction,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.accentText,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            if (activeStep.distanceMeters > 0)
                              Text(
                                RouteResult.formatDistance(
                                  activeStep.distanceMeters,
                                ),
                                style: TextStyle(
                                  color: AppColors.accentText
                                      .withValues(alpha: 0.8),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Tombol fokus ke lokasi pengguna
          if (userPos != null)
            Positioned(
              right: 14,
              bottom: 220,
              child: FloatingActionButton.small(
                heroTag: 'center_user_location',
                backgroundColor: AppColors.surfaceElevated,
                foregroundColor: AppColors.accent,
                tooltip: 'Fokus lokasi saya',
                onPressed: () => _mapController.move(userPos, 16),
                child: const Icon(Icons.my_location_rounded),
              ),
            ),

          // Panel informasi rute & tombol navigasi
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.line),
                  boxShadow: AppShadows.floating,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.wisata.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: 'CrimsonText',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.0,
                            color: AppColors.ink,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.wisata.provinsi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_isLoading)
                      const Row(
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Mencari lokasi & rute terbaik...',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      )
                    else if (_errorMessage != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _loadLocationAndRoute,
                                  icon: const Icon(Icons.refresh_rounded, size: 18),
                                  label: const Text('Coba Lagi'),
                                ),
                              ),
                              if (_permissionDeniedForever) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: LocationService.openAppSettings,
                                    child: const Text('Pengaturan'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      )
                    else if (route != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: _RouteMetricTile(
                              icon: Icons.route_rounded,
                              label: 'Jarak',
                              value: route.formattedDistance,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _RouteMetricTile(
                              icon: Icons.schedule_rounded,
                              label: 'Estimasi Waktu',
                              value: route.formattedDuration,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isNavigating ? AppColors.danger : AppColors.accent,
                          foregroundColor: _isNavigating
                              ? Colors.white
                              : AppColors.accentText,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _toggleNavigation,
                        icon: Icon(
                          _isNavigating
                              ? Icons.stop_circle_outlined
                              : Icons.navigation_rounded,
                        ),
                        label: Text(
                          _isNavigating
                              ? 'Hentikan Navigasi'
                              : 'Mulai Navigasi',
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Text(
                      'Peta © OpenStreetMap contributors • Rute OSRM',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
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

class _RouteMetricTile extends StatelessWidget {
  const _RouteMetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
