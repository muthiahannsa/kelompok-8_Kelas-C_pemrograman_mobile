import 'package:cloud_firestore/cloud_firestore.dart';

class Rating {
  /// ID dokumen Firestore (auto-generated). Berbeda dari [uid] pengguna.
  final String id;

  /// UID pengguna yang memberi rating (dari Firebase Auth).
  final String uid;
  final String displayName;
  final String? photoURL;
  final int rating;
  final String ulasan;
  final DateTime createdAt;
  final DateTime updatedAt;

  Rating({
    required this.id,
    required this.uid,
    this.displayName = '',
    this.photoURL,
    required this.rating,
    required this.ulasan,
    required this.createdAt,
    required this.updatedAt,
  });

  // Mengubah data Firestore menjadi objek Rating
  // [docId] = ID dokumen Firestore (bisa auto-generated)
  factory Rating.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    final rawName = (data['displayName'] as String?)?.trim() ?? '';
    final rawPhoto = (data['photoURL'] as String?)?.trim() ?? '';

    return Rating(
      id: docId,
      uid: (data['uid'] as String?) ?? docId,
      displayName: rawName,
      photoURL: rawPhoto.isEmpty ? null : rawPhoto,
      rating: (data['rating'] as num?)?.toInt() ?? 0,
      ulasan: data['ulasan'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
    );
  }

  // Mengubah objek Rating menjadi data untuk Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'displayName': displayName,
      'photoURL': photoURL,
      'rating': rating,
      'ulasan': ulasan,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class RatingReply {
  final String id;
  final String uid;
  final String displayName;
  final String? photoURL;
  final String balasan;
  final DateTime createdAt;

  RatingReply({
    required this.id,
    required this.uid,
    this.displayName = '',
    this.photoURL,
    required this.balasan,
    required this.createdAt,
  });

  // Mengubah data Firestore menjadi objek RatingReply
  factory RatingReply.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawName = (data['displayName'] as String?)?.trim() ?? '';
    final rawPhoto = (data['photoURL'] as String?)?.trim() ?? '';

    return RatingReply(
      id: id,
      uid: (data['uid'] as String?) ?? '',
      displayName: rawName,
      photoURL: rawPhoto.isEmpty ? null : rawPhoto,
      balasan: (data['balasan'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
    );
  }

  // Mengubah objek RatingReply menjadi data untuk Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'displayName': displayName,
      'photoURL': photoURL,
      'balasan': balasan,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
