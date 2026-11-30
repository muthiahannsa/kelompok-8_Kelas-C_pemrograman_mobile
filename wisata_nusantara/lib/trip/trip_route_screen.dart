import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../wisata/wisata_model.dart';
import '../wisata/wisata_provider.dart';
import '../wisata/wisata_widgets.dart';
import 'trip_actions.dart';
import 'trip_model.dart';
import 'trip_provider.dart';

/// Halaman Rute Perjalanan: menampilkan peta OpenStreetMap dengan marker
/// bernomor + label, garis rute OSRM (atau garis lurus saat offline),
/// estimasi jarak & waktu tempuh, dan tombol navigasi Google Maps.
class TripRouteScreen extends StatefulWidget {
  const TripRouteScreen({super.key, required this.tripId});

  final String tripId;

  @override
  State<TripRouteScreen> createState() => _TripRouteScreenState();
}

class _TripRouteScreenState extends State<TripRouteScreen> {
  final MapController _mapController = MapController();

  List<LatLng> _routePoints = [];
  double _distanceMeters = 0;
  double _durationSeconds = 0;
  bool _isLoading = true;
  bool _isFallbackRoute = false;
  String? _loadedSignature;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  List<Wisata> _resolveDestinations(
    TripPlan? trip,
    WisataProvider wisataProvider,
  ) {
    if (trip == null) return const [];
    final byId = {for (final w in wisataProvider.daftarWisata) w.id: w};
    return [
      for (final id in trip.destinasiIds)
        if (byId[id] != null) byId[id]!,
    ];
  }

  String _signature(List<Wisata> destinations) {
    return destinations.map((w) => '${w.id}:${w.lat},${w.lon}').join('|');
  }

