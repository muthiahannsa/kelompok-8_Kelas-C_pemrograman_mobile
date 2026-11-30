import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data rencana perjalanan yang tersimpan di
/// `users/{uid}/trips/{tripId}`.
class TripPlan {
  static const int maxDestinasi = 20;
  static const int maxNamaLength = 40;

  final String id;
  final String nama;
  final String provinsi;
  final List<String> destinasiIds;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TripPlan({
    required this.id,
    required this.nama,
    required this.provinsi,
    this.destinasiIds = const [],
    this.createdAt,
    this.updatedAt,
  });

  /// Normalisasi nama provinsi agar perbandingan tidak sensitif terhadap
  /// huruf besar/kecil maupun spasi di tepi.
  static String normalisasiProvinsi(String value) {
    return value.trim().toLowerCase();
  }

  /// Memeriksa apakah provinsi destinasi cocok dengan provinsi perjalanan.
  bool cocokProvinsi(String provinsiWisata) {
    return normalisasiProvinsi(provinsi) == normalisasiProvinsi(provinsiWisata);
  }

  TripPlan copyWith({
    String? id,
    String? nama,
    String? provinsi,
    List<String>? destinasiIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TripPlan(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      provinsi: provinsi ?? this.provinsi,
      destinasiIds: destinasiIds ?? this.destinasiIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory TripPlan.fromFirestore(String id, Map<String, dynamic> data) {
    final rawIds = data['destinasiIds'] as List<dynamic>? ?? const [];
    final ids = <String>[];
    final seen = <String>{};

    for (final item in rawIds) {
      final value = item?.toString().trim() ?? '';
      if (value.isNotEmpty && seen.add(value)) {
        ids.add(value);
        if (ids.length >= maxDestinasi) break;
      }
    }

    return TripPlan(
      id: id,
      nama: (data['nama'] as String? ?? '').trim(),
      provinsi: (data['provinsi'] as String? ?? '').trim(),
      destinasiIds: ids,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'provinsi': provinsi,
      'destinasiIds': destinasiIds,
    };
  }
}
