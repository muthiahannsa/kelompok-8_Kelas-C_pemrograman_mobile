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
  final Map<String, List<RatingReply>> _repliesByRatingUid = {};
  final Set<String> _loadingRepliesFor = {};
  final Map<String, String?> _replyErrorByRatingUid = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<Rating> get daftarRating => _daftarRating;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<RatingReply> repliesFor(String ratingUid) =>
      _repliesByRatingUid[ratingUid] ?? const [];

  bool isLoadingReplies(String ratingUid) =>
      _loadingRepliesFor.contains(ratingUid);

  String? replyErrorFor(String ratingUid) => _replyErrorByRatingUid[ratingUid];

  CollectionReference<Map<String, dynamic>> _ratingsCollection(
    String wisataId,
  ) {
    return _firestore.collection('wisata').doc(wisataId).collection('ratings');
  }

  CollectionReference<Map<String, dynamic>> _repliesCollection(
    String wisataId,
    String ratingUid,
  ) {
    return _ratingsCollection(wisataId).doc(ratingUid).collection('replies');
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

  // Mengambil rating milik pengguna yang sedang login
  Rating? get ratingSaya {
    final uid = _auth.currentUser?.uid;

    if (uid == null) return null;

    try {
      return _daftarRating.firstWhere(
        (rating) => rating.uid == uid,
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<RatingReply>> _fetchReplies(
    String wisataId,
    String ratingUid,
  ) async {
    final snapshot = await _repliesCollection(wisataId, ratingUid).get();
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
      _repliesByRatingUid.clear();
      _loadingRepliesFor.clear();
      _replyErrorByRatingUid.clear();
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
            final replies = await _fetchReplies(wisataId, item.uid);
            if (_currentWisataId != wisataId) return;
            _repliesByRatingUid[item.uid] = replies;
            _replyErrorByRatingUid.remove(item.uid);
          } catch (e) {
            if (_currentWisataId != wisataId) return;
            _replyErrorByRatingUid[item.uid] = 'Gagal memuat balasan: $e';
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

  // Mengambil ulang balasan untuk satu ulasan
  Future<void> loadReplies(String wisataId, String ratingUid) async {
    _loadingRepliesFor.add(ratingUid);
    _replyErrorByRatingUid.remove(ratingUid);
    notifyListeners();

    try {
      final replies = await _fetchReplies(wisataId, ratingUid);
      if (_currentWisataId != wisataId) return;
      _repliesByRatingUid[ratingUid] = replies;
    } catch (e) {
      if (_currentWisataId != wisataId) return;
      _replyErrorByRatingUid[ratingUid] = 'Gagal memuat balasan: $e';
    } finally {
      _loadingRepliesFor.remove(ratingUid);
      notifyListeners();
    }
  }

  // Menambahkan atau memperbarui rating pengguna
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

    final ratingRef = _ratingsCollection(wisataId).doc(user.uid);

    try {
      final existingRating = await ratingRef.get();
      final now = DateTime.now();

      final data = Rating(
        uid: user.uid,
        displayName: _resolveDisplayName(user),
        photoURL: _resolvePhotoUrl(user),
        rating: rating,
        ulasan: ulasan.trim(),
        createdAt: existingRating.exists
            ? (existingRating.data()?['createdAt'] as Timestamp?)
                    ?.toDate() ??
                now
            : now,
        updatedAt: now,
      );

      await ratingRef.set(data.toMap());

      await loadRatings(wisataId);
    } catch (e) {
      throw Exception('Gagal menyimpan rating: $e');
    }
  }

  // Menghapus rating pengguna sendiri
  Future<void> deleteRating(String wisataId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    try {
      await _ratingsCollection(wisataId).doc(user.uid).delete();
      _repliesByRatingUid.remove(user.uid);

      await loadRatings(wisataId);
    } catch (e) {
      throw Exception('Gagal menghapus rating: $e');
    }
  }

  // Menambahkan balasan pada ulasan tertentu
  Future<void> submitReply({
    required String wisataId,
    required String ratingUid,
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

      await _repliesCollection(wisataId, ratingUid).add(data.toMap());
      await loadReplies(wisataId, ratingUid);
    } catch (e) {
      throw Exception('Gagal mengirim balasan: $e');
    }
  }

  // Menghapus balasan milik pengguna sendiri
  Future<void> deleteReply({
    required String wisataId,
    required String ratingUid,
    required String replyId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    try {
      await _repliesCollection(wisataId, ratingUid).doc(replyId).delete();
      await loadReplies(wisataId, ratingUid);
    } catch (e) {
      throw Exception('Gagal menghapus balasan: $e');
    }
  }
}