  Future<void> _loadRoute(List<Wisata> destinations) async {
    if (destinations.isEmpty) {
      if (!mounted) return;
      setState(() {
        _routePoints = const [];
        _distanceMeters = 0;
        _durationSeconds = 0;
        _isLoading = false;
        _isFallbackRoute = false;
      });
      return;
    }

    final coords = [for (final w in destinations) LatLng(w.lat, w.lon)];

    if (coords.length == 1) {
      if (!mounted) return;
      setState(() {
        _routePoints = coords;
        _distanceMeters = 0;
        _durationSeconds = 0;
        _isLoading = false;
        _isFallbackRoute = false;
      });
      _fitCamera(coords);
      return;
    }

    setState(() {
      _isLoading = true;
      _isFallbackRoute = false;
    });

    try {
      final pathCoords =
          coords.map((p) => '${p.longitude},${p.latitude}').join(';');
      final uri = Uri.https(
        'router.project-osrm.org',
        '/route/v1/driving/$pathCoords',
        {
          'overview': 'full',
          'geometries': 'geojson',
        },
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw Exception('Status OSRM ${response.statusCode}');
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['code'] != 'Ok') {
        throw Exception('Kode OSRM ${json['code']}');
      }

      final routes = json['routes'] as List<dynamic>? ?? const [];
      if (routes.isEmpty) {
        throw Exception('Rute kosong');
      }

      final route = routes.first as Map<String, dynamic>;
      final geometry = route['geometry'] as Map<String, dynamic>;
      final rawCoords = geometry['coordinates'] as List<dynamic>;

      final parsedPoints = rawCoords.map((item) {
        final pair = item as List<dynamic>;
        return LatLng(
          (pair[1] as num).toDouble(),
          (pair[0] as num).toDouble(),
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _routePoints = parsedPoints.isNotEmpty ? parsedPoints : coords;
        _distanceMeters = (route['distance'] as num).toDouble();
        _durationSeconds = (route['duration'] as num).toDouble();
        _isLoading = false;
        _isFallbackRoute = false;
      });
      _fitCamera([...coords, ..._routePoints]);
    } catch (_) {
      // Fallback: garis lurus antar titik menggunakan latlong2 Distance
      const distanceCalc = Distance();
      var totalMeters = 0.0;
      for (var i = 0; i < coords.length - 1; i++) {
        totalMeters += distanceCalc.as(
          LengthUnit.Meter,
          coords[i],
          coords[i + 1],
        );
      }

      // Perkiraan kasar kecepatan rata-rata darat 35 km/jam
      final roughSeconds = totalMeters / (35000 / 3600);

      if (!mounted) return;
      setState(() {
        _routePoints = coords;
        _distanceMeters = totalMeters;
        _durationSeconds = roughSeconds;
        _isLoading = false;
        _isFallbackRoute = true;
      });
      _fitCamera(coords);
    }
  }

  void _fitCamera(List<LatLng> points) {
    if (points.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (points.length == 1) {
        _mapController.move(points.first, 14);
        return;
      }
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.fromLTRB(56, 120, 56, 250),
        ),
      );
    });
  }

  String _formatJarak(double meters) {
    if (meters < 1000) {
      return '± ${meters.round()} m';
    }
    final km = meters / 1000;
    return '± ${km.toStringAsFixed(km >= 100 ? 0 : 1)} km';
  }

  String _formatDurasi(double seconds) {
    final totalMenit = (seconds / 60).round();
    if (totalMenit < 1) return '± 1 menit';
    if (totalMenit < 60) return '± $totalMenit menit';
    final jam = totalMenit ~/ 60;
    final sisaMenit = totalMenit % 60;
    if (sisaMenit == 0) return '± $jam jam';
    return '± $jam jam $sisaMenit menit';
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<TripProvider>().getById(widget.tripId);
    final wisataProvider = context.watch<WisataProvider>();
    final destinations = _resolveDestinations(trip, wisataProvider);
    final textTheme = Theme.of(context).textTheme;

    final sig = _signature(destinations);
    if (_loadedSignature != sig) {
      _loadedSignature = sig;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadRoute(destinations);
      });
    }

    if (trip == null || destinations.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          leading: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Center(
              child: GlassCircleButton(
                icon: Icons.arrow_back_ios_new_rounded,
                tooltip: 'Kembali',
                size: 40,
                iconSize: 18,
                onTap: () => Navigator.pop(context),
              ),
            ),
          ),
          title: const Text('Rute Perjalanan'),
        ),
        body: AmbientBackground(
          child: EmptyState(
            icon: Icons.route_outlined,
            title: 'Rute belum tersedia',
            subtitle: 'Tambahkan destinasi terlebih dahulu untuk melihat rute.',
            actionLabel: 'Kembali',
            onAction: () => Navigator.pop(context),
          ),
        ),
      );
    }

    final initialCenter = LatLng(destinations.first.lat, destinations.first.lon);
    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 12,
              minZoom: 3,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.wisata_nusantara',
              ),
              if (_routePoints.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5,
                      color: AppColors.accent,
                      borderColor: AppColors.deepForest,
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  for (var i = 0; i < destinations.length; i++)
                    Marker(
                      point: LatLng(
                        destinations[i].lat,
                        destinations[i].lon,
                      ),
                      width: 170,
                      height: 64,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Text(
                              destinations[i].nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.deepForest,
                                width: 2,
                              ),
                              boxShadow: AppShadows.neonGlow,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: AppColors.accentText,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Header kaca mengambang: kembali + judul "Rute Perjalanan" + fit
          Positioned(
            top: topPadding + 10,
            left: AppSpacing.edge,
            right: AppSpacing.edge,
            child: Row(
              children: [
                GlassCircleButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Kembali',
                  fillColor: AppColors.surface.withValues(alpha: 0.85),
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassDarkPanel(
                    radius: AppRadii.pill,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    child: Text(
                      'Rute Perjalanan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GlassCircleButton(
                  icon: Icons.fit_screen_rounded,
                  tooltip: 'Sesuaikan kamera',
                  fillColor: AppColors.surface.withValues(alpha: 0.85),
                  onTap: () => _fitCamera([
                    for (final w in destinations) LatLng(w.lat, w.lon),
                    ..._routePoints,
                  ]),
                ),
              ],
            ),
          ),

          // Kartu info jarak, estimasi waktu, dan tombol Mulai Navigasi
          Positioned(
            left: AppSpacing.edge,
            right: AppSpacing.edge,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: GlassDarkPanel(
                radius: AppRadii.cardLarge,
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      trip.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Menghitung rute perjalanan...',
                              style: TextStyle(
                                color: AppColors.body,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.route_rounded,
                            size: 16,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _formatJarak(_distanceMeters),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '•',
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ),
                          const Icon(
                            Icons.schedule_rounded,
                            size: 16,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _formatDurasi(_durationSeconds),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                      if (_isFallbackRoute) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              size: 14,
                              color: AppColors.muted,
                            ),
                            const SizedBox(width: 6),
                            const Flexible(
                              child: Text(
                                'Rute jalan belum tersedia',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => _loadRoute(destinations),
                              child: const Text(
                                'Muat ulang',
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () => launchTripGoogleMapsNavigation(
                        context,
                        destinations,
                      ),
                      icon: const Icon(Icons.navigation_rounded, size: 19),
                      label: const Text('Mulai Navigasi'),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Peta © OpenStreetMap contributors',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 10.5),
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
