import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../wisata/wisata_model.dart';
import 'trip_model.dart';

/// Provider state rencana perjalanan pengguna (`users/{uid}/trips`).
class TripProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<TripPlan> _trips = [];
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _tripsSub;

  TripProvider() {
    _authSub = _auth.authStateChanges().listen((user) {
      _listenTrips(user?.uid);
    });
  }

  List<TripPlan> get trips => _trips;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  TripPlan? getById(String id) {
    for (final trip in _trips) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  CollectionReference<Map<String, dynamic>>? _userTripsRef(String? uid) {
    if (uid == null || uid.isEmpty) return null;
    return _firestore.collection('users').doc(uid).collection('trips');
  }

  void _listenTrips(String? uid) {
    _tripsSub?.cancel();
    _trips = [];
    _errorMessage = null;

    final ref = _userTripsRef(uid);
    if (ref == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _tripsSub = ref.orderBy('updatedAt', descending: true).snapshots().listen(
      (snapshot) {
        _trips = snapshot.docs
            .map((doc) => TripPlan.fromFirestore(doc.id, doc.data()))
            .toList();
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        _errorMessage = 'Gagal memuat rencana perjalanan: $error';
        notifyListeners();
      },
    );
  }

  /// Memuat ulang langganan data perjalanan saat terjadi error.
  void muatUlang() {
    _listenTrips(_auth.currentUser?.uid);
  }

  String _requireUid() {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }
    return user.uid;
  }

  /// Membuat rencana perjalanan baru yang terkunci pada satu [provinsi].
  Future<TripPlan> buatPerjalanan({
    required String nama,
    required String provinsi,
  }) async {
    final uid = _requireUid();
    final namaBersih = nama.trim();
    final provinsiBersih = provinsi.trim();

    if (namaBersih.isEmpty) {
      throw Exception('Nama perjalanan wajib diisi.');
    }
    if (namaBersih.length > TripPlan.maxNamaLength) {
      throw Exception(
        'Nama perjalanan maksimal ${TripPlan.maxNamaLength} karakter.',
      );
    }
    if (provinsiBersih.isEmpty) {
      throw Exception('Provinsi perjalanan wajib dipilih.');
    }

    final ref = _userTripsRef(uid)!;
    final docRef = ref.doc();

    try {
      await docRef.set({
        'nama': namaBersih,
        'provinsi': provinsiBersih,
        'destinasiIds': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final baru = TripPlan(
        id: docRef.id,
        nama: namaBersih,
        provinsi: provinsiBersih,
        destinasiIds: const [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (getById(docRef.id) == null) {
        _trips = [baru, ..._trips];
        notifyListeners();
      }
      return baru;
    } catch (e) {
      throw Exception('Gagal menyimpan rencana perjalanan: $e');
    }
  }

  /// Mengubah nama perjalanan. Provinsi tidak boleh diubah setelah dibuat.
  Future<void> ubahNama(String tripId, String namaBaru) async {
    final uid = _requireUid();
    final namaBersih = namaBaru.trim();

    if (namaBersih.isEmpty) {
      throw Exception('Nama perjalanan tidak boleh kosong.');
    }
    if (namaBersih.length > TripPlan.maxNamaLength) {
      throw Exception(
        'Nama perjalanan maksimal ${TripPlan.maxNamaLength} karakter.',
      );
    }

    try {
      await _userTripsRef(uid)!.doc(tripId).update({
        'nama': namaBersih,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Gagal mengubah nama perjalanan: $e');
    }
  }

  /// Menghapus rencana perjalanan milik pengguna.
  Future<void> hapusPerjalanan(String tripId) async {
    final uid = _requireUid();
    try {
      await _userTripsRef(uid)!.doc(tripId).delete();
    } catch (e) {
      throw Exception('Gagal menghapus perjalanan: $e');
    }
  }

  /// Menambahkan destinasi wisata ke perjalanan dengan validasi ketat satu provinsi.
  Future<void> tambahDestinasi(String tripId, Wisata wisata) async {
    final uid = _requireUid();
    final trip = getById(tripId);
    if (trip == null) {
      throw Exception('Rencana perjalanan tidak ditemukan.');
    }

    if (!trip.cocokProvinsi(wisata.provinsi)) {
      throw Exception(
        'Destinasi "${wisata.nama}" berada di ${wisata.provinsi}, '
        'sedangkan perjalanan ini khusus provinsi ${trip.provinsi}.',
      );
    }

    if (trip.destinasiIds.contains(wisata.id)) {
      throw Exception('Destinasi "${wisata.nama}" sudah ada di perjalanan ini.');
    }

    if (trip.destinasiIds.length >= TripPlan.maxDestinasi) {
      throw Exception(
        'Maksimal ${TripPlan.maxDestinasi} destinasi dalam satu perjalanan.',
      );
    }

    final urutanBaru = [...trip.destinasiIds, wisata.id];
    try {
      await _userTripsRef(uid)!.doc(tripId).update({
        'destinasiIds': urutanBaru,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Gagal menambahkan destinasi: $e');
    }
  }

  /// Menghapus satu destinasi dari daftar kunjungan perjalanan.
  Future<void> hapusDestinasi(String tripId, String wisataId) async {
    final uid = _requireUid();
    final trip = getById(tripId);
    if (trip == null) {
      throw Exception('Rencana perjalanan tidak ditemukan.');
    }

    final urutanBaru =
        trip.destinasiIds.where((id) => id != wisataId).toList();

    try {
      await _userTripsRef(uid)!.doc(tripId).update({
        'destinasiIds': urutanBaru,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Gagal menghapus destinasi dari perjalanan: $e');
    }
  }

  /// Menyimpan perubahan urutan kunjungan ke Firestore secara optimistis.
  /// Mengembalikan urutan lama jika penyimpanan ke Firestore gagal.
  Future<void> ubahUrutan(String tripId, List<String> urutanBaru) async {
    final uid = _requireUid();
    final index = _trips.indexWhere((t) => t.id == tripId);
    if (index == -1) {
      throw Exception('Rencana perjalanan tidak ditemukan.');
    }

    final lama = _trips[index];
    final bersih = urutanBaru.toSet().take(TripPlan.maxDestinasi).toList();

    // Pembaruan optimistis agar seret-lepas terasa langsung mulus
    final copy = List<TripPlan>.of(_trips);
    copy[index] = lama.copyWith(
      destinasiIds: bersih,
      updatedAt: DateTime.now(),
    );
    _trips = copy;
    notifyListeners();

    try {
      await _userTripsRef(uid)!.doc(tripId).update({
        'destinasiIds': bersih,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Kembalikan urutan semula apabila gagal disimpan ke Firestore
      final rollbackIndex = _trips.indexWhere((t) => t.id == tripId);
      if (rollbackIndex != -1) {
        final rollback = List<TripPlan>.of(_trips);
        rollback[rollbackIndex] = lama;
        _trips = rollback;
        notifyListeners();
      }
      throw Exception('Gagal menyimpan urutan destinasi: $e');
    }
  }

  @override
  void dispose() {
    _tripsSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
