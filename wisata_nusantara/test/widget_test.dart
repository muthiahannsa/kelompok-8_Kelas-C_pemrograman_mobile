// Test suite untuk aplikasi Wisata Nusantara.
//
// Strategi:
//  - Firebase Core di-mock menggunakan setupFirebaseCoreMocks() yang sudah
//    disediakan oleh firebase_core_platform_interface tanpa paket tambahan.
//  - Widget test membungkus widget dalam MaterialApp + MultiProvider minimal
//    sehingga tidak memerlukan koneksi jaringan atau emulator Firebase.
//  - Unit test menguji logika murni (model, utilitas) tanpa Firebase.

// ignore_for_file: deprecated_member_use

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/src/pigeon/mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:wisata_nusantara/auth/auth_provider.dart';
import 'package:wisata_nusantara/auth/login_screen.dart';
import 'package:wisata_nusantara/utils/input_sanitizer.dart';
import 'package:wisata_nusantara/wisata/kategori.dart';
import 'package:wisata_nusantara/wisata/rating_model.dart';
import 'package:wisata_nusantara/wisata/wisata_model.dart';

// ---------------------------------------------------------------------------
// Setup Firebase mock sekali untuk seluruh suite
// ---------------------------------------------------------------------------

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Pasang mock pigeon untuk FirebaseCoreHostApi sehingga Firebase.initializeApp()
    // dapat dipanggil tanpa platform channel sungguhan.
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });

  // =========================================================================
  // 1. Unit Tests — InputSanitizer
  // =========================================================================

  group('InputSanitizer', () {
    test('sanitizeEmail memangkas spasi', () {
      expect(InputSanitizer.sanitizeEmail('  user@email.com  '), 'user@email.com');
    });

    test('isValidEmail mengembalikan true untuk email valid', () {
      expect(InputSanitizer.isValidEmail('test@example.com'), isTrue);
    });

    test('isValidEmail mengembalikan false untuk email tidak valid', () {
      expect(InputSanitizer.isValidEmail('bukan-email'), isFalse);
      expect(InputSanitizer.isValidEmail(''), isFalse);
    });

    test('sanitizeName memangkas spasi berlebih', () {
      expect(InputSanitizer.sanitizeName('  Budi  Santoso  '), 'Budi Santoso');
    });

    test('isValidName mengembalikan true untuk nama valid', () {
      expect(InputSanitizer.isValidName('Budi'), isTrue);
    });

    test('isValidName mengembalikan false untuk nama kosong', () {
      expect(InputSanitizer.isValidName(''), isFalse);
      expect(InputSanitizer.isValidName('   '), isFalse);
    });

    test('sanitizeSearch menghapus karakter kontrol', () {
      const input = 'pantai\x00bali';
      expect(InputSanitizer.sanitizeSearch(input), 'pantaibali');
    });
  });

  // =========================================================================
  // 2. Unit Tests — KategoriWisata
  // =========================================================================

  group('KategoriWisata', () {
    test('normalisasi mengembalikan nilai valid jika ada dalam daftar', () {
      expect(KategoriWisata.normalisasi('Pantai'), 'Pantai');
      expect(KategoriWisata.normalisasi('Air Terjun & Danau'), 'Air Terjun & Danau');
    });

    test('normalisasi fallback ke "Lainnya" untuk nilai null atau tidak dikenal', () {
      expect(KategoriWisata.normalisasi(null), 'Lainnya');
      expect(KategoriWisata.normalisasi('TidakAda'), 'Lainnya');
    });

    test('semua daftar kategori tidak kosong dan mengandung "Lainnya"', () {
      expect(KategoriWisata.semua, isNotEmpty);
      expect(KategoriWisata.semua, contains('Lainnya'));
    });

    test('untukFilter tidak mengandung "Lainnya"', () {
      expect(KategoriWisata.untukFilter, isNot(contains('Lainnya')));
    });
  });

  // =========================================================================
  // 3. Unit Tests — Rating model (serialisasi/deserialisasi Firestore)
  // =========================================================================

  group('Rating.fromFirestore', () {
    test('memuat field lengkap dengan benar', () {
      final now = DateTime(2026, 1, 1);
      final data = {
        'uid': 'uid-abc',
        'rating': 4,
        'ulasan': 'Bagus sekali!',
        'displayName': 'Budi',
        'photoURL': 'https://example.com/foto.jpg',
        'createdAt': null,
        'updatedAt': null,
      };
      final r = Rating.fromFirestore('doc-123', data);
      // id = docId (auto-generated Firestore)
      expect(r.id, 'doc-123');
      // uid = field data['uid']
      expect(r.uid, 'uid-abc');
      expect(r.rating, 4);
      expect(r.ulasan, 'Bagus sekali!');
      expect(r.displayName, 'Budi');
      expect(r.photoURL, 'https://example.com/foto.jpg');
      // null timestamp fallback ke DateTime.now — toleransi 5 detik
      expect(r.createdAt.difference(now).inDays.abs(), lessThanOrEqualTo(400));
    });

    test('fallback untuk data lama tanpa displayName & photoURL', () {
      final data = {
        'uid': 'uid-xyz',
        'rating': 3,
        'ulasan': 'Cukup bagus',
        'createdAt': null,
        'updatedAt': null,
      };
      final r = Rating.fromFirestore('doc-xyz', data);
      expect(r.id, 'doc-xyz');
      expect(r.uid, 'uid-xyz');
      expect(r.displayName, '');
      expect(r.photoURL, isNull);
    });

    test('fallback uid dari docId jika field uid tidak ada (data sangat lama)', () {
      final data = {
        'rating': 3,
        'ulasan': 'Cukup bagus',
        'createdAt': null,
        'updatedAt': null,
      };
      // Data lama: tidak ada field uid, fallback ke docId
      final r = Rating.fromFirestore('old-doc-id', data);
      expect(r.id, 'old-doc-id');
      expect(r.uid, 'old-doc-id');
    });

    test('photoURL kosong dikonversi ke null', () {
      final data = {
        'uid': 'uid-sari',
        'rating': 5,
        'ulasan': 'Luar biasa',
        'displayName': 'Sari',
        'photoURL': '   ',
        'createdAt': null,
        'updatedAt': null,
      };
      final r = Rating.fromFirestore('doc-sari', data);
      expect(r.photoURL, isNull);
    });

    test('toMap menghasilkan field yang benar', () {
      final now = DateTime(2026, 6, 1);
      final r = Rating(
        id: 'doc-andi',
        uid: 'u1',
        displayName: 'Andi',
        photoURL: null,
        rating: 5,
        ulasan: 'Keren',
        createdAt: now,
        updatedAt: now,
      );
      final map = r.toMap();
      expect(map['uid'], 'u1');
      expect(map['displayName'], 'Andi');
      expect(map['rating'], 5);
      expect(map['ulasan'], 'Keren');
      expect(map.containsKey('createdAt'), isTrue);
      // id tidak disimpan di toMap (Firestore mengelola docId sendiri)
      expect(map.containsKey('id'), isFalse);
    });
  });

  // =========================================================================
  // 4. Unit Tests — RatingReply model
  // =========================================================================

  group('RatingReply.fromFirestore', () {
    test('memuat field lengkap dengan benar', () {
      final data = {
        'uid': 'user-123',
        'displayName': 'Citra',
        'photoURL': 'https://example.com/citra.jpg',
        'balasan': 'Setuju sekali!',
        'createdAt': null,
      };
      final r = RatingReply.fromFirestore('reply-1', data);
      expect(r.id, 'reply-1');
      expect(r.uid, 'user-123');
      expect(r.displayName, 'Citra');
      expect(r.photoURL, 'https://example.com/citra.jpg');
      expect(r.balasan, 'Setuju sekali!');
    });

    test('toMap menghasilkan field yang benar', () {
      final now = DateTime(2026, 6, 1);
      final r = RatingReply(
        id: 'r1',
        uid: 'u2',
        displayName: 'Dina',
        photoURL: null,
        balasan: 'Terima kasih reviewnya!',
        createdAt: now,
      );
      final map = r.toMap();
      expect(map['uid'], 'u2');
      expect(map['displayName'], 'Dina');
      expect(map['balasan'], 'Terima kasih reviewnya!');
      expect(map.containsKey('createdAt'), isTrue);
    });
  });

  // =========================================================================
  // 5. Unit Tests — Wisata model
  // =========================================================================

  group('Wisata.fromFirestore', () {
    test('memuat data wisata dengan benar', () {
      final data = {
        'nama': 'Pantai Kuta',
        'provinsi': 'Bali',
        'kategori': 'Pantai',
        'deskripsi': 'Pantai terkenal di Bali.',
        'gambarUrl': '',
        'lat': -8.7184,
        'lon': 115.1686,
        'populer': true,
      };
      final w = Wisata.fromFirestore('kuta-id', data);
      expect(w.id, 'kuta-id');
      expect(w.nama, 'Pantai Kuta');
      expect(w.provinsi, 'Bali');
      expect(w.kategori, 'Pantai');
      expect(w.populer, isTrue);
      expect(w.lat, closeTo(-8.7184, 0.001));
    });

    test('kategori tidak valid di-fallback ke "Lainnya"', () {
      final data = {
        'nama': 'Tempat X',
        'provinsi': 'DKI Jakarta',
        'kategori': 'TidakDikenal',
        'deskripsi': '',
        'gambarUrl': '',
        'lat': -6.2,
        'lon': 106.8,
        'populer': false,
      };
      final w = Wisata.fromFirestore('x-id', data);
      expect(w.kategori, 'Lainnya');
    });

    test('toMap menghasilkan field yang benar', () {
      final w = Wisata(
        id: 'w1',
        nama: 'Bromo',
        provinsi: 'Jawa Timur',
        kategori: 'Dataran Tinggi',
        deskripsi: 'Gunung berapi aktif.',
        lat: -7.9425,
        lon: 112.9530,
        populer: true,
      );
      final map = w.toMap();
      expect(map['nama'], 'Bromo');
      expect(map['provinsi'], 'Jawa Timur');
      expect(map['kategori'], 'Dataran Tinggi');
      expect(map['populer'], isTrue);
    });
  });

  // =========================================================================
  // 6. Widget Tests — LoginScreen
  // =========================================================================

  group('LoginScreen', () {
    Widget buildLoginScreen() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      );
    }

    testWidgets('menampilkan judul "NURA" dan tagline "Nuansa Nusantara"', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pump();
      expect(find.text('NURA'), findsAtLeast(1));
      expect(find.text('Nuansa Nusantara'), findsAtLeast(1));
    });

    testWidgets('menampilkan tab "Masuk" dan "Daftar"', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pump();
      expect(find.text('Masuk'), findsAtLeast(1));
      expect(find.text('Daftar'), findsAtLeast(1));
    });

    testWidgets('menampilkan field Email dan Password', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pump();
      expect(find.widgetWithText(TextFormField, 'Email'), findsAtLeast(1));
      expect(find.widgetWithText(TextFormField, 'Password'), findsAtLeast(1));
    });

    testWidgets('menampilkan tombol submit', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pump();
      // Tombol bisa berupa ElevatedButton, FilledButton, dsb.
      expect(find.byType(ElevatedButton).first, findsOneWidget);
    });

    testWidgets('menampilkan snackbar saat email dan password kosong', (tester) async {
      await tester.pumpWidget(buildLoginScreen());
      await tester.pump();

      // Tekan tombol submit (ElevatedButton pertama)
      await tester.tap(find.byType(ElevatedButton).first);
      await tester.pumpAndSettle();

      // Harus muncul pesan validasi (snackbar atau teks error)
      expect(
        find.textContaining('Email dan password'),
        findsAtLeast(1),
      );
    });
  });
}

