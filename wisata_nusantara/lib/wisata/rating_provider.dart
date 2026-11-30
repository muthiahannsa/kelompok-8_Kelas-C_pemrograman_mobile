import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../utils/input_sanitizer.dart';
import 'rating_model.dart';

class RatingProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _currentWisataId;
  List<Rating> _daftarRating = [];

  // Key: ratingId (doc ID Firestore) → replies
  final Map<String, List<RatingReply>> _repliesByRatingId = {};
  final Set<String> _loadingRepliesFor = {};
  final Map<String, String?> _replyErrorByRatingId = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<Rating> get daftarRating => _daftarRating;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<RatingReply> repliesFor(String ratingId) =>
      _repliesByRatingId[ratingId] ?? const [];

  bool isLoadingReplies(String ratingId) =>
      _loadingRepliesFor.contains(ratingId);

  String? replyErrorFor(String ratingId) => _replyErrorByRatingId[ratingId];

  CollectionReference<Map<String, dynamic>> _ratingsCollection(
    String wisataId,
  ) {
    return _firestore.collection('wisata').doc(wisataId).collection('ratings');
  }

  CollectionReference<Map<String, dynamic>> _repliesCollection(
    String wisataId,
    String ratingId,
  ) {
    return _ratingsCollection(wisataId).doc(ratingId).collection('replies');
  }

  String _resolveDisplayName(User user) {
    final cleanName = InputSanitizer.sanitizeName(user.displayName ?? '');
    if (cleanName.isNotEmpty) return cleanName;

    final email = user.email?.trim() ?? '';
    if (email.isNotEmpty) {
      final local = email.split('@').first.trim();
      if (local.isNotEmpty) {
        return local[0].toUpperCase() + local.substring(1);
      }
    }

    return 'Traveler';
  }

  String? _resolvePhotoUrl(User user) {
    final raw = user.photoURL?.trim() ?? '';
    return raw.isEmpty ? null : raw;
  }

  // Menghitung rata-rata rating
  double get rataRataRating {
    if (_daftarRating.isEmpty) return 0;

    final total = _daftarRating.fold<int>(
      0,
      (total, item) => total + item.rating,
    );

    return total / _daftarRating.length;
  }

  // Menghitung jumlah rating
  int get jumlahRating => _daftarRating.length;

  /// Daftar seluruh ulasan milik pengguna yang sedang login.
  List<Rating> get ratingsSaya {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];
    return _daftarRating.where((r) => r.uid == uid).toList();
  }

  /// Ulasan pertama milik pengguna (compat dengan kode lama).
  Rating? get ratingSaya {
    final list = ratingsSaya;
    return list.isEmpty ? null : list.first;
  }

  Future<List<RatingReply>> _fetchReplies(
    String wisataId,
    String ratingId,
  ) async {
    final snapshot = await _repliesCollection(wisataId, ratingId).get();
    final replies = snapshot.docs
        .map((doc) => RatingReply.fromFirestore(doc.id, doc.data()))
        .toList();
    replies.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return replies;
  }

  // Mengambil seluruh rating suatu destinasi wisata beserta balasannya
  Future<void> loadRatings(String wisataId) async {
    if (_currentWisataId != wisataId) {
      _currentWisataId = wisataId;
      _daftarRating = [];
      _repliesByRatingId.clear();
      _loadingRepliesFor.clear();
      _replyErrorByRatingId.clear();
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final snapshot = await _ratingsCollection(wisataId).get();

      if (_currentWisataId != wisataId) return;

      final ratings = snapshot.docs.map((doc) {
        return Rating.fromFirestore(
          doc.id,
          doc.data(),
        );
      }).toList();

      ratings.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      _daftarRating = ratings;

      await Future.wait(
        ratings.map((item) async {
          try {
            final replies = await _fetchReplies(wisataId, item.id);
            if (_currentWisataId != wisataId) return;
            _repliesByRatingId[item.id] = replies;
            _replyErrorByRatingId.remove(item.id);
          } catch (e) {
            if (_currentWisataId != wisataId) return;
            _replyErrorByRatingId[item.id] = 'Gagal memuat balasan: $e';
          }
        }),
      );
    } catch (e) {
      if (_currentWisataId != wisataId) return;
      _errorMessage = 'Gagal mengambil rating: $e';
    } finally {
      if (_currentWisataId == wisataId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // Mengambil ulang balasan untuk satu ulasan berdasarkan ratingId
  Future<void> loadReplies(String wisataId, String ratingId) async {
    _loadingRepliesFor.add(ratingId);
    _replyErrorByRatingId.remove(ratingId);
    notifyListeners();

    try {
      final replies = await _fetchReplies(wisataId, ratingId);
      if (_currentWisataId != wisataId) return;
      _repliesByRatingId[ratingId] = replies;
    } catch (e) {
      if (_currentWisataId != wisataId) return;
      _replyErrorByRatingId[ratingId] = 'Gagal memuat balasan: $e';
    } finally {
      _loadingRepliesFor.remove(ratingId);
      notifyListeners();
    }
  }

  /// Menambahkan ulasan baru. Setiap panggilan membuat dokumen baru
  /// sehingga satu akun dapat memiliki banyak ulasan pada satu wisata.
  Future<void> submitRating({
    required String wisataId,
    required int rating,
    required String ulasan,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (rating < 1 || rating > 5) {
      throw Exception('Rating harus antara 1 sampai 5.');
    }

    if (ulasan.trim().isEmpty) {
      throw Exception('Ulasan tidak boleh kosong.');
    }

    try {
      final now = DateTime.now();

      final data = Rating(
        id: '', // akan diganti oleh Firestore
        uid: user.uid,
        displayName: _resolveDisplayName(user),
        photoURL: _resolvePhotoUrl(user),
        rating: rating,
        ulasan: ulasan.trim(),
        createdAt: now,
        updatedAt: now,
      );

      // .add() selalu membuat dokumen baru dengan ID unik
      await _ratingsCollection(wisataId).add(data.toMap());

      await loadRatings(wisataId);
    } catch (e) {
      throw Exception('Gagal menyimpan rating: $e');
    }
  }

  /// Mengedit ulasan yang sudah ada (berdasarkan ratingId dokumen).
  Future<void> editRating({
    required String wisataId,
    required String ratingId,
    required int rating,
    required String ulasan,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (rating < 1 || rating > 5) {
      throw Exception('Rating harus antara 1 sampai 5.');
    }

    if (ulasan.trim().isEmpty) {
      throw Exception('Ulasan tidak boleh kosong.');
    }

    try {
      final docRef = _ratingsCollection(wisataId).doc(ratingId);
      final existing = await docRef.get();
      if (!existing.exists) {
        throw Exception('Ulasan tidak ditemukan.');
      }

      final now = DateTime.now();
      final createdAt =
          (existing.data()?['createdAt'] as Timestamp?)?.toDate() ?? now;

      final data = Rating(
        id: ratingId,
        uid: user.uid,
        displayName: _resolveDisplayName(user),
        photoURL: _resolvePhotoUrl(user),
        rating: rating,
        ulasan: ulasan.trim(),
        createdAt: createdAt,
        updatedAt: now,
      );

      await docRef.set(data.toMap());
      await loadRatings(wisataId);
    } catch (e) {
      throw Exception('Gagal memperbarui rating: $e');
    }
  }

  /// Menghapus ulasan milik pengguna sendiri berdasarkan ratingId.
  Future<void> deleteRating(String wisataId, String ratingId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    try {
      await _ratingsCollection(wisataId).doc(ratingId).delete();
      _repliesByRatingId.remove(ratingId);

      await loadRatings(wisataId);
    } catch (e) {
      throw Exception('Gagal menghapus rating: $e');
    }
  }

  // Menambahkan balasan pada ulasan tertentu
  Future<void> submitReply({
    required String wisataId,
    required String ratingId,
    required String balasan,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final cleanReply = balasan.trim();
    if (cleanReply.isEmpty) {
      throw Exception('Balasan tidak boleh kosong.');
    }

    try {
      final data = RatingReply(
        id: '',
        uid: user.uid,
        displayName: _resolveDisplayName(user),
        photoURL: _resolvePhotoUrl(user),
        balasan: cleanReply,
        createdAt: DateTime.now(),
      );

      await _repliesCollection(wisataId, ratingId).add(data.toMap());
      await loadReplies(wisataId, ratingId);
    } catch (e) {
      throw Exception('Gagal mengirim balasan: $e');
    }
  }

  // Menghapus balasan milik pengguna sendiri
  Future<void> deleteReply({
    required String wisataId,
    required String ratingId,
    required String replyId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    try {
      await _repliesCollection(wisataId, ratingId).doc(replyId).delete();
      await loadReplies(wisataId, ratingId);
    } catch (e) {
      throw Exception('Gagal menghapus balasan: $e');
    }
  }
}
