import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Satu langkah instruksi belokan dari OSRM.
class RouteStep {
  const RouteStep({
    required this.instruction,
    required this.distanceMeters,
    required this.location,
  });

  final String instruction;
  final double distanceMeters;
  final LatLng location;
}

/// Hasil rute perjalanan dari OSRM (titik polyline, jarak, durasi, dan langkah).
class RouteResult {
  const RouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    this.steps = const [],
  });

  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final List<RouteStep> steps;

  String get formattedDistance => formatDistance(distanceMeters);
  String get formattedDuration => formatDuration(durationSeconds);

  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000;
    return '${km.toStringAsFixed(km >= 100 ? 0 : 1)} km';
  }

  static String formatDuration(double seconds) {
    final totalMinutes = (seconds / 60).round();
    if (totalMinutes < 1) return '< 1 mnt';
    if (totalMinutes < 60) return '$totalMinutes mnt';
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (mins == 0) return '$hours jam';
    return '$hours jam $mins mnt';
  }
}

/// Layanan routing gratis menggunakan OSRM (Open Source Routing Machine).
class RoutingService {
  const RoutingService._();

  static const String _osrmHost = 'router.project-osrm.org';

  /// Mengambil rute berkendara dari [origin] ke [destination] melalui OSRM.
  static Future<RouteResult> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final coordinates =
        '${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}';
    final uri = Uri.https(
      _osrmHost,
      '/route/v1/driving/$coordinates',
      {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'true',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Layanan rute mengembalikan status ${response.statusCode}.');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    if (json['code'] != 'Ok') {
      throw Exception('Rute tidak ditemukan (${json['code'] ?? 'unknown'}).');
    }

    final routes = json['routes'] as List<dynamic>? ?? [];
    if (routes.isEmpty) {
      throw Exception('Tidak ada rute yang tersedia menuju destinasi ini.');
    }

    final route = routes.first as Map<String, dynamic>;
    final geometry = route['geometry'] as Map<String, dynamic>;
    final rawCoords = geometry['coordinates'] as List<dynamic>;

    final points = rawCoords.map((coord) {
      final pair = coord as List<dynamic>;
      return LatLng(
        (pair[1] as num).toDouble(),
        (pair[0] as num).toDouble(),
      );
    }).toList();

    final steps = <RouteStep>[];
    final legs = route['legs'] as List<dynamic>? ?? [];
    if (legs.isNotEmpty) {
      final firstLeg = legs.first as Map<String, dynamic>;
      final rawSteps = firstLeg['steps'] as List<dynamic>? ?? [];
      for (final item in rawSteps) {
        final step = item as Map<String, dynamic>;
        final maneuver = step['maneuver'] as Map<String, dynamic>? ?? {};
        final loc = maneuver['location'] as List<dynamic>? ?? [];
        if (loc.length < 2) continue;

        final type = (maneuver['type'] as String? ?? '').toLowerCase();
        final modifier = (maneuver['modifier'] as String? ?? '').toLowerCase();
        final roadName = (step['name'] as String? ?? '').trim();

        steps.add(
          RouteStep(
            instruction: _formatInstruction(type, modifier, roadName),
            distanceMeters: (step['distance'] as num?)?.toDouble() ?? 0,
            location: LatLng(
              (loc[1] as num).toDouble(),
              (loc[0] as num).toDouble(),
            ),
          ),
        );
      }
    }

    return RouteResult(
      points: points,
      distanceMeters: (route['distance'] as num).toDouble(),
      durationSeconds: (route['duration'] as num).toDouble(),
      steps: steps,
    );
  }

  static String _formatInstruction(String type, String modifier, String road) {
    final arah = switch (modifier) {
      'left' => 'Belok kiri',
      'right' => 'Belok kanan',
      'slight left' => 'Ambil kiri',
      'slight right' => 'Ambil kanan',
      'sharp left' => 'Belok tajam ke kiri',
      'sharp right' => 'Belok tajam ke kanan',
      'uturn' => 'Putar balik',
      'straight' => 'Lurus terus',
      _ => '',
    };

    if (type == 'arrive') {
      return 'Anda tiba di tujuan';
    }
    if (type == 'depart') {
      return road.isEmpty ? 'Mulai perjalanan' : 'Mulai di $road';
    }
    if (arah.isNotEmpty) {
      return road.isEmpty ? arah : '$arah ke $road';
    }
    return road.isEmpty ? 'Ikuti jalur rute' : 'Ikuti $road';
  }
}
