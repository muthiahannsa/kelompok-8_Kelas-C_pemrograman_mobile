import 'dart:convert';

import 'package:http/http.dart' as http;

/// Mengonversi koordinat (lat, lon) menjadi alamat terstruktur Indonesia:
/// Jalan (jika ada), Kelurahan/Desa, Kecamatan, Kota/Kabupaten, Provinsi.
class AddressLookup {
  AddressLookup._();

  static final Map<String, String> _cache = {};

  static Future<String?> fromCoordinates({
    required double lat,
    required double lon,
    String fallbackProvinsi = '',
  }) async {
    final key = '${lat.toStringAsFixed(5)},${lon.toStringAsFixed(5)}';
    final cached = _cache[key];
    if (cached != null) return cached;

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': lat.toString(),
        'lon': lon.toString(),
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'id',
      });

      final res = await http.get(
        uri,
        headers: {'User-Agent': 'WisataNusantaraApp/1.0'},
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) return null;

      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return null;
      final addr = body['address'];
      if (addr is! Map<String, dynamic>) return null;

      final formatted = formatAddress(
        addr,
        fallbackProvinsi: fallbackProvinsi,
      );
      if (formatted != null && formatted.isNotEmpty) {
        _cache[key] = formatted;
      }
      return formatted;
    } catch (_) {
      return null;
    }
  }

  static String? formatAddress(
    Map<String, dynamic> addr, {
    String fallbackProvinsi = '',
  }) {
    final jalan = _pick(addr, ['road', 'pedestrian', 'footway', 'path']);
    final kelurahan = _pick(
      addr,
      ['village', 'suburb', 'quarter', 'neighbourhood', 'hamlet'],
    );
    final rawKecamatan = _pick(
      addr,
      ['city_district', 'subdistrict', 'district', 'municipality'],
    );
    final kecamatan = _formatKecamatan(rawKecamatan);
    final kotaKab = _pick(addr, ['city', 'town', 'county', 'regency']);
    final provinsi = _pick(addr, ['state']) ??
        (fallbackProvinsi.trim().isNotEmpty ? fallbackProvinsi.trim() : null);

    final parts = <String>[];
    for (final item in [jalan, kelurahan, kecamatan, kotaKab, provinsi]) {
      if (item == null || item.isEmpty) continue;
      final exists = parts.any((e) => e.toLowerCase() == item.toLowerCase());
      if (!exists) parts.add(item);
    }

    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

  static String? _pick(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final val = map[k];
      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return null;
  }

  static String? _formatKecamatan(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final lower = raw.toLowerCase();
    if (lower.startsWith('kec.') || lower.startsWith('kecamatan ')) {
      return raw;
    }
    return 'Kec. $raw';
  }
}

