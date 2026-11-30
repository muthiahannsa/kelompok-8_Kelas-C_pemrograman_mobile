import 'wisata_model.dart';

/// Data contoh destinasi terkenal di Indonesia (fokus utama seluruh provinsi
/// Sulawesi serta berbagai ikon Nusantara lainnya). Admin dapat menambahkan
/// foto lewat menu Edit dan mengoreksi koordinat lewat pemilih peta.
///
/// Key = ID dokumen Firestore, sehingga menjalankan seed berulang tidak
/// membuat data ganda.
final Map<String, Wisata> wisataContoh = {
  // =========================================================================
  // SULAWESI SELATAN
  // =========================================================================
  'pantai-indah-bosowa': Wisata(
    id: 'pantai-indah-bosowa',
    nama: 'Pantai Indah Bosowa',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Pantai',
    alamat: 'Jl. Metro Tanjung Bunga, Tamalate, Kota Makassar, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 06.00 – 21.00 WITA',
    deskripsi:
        'Pantai di kawasan Metro Tanjung Bunga, Makassar, yang dikenal dengan pemandangan sunset dan fasilitas rekreasi yang lengkap.',
    lat: -5.1905,
    lon: 119.3925,
    populer: true,
  ),
  'pantai-losari': Wisata(
    id: 'pantai-losari',
    nama: 'Pantai Losari',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Pantai',
    alamat: 'Jl. Penghibur No. 1, Ujung Pandang, Kota Makassar, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Ikon Kota Makassar dengan anjungan tepi laut yang ramai pada sore hari, terkenal akan sunset dan kuliner khasnya seperti pisang epe.',
    lat: -5.1477,
    lon: 119.4065,
  ),
  'tana-toraja-kete-kesu': Wisata(
    id: 'tana-toraja-kete-kesu',
    nama: 'Desa Adat Kete Kesu',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Budaya & Sejarah',
    alamat: 'Bonoran, Sanggalangi, Kab. Toraja Utara, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 07.00 – 17.30 WITA',
    deskripsi:
        'Desa adat bersejarah di Tana Toraja dengan deretan rumah Tongkonan, lumbung padi, serta situs pemakaman tebing batu berusia ratusan tahun.',
    lat: -2.9969,
    lon: 119.8986,
    populer: true,
  ),
  'bantimurung': Wisata(
    id: 'bantimurung',
    nama: 'Taman Nasional Bantimurung',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Air Terjun & Danau',
    alamat: 'Jl. Poros Maros–Bone, Bantimurung, Kab. Maros, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 08.00 – 17.00 WITA',
    deskripsi:
        'Dijuluki Kerajaan Kupu-Kupu di Maros, kawasan ini memadukan air terjun berundak, gua kapur, dan sungai jernih yang sejuk.',
    lat: -5.0167,
    lon: 119.6806,
    populer: true,
  ),
  'tanjung-bira': Wisata(
    id: 'tanjung-bira',
    nama: 'Pantai Tanjung Bira',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Pantai',
    alamat: 'Bira, Kec. Bontobahari, Kab. Bulukumba, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Pantai berpasir putih sehalus tepung di Bulukumba dengan air laut biru jernih, cocok untuk berenang, snorkeling, dan melihat perahu Phinisi.',
    lat: -5.6114,
    lon: 120.4539,
    populer: true,
  ),
  'rammang-rammang': Wisata(
    id: 'rammang-rammang',
    nama: 'Karst Rammang-Rammang',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Taman',
    alamat: 'Desa Salenrang, Kec. Bontoa, Kab. Maros, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 06.30 – 17.30 WITA',
    deskripsi:
        'Kawasan pegunungan karst terbesar ketiga di dunia yang disusuri perahu menyusuri Sungai Pute di antara tebing kapur dan hutan nipah.',
    lat: -4.9258,
    lon: 119.6106,
    populer: true,
  ),
  'malino-highlands': Wisata(
    id: 'malino-highlands',
    nama: 'Malino Highlands',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Dataran Tinggi',
    alamat: 'Pattapang, Kec. Tinggimoncong, Kab. Gowa, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 08.00 – 17.30 WITA',
    deskripsi:
        'Kawasan dataran tinggi berhawa sejuk di Gowa dengan hamparan kebun teh hijau, hutan pinus, dan pemandangan perbukitan.',
    lat: -5.2494,
    lon: 119.8597,
  ),
  'fort-rotterdam': Wisata(
    id: 'fort-rotterdam',
    nama: 'Benteng Fort Rotterdam',
    provinsi: 'Sulawesi Selatan',
    kategori: 'Budaya & Sejarah',
    alamat: 'Jl. Ujung Pandang No. 1, Wajo, Kota Makassar, Sulawesi Selatan',
    jamOperasional: 'Setiap hari • 08.00 – 18.00 WITA',
    deskripsi:
        'Benteng peninggalan Kerajaan Gowa-Tallo dari abad ke-16 di jantung Kota Makassar yang kini menjadi pusat sejarah dan Museum La Galigo.',
    lat: -5.1342,
    lon: 119.4053,
  ),

  // =========================================================================
  // SULAWESI BARAT
  // =========================================================================
  'pulau-karampuang': Wisata(
    id: 'pulau-karampuang',
    nama: 'Pulau Karampuang',
    provinsi: 'Sulawesi Barat',
    kategori: 'Pantai',
    alamat: 'Desa Karampuang, Kec. Mamuju, Kab. Mamuju, Sulawesi Barat',
    jamOperasional: 'Setiap hari • 07.00 – 18.00 WITA',
    deskripsi:
        'Pulau eksotis di seberang Kota Mamuju dengan dermaga kayu ikonik, terumbu karang sehat, dan perairan tenang untuk snorkeling.',
    lat: -2.6331,
    lon: 118.8947,
    populer: true,
  ),
  'pantai-manakarra': Wisata(
    id: 'pantai-manakarra',
    nama: 'Anjungan Pantai Manakarra',
    provinsi: 'Sulawesi Barat',
    kategori: 'Pantai',
    alamat: 'Jl. Yos Sudarso, Binanga, Kab. Mamuju, Sulawesi Barat',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Ruang terbuka tepi laut kebanggaan Mamuju yang ramai menjelang senja dengan panorama Teluk Mamuju dan kuliner lokal.',
    lat: -2.6714,
    lon: 118.8878,
  ),
  'air-terjun-sambabo': Wisata(
    id: 'air-terjun-sambabo',
    nama: 'Air Terjun Sambabo',
    provinsi: 'Sulawesi Barat',
    kategori: 'Air Terjun & Danau',
    alamat: 'Desa Ulumambi, Kec. Bambang, Kab. Mamasa, Sulawesi Barat',
    jamOperasional: 'Setiap hari • 07.30 – 17.00 WITA',
    deskripsi:
        'Air terjun bertingkat di Kabupaten Mamasa yang dikelilingi hutan tropis asri dan udara pegunungan yang menyegarkan.',
    lat: -2.9906,
    lon: 119.1672,
  ),
  'puncak-mambi': Wisata(
    id: 'puncak-mambi',
    nama: 'Dataran Tinggi Mambi',
    provinsi: 'Sulawesi Barat',
    kategori: 'Dataran Tinggi',
    alamat: 'Kec. Mambi, Kab. Mamasa, Sulawesi Barat',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Lanskap pegunungan Mamasa dengan kabut pagi, terasering persawahan, dan kekayaan budaya tradisional Mandar-Mamasa.',
    lat: -2.9486,
    lon: 119.1794,
  ),

  // =========================================================================
  // SULAWESI TENGAH
  // =========================================================================
  'kepulauan-togean': Wisata(
    id: 'kepulauan-togean',
    nama: 'Kepulauan Togean',
    provinsi: 'Sulawesi Tengah',
    kategori: 'Pantai',
    alamat: 'Kec. Togean, Kab. Tojo Una-Una, Sulawesi Tengah',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Gugusan pulau tropis di Teluk Tomini yang terkenal dengan danau ubur-ubur tidak menyengat, jembatan panjang Pulau Papan, dan terumbu karang alami.',
    lat: -0.3917,
    lon: 121.8667,
    populer: true,
  ),
  'danau-poso': Wisata(
    id: 'danau-poso',
    nama: 'Danau Poso',
    provinsi: 'Sulawesi Tengah',
    kategori: 'Air Terjun & Danau',
    alamat: 'Tentena, Kec. Pamona Puselemba, Kab. Poso, Sulawesi Tengah',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Salah satu danau terdalam dan terbesar di Indonesia dengan pasir keemasan di tepiannya serta air yang jernih kebiruan.',
    lat: -1.9167,
    lon: 120.6167,
    populer: true,
  ),
  'taman-nasional-lore-lindu': Wisata(
    id: 'taman-nasional-lore-lindu',
    nama: 'Lembah Bada & Lore Lindu',
    provinsi: 'Sulawesi Tengah',
    kategori: 'Budaya & Sejarah',
    alamat: 'Lembah Bada, Kec. Lore Selatan, Kab. Poso, Sulawesi Tengah',
    jamOperasional: 'Setiap hari • 07.00 – 17.00 WITA',
    deskripsi:
        'Taman nasional yang menyimpan ratusan patung megalitikum misterius berusia ribuan tahun di tengah padang rumput dan hutan hujan tropis.',
    lat: -1.4917,
    lon: 120.1750,
  ),
  'air-terjun-saluopa': Wisata(
    id: 'air-terjun-saluopa',
    nama: 'Air Terjun Saluopa',
    provinsi: 'Sulawesi Tengah',
    kategori: 'Air Terjun & Danau',
    alamat: 'Desa Leboni, Kec. Pamona Puselemba, Kab. Poso, Sulawesi Tengah',
    jamOperasional: 'Setiap hari • 08.00 – 17.00 WITA',
    deskripsi:
        'Air terjun dengan 12 tingkatan batu alami di Tentena yang bisa didaki pengunjung sambil menikmati sejuknya hutan tropis.',
    lat: -1.7519,
    lon: 120.5339,
  ),

  // =========================================================================
  // SULAWESI TENGGARA
  // =========================================================================
  'taman-nasional-wakatobi': Wisata(
    id: 'taman-nasional-wakatobi',
    nama: 'Taman Nasional Wakatobi',
    provinsi: 'Sulawesi Tenggara',
    kategori: 'Pantai',
    alamat: 'Pulau Wangi-Wangi, Kab. Wakatobi, Sulawesi Tenggara',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Surga penyelaman kelas dunia di pusat segitiga terumbu karang dengan keanekaragaman hayati laut yang luar biasa.',
    lat: -5.3167,
    lon: 123.5833,
    populer: true,
  ),
  'pulau-labengki': Wisata(
    id: 'pulau-labengki',
    nama: 'Pulau Labengki',
    provinsi: 'Sulawesi Tenggara',
    kategori: 'Pantai',
    alamat: 'Desa Labengki, Kec. Lasolo Kepulauan, Kab. Konawe Utara, Sulawesi Tenggara',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Gugusan pulau karst di Konawe Utara dengan laguna biru tersembunyi, teluk berbentuk hati, dan spot foto dari puncak bukit.',
    lat: -3.4611,
    lon: 122.4444,
    populer: true,
  ),
  'benteng-keraton-buton': Wisata(
    id: 'benteng-keraton-buton',
    nama: 'Benteng Keraton Buton',
    provinsi: 'Sulawesi Tenggara',
    kategori: 'Budaya & Sejarah',
    alamat: 'Kel. Melai, Kec. Murhum, Kota Baubau, Sulawesi Tenggara',
    jamOperasional: 'Setiap hari • 07.00 – 18.00 WITA',
    deskripsi:
        'Benteng batu kapur terluas di dunia yang dibangun pada abad ke-16 di Baubau dengan pemandangan Selat Buton dari atas bukit.',
    lat: -5.4731,
    lon: 122.6019,
  ),
  'air-terjun-moramo': Wisata(
    id: 'air-terjun-moramo',
    nama: 'Air Terjun Moramo',
    provinsi: 'Sulawesi Tenggara',
    kategori: 'Air Terjun & Danau',
    alamat: 'Desa Sumber Sari, Kec. Moramo, Kab. Konawe Selatan, Sulawesi Tenggara',
    jamOperasional: 'Setiap hari • 08.00 – 17.00 WITA',
    deskripsi:
        'Air terjun bertingkat tujuh utama dengan batuan marmer alami yang berkilau dan tidak licin di kawasan Suaka Alam Tanjung Peropa.',
    lat: -4.2219,
    lon: 122.7436,
  ),

  // =========================================================================
  // GORONTALO
  // =========================================================================
  'pantai-botubarani': Wisata(
    id: 'pantai-botubarani',
    nama: 'Pantai Hiu Paus Botubarani',
    provinsi: 'Gorontalo',
    kategori: 'Pantai',
    alamat: 'Desa Botubarani, Kec. Kabila Bone, Kab. Bone Bolango, Gorontalo',
    jamOperasional: 'Setiap hari • 06.00 – 17.00 WITA',
    deskripsi:
        'Destinasi pesisir unik di Bone Bolango di mana wisatawan bisa melihat langsung hiu paus jinak hanya beberapa meter dari bibir pantai.',
    lat: 0.4936,
    lon: 123.1061,
    populer: true,
  ),
  'pulau-saronde': Wisata(
    id: 'pulau-saronde',
    nama: 'Pulau Saronde',
    provinsi: 'Gorontalo',
    kategori: 'Pantai',
    alamat: 'Kec. Ponelo Kepulauan, Kab. Gorontalo Utara, Gorontalo',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Pulau kecil berpasir putih bersih di Gorontalo Utara yang dikelilingi air laut jernih berwarna pirus dan terumbu karang yang tenang.',
    lat: 0.8758,
    lon: 122.8667,
  ),
  'benteng-otanaha': Wisata(
    id: 'benteng-otanaha',
    nama: 'Benteng Otanaha',
    provinsi: 'Gorontalo',
    kategori: 'Budaya & Sejarah',
    alamat: 'Dembe I, Kec. Kota Barat, Kota Gorontalo, Gorontalo',
    jamOperasional: 'Setiap hari • 07.00 – 18.00 WITA',
    deskripsi:
        'Benteng bersejarah di atas perbukitan Kota Gorontalo dengan ratusan anak tangga yang menyuguhkan panorama Danau Limboto dari ketinggian.',
    lat: 0.5472,
    lon: 123.0258,
  ),
  'danau-limboto': Wisata(
    id: 'danau-limboto',
    nama: 'Danau Limboto',
    provinsi: 'Gorontalo',
    kategori: 'Air Terjun & Danau',
    alamat: 'Kec. Limboto, Kab. Gorontalo, Gorontalo',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Danau alami terbesar di Gorontalo yang menjadi habitat burung air serta spot favorit menikmati senja yang tenang.',
    lat: 0.5931,
    lon: 122.9767,
  ),

  // =========================================================================
  // SULAWESI UTARA
  // =========================================================================
  'taman-laut-bunaken': Wisata(
    id: 'taman-laut-bunaken',
    nama: 'Taman Nasional Bunaken',
    provinsi: 'Sulawesi Utara',
    kategori: 'Pantai',
    alamat: 'Pulau Bunaken, Kec. Bunaken, Kota Manado, Sulawesi Utara',
    jamOperasional: 'Setiap hari • 07.00 – 18.00 WITA',
    deskripsi:
        'Taman laut ikonik di Teluk Manado yang terkenal dengan dinding karang vertikal spektakuler dan ribuan spesies ikan tropis.',
    lat: 1.6225,
    lon: 124.7567,
    populer: true,
  ),
  'danau-linow': Wisata(
    id: 'danau-linow',
    nama: 'Danau Linow',
    provinsi: 'Sulawesi Utara',
    kategori: 'Air Terjun & Danau',
    alamat: 'Lahendong, Kec. Tomohon Selatan, Kota Tomohon, Sulawesi Utara',
    jamOperasional: 'Setiap hari • 08.00 – 18.00 WITA',
    deskripsi:
        'Danau vulkanik di Tomohon yang airnya dapat berubah warna dari hijau, biru, hingga kecokelatan akibat kandungan belerang alami.',
    lat: 1.2683,
    lon: 124.8289,
    populer: true,
  ),
  'pulau-lihaga': Wisata(
    id: 'pulau-lihaga',
    nama: 'Pulau Lihaga',
    provinsi: 'Sulawesi Utara',
    kategori: 'Pantai',
    alamat: 'Kec. Likupang Barat, Kab. Minahasa Utara, Sulawesi Utara',
    jamOperasional: 'Setiap hari • 07.00 – 17.30 WITA',
    deskripsi:
        'Pulau tak berpenghuni di Minahasa Utara dengan hamparan pasir putih berkilau dan laut bening yang sangat cocok untuk berenang.',
    lat: 1.7636,
    lon: 125.0439,
  ),
  'bukit-kasih-kanonang': Wisata(
    id: 'bukit-kasih-kanonang',
    nama: 'Bukit Kasih Kanonang',
    provinsi: 'Sulawesi Utara',
    kategori: 'Dataran Tinggi',
    alamat: 'Desa Kanonang, Kec. Kawangkoan Barat, Kab. Minahasa, Sulawesi Utara',
    jamOperasional: 'Setiap hari • 07.00 – 18.00 WITA',
    deskripsi:
        'Bukit belerang di Minahasa yang menjadi simbol kerukunan umat beragama dengan lima rumah ibadah berdampingan di puncaknya.',
    lat: 1.1869,
    lon: 124.7775,
  ),
  'taman-nasional-tangkoko': Wisata(
    id: 'taman-nasional-tangkoko',
    nama: 'Cagar Alam Tangkoko',
    provinsi: 'Sulawesi Utara',
    kategori: 'Taman',
    alamat: 'Batu Putih, Kec. Ranowulu, Kota Bitung, Sulawesi Utara',
    jamOperasional: 'Setiap hari • 06.00 – 18.00 WITA',
    deskripsi:
        'Hutan konservasi di Bitung yang menjadi rumah bagi satwa endemik Sulawesi seperti tarsius mungil, yaki, dan burung rangkong.',
    lat: 1.5683,
    lon: 125.1583,
  ),

  // =========================================================================
  // DESTINASI NUSANTARA LAINNYA
  // =========================================================================
  'raja-ampat': Wisata(
    id: 'raja-ampat',
    nama: 'Kepulauan Raja Ampat',
    provinsi: 'Papua Barat Daya',
    kategori: 'Pantai',
    alamat: 'Waisai, Kab. Raja Ampat, Papua Barat Daya',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Gugusan pulau karst ikonik seperti Piaynemo dan Wayag dengan air laut sejernih kristal dan keanekaragaman hayati laut tertinggi di dunia.',
    lat: -0.2333,
    lon: 130.5167,
    populer: true,
  ),
  'kepulauan-derawan': Wisata(
    id: 'kepulauan-derawan',
    nama: 'Kepulauan Derawan',
    provinsi: 'Kalimantan Timur',
    kategori: 'Pantai',
    alamat: 'Pulau Derawan, Kab. Berau, Kalimantan Timur',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Destinasi bahari unggulan Kalimantan dengan penangkaran penyu hijau, laguna Maratua, dan danau ubur-ubur Kakaban.',
    lat: 2.2833,
    lon: 118.2417,
    populer: true,
  ),
  'pantai-ora': Wisata(
    id: 'pantai-ora',
    nama: 'Pantai Ora',
    provinsi: 'Maluku',
    kategori: 'Pantai',
    alamat: 'Desa Saleman, Kec. Seram Utara Barat, Kab. Maluku Tengah, Maluku',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Pantai tersembunyi di Pulau Seram dengan resor di atas air, tebing kapur menjulang, dan terumbu karang dangkal yang memesona.',
    lat: -2.9372,
    lon: 129.1525,
    populer: true,
  ),
  'candi-borobudur': Wisata(
    id: 'candi-borobudur',
    nama: 'Candi Borobudur',
    provinsi: 'Jawa Tengah',
    kategori: 'Budaya & Sejarah',
    alamat: 'Jl. Badrawati, Kw. Candi Borobudur, Kab. Magelang, Jawa Tengah',
    jamOperasional: 'Setiap hari • 06.30 – 17.00 WIB',
    deskripsi:
        'Candi Buddha terbesar di dunia dari abad ke-9 di Magelang. Situs Warisan Dunia UNESCO yang terkenal dengan relief dan stupa-stupanya, apalagi saat matahari terbit.',
    lat: -7.6079,
    lon: 110.2038,
    populer: true,
  ),
  'keraton-yogyakarta': Wisata(
    id: 'keraton-yogyakarta',
    nama: 'Keraton Yogyakarta',
    provinsi: 'DI Yogyakarta',
    kategori: 'Budaya & Sejarah',
    alamat: 'Jl. Rotowijayan Blok No. 1, Kraton, Kota Yogyakarta, DI Yogyakarta',
    jamOperasional: 'Selasa – Minggu • 08.30 – 14.30 WIB',
    deskripsi:
        'Istana resmi Kesultanan Ngayogyakarta Hadiningrat. Tempat menikmati arsitektur Jawa, koleksi pusaka, serta pertunjukan gamelan dan tari tradisional.',
    lat: -7.8053,
    lon: 110.3642,
    populer: true,
  ),
  'candi-prambanan': Wisata(
    id: 'candi-prambanan',
    nama: 'Candi Prambanan',
    provinsi: 'DI Yogyakarta',
    kategori: 'Budaya & Sejarah',
    alamat: 'Jl. Raya Solo–Yogyakarta No. 16, Sleman, DI Yogyakarta',
    jamOperasional: 'Setiap hari • 06.30 – 17.00 WIB',
    deskripsi:
        'Kompleks candi Hindu megah dengan menara-menara runcing setinggi puluhan meter. Pemandangan senjanya sangat populer di kalangan wisatawan.',
    lat: -7.7520,
    lon: 110.4915,
  ),
  'pantai-kuta-bali': Wisata(
    id: 'pantai-kuta-bali',
    nama: 'Pantai Kuta',
    provinsi: 'Bali',
    kategori: 'Pantai',
    alamat: 'Jl. Pantai Kuta, Kec. Kuta, Kab. Badung, Bali',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Pantai berpasir luas yang terkenal untuk berselancar dan menikmati matahari terbenam, dengan banyak kafe dan pusat hiburan di sekitarnya.',
    lat: -8.7180,
    lon: 115.1686,
    populer: true,
  ),
  'pantai-pandawa-bali': Wisata(
    id: 'pantai-pandawa-bali',
    nama: 'Pantai Pandawa',
    provinsi: 'Bali',
    kategori: 'Pantai',
    alamat: 'Desa Kutuh, Kec. Kuta Selatan, Kab. Badung, Bali',
    jamOperasional: 'Setiap hari • 07.00 – 18.00 WITA',
    deskripsi:
        'Pantai berpasir putih yang diapit tebing kapur tinggi di Bali selatan, dengan air laut jernih dan suasana yang lebih tenang.',
    lat: -8.8456,
    lon: 115.1881,
    populer: true,
  ),
  'pantai-sanur-bali': Wisata(
    id: 'pantai-sanur-bali',
    nama: 'Pantai Sanur',
    provinsi: 'Bali',
    kategori: 'Pantai',
    alamat: 'Jl. Kusuma Sari, Sanur, Denpasar Selatan, Bali',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Pantai berombak tenang yang cocok untuk keluarga, terkenal dengan pemandangan matahari terbit dan jalur pejalan kaki di tepi pantai.',
    lat: -8.6783,
    lon: 115.2625,
  ),
  'gunung-bromo': Wisata(
    id: 'gunung-bromo',
    nama: 'Gunung Bromo',
    provinsi: 'Jawa Timur',
    kategori: 'Dataran Tinggi',
    alamat: 'Taman Nasional Bromo Tengger Semeru, Kab. Probolinggo, Jawa Timur',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Gunung berapi aktif di kawasan Taman Nasional Bromo Tengger Semeru dengan lautan pasir luas dan pemandangan sunrise dari Penanjakan.',
    lat: -7.9425,
    lon: 112.9530,
    populer: true,
  ),
  'kawah-ijen': Wisata(
    id: 'kawah-ijen',
    nama: 'Kawah Ijen',
    provinsi: 'Jawa Timur',
    kategori: 'Dataran Tinggi',
    alamat: 'Tamansari, Kec. Licin, Kab. Banyuwangi, Jawa Timur',
    jamOperasional: 'Setiap hari • 02.00 – 12.00 WIB',
    deskripsi:
        'Kawah gunung berapi di Banyuwangi yang terkenal secara global dengan fenomena api biru (blue fire) dan danau asam berwarna toska.',
    lat: -8.0583,
    lon: 114.2417,
    populer: true,
  ),
  'dataran-tinggi-dieng': Wisata(
    id: 'dataran-tinggi-dieng',
    nama: 'Dataran Tinggi Dieng',
    provinsi: 'Jawa Tengah',
    kategori: 'Dataran Tinggi',
    alamat: 'Dieng Kulon, Kec. Batur, Kab. Banjarnegara, Jawa Tengah',
    jamOperasional: 'Setiap hari • 06.00 – 17.30 WIB',
    deskripsi:
        'Dataran tinggi berhawa sejuk dengan kawah, telaga warna, dan candi-candi tua yang berselimut kabut.',
    lat: -7.2000,
    lon: 109.9167,
  ),
  'danau-toba': Wisata(
    id: 'danau-toba',
    nama: 'Danau Toba',
    provinsi: 'Sumatera Utara',
    kategori: 'Air Terjun & Danau',
    alamat: 'Parapat, Kec. Girsang Sipangan Bolon, Kab. Simalungun, Sumatera Utara',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Danau vulkanik terbesar di Asia Tenggara dengan Pulau Samosir di tengahnya serta budaya Batak yang kental.',
    lat: 2.6845,
    lon: 98.8756,
    populer: true,
  ),
  'ngarai-sianok': Wisata(
    id: 'ngarai-sianok',
    nama: 'Ngarai Sianok',
    provinsi: 'Sumatera Barat',
    kategori: 'Dataran Tinggi',
    alamat: 'Jl. Ngarai Sianok, Guguk Panjang, Kota Bukittinggi, Sumatera Barat',
    jamOperasional: 'Setiap hari • 07.00 – 18.00 WIB',
    deskripsi:
        'Lembah curam yang membentang hijau di Bukittinggi dengan dinding tebing menjulang dan aliran sungai berkelok di dasarnya.',
    lat: -0.3092,
    lon: 100.3639,
  ),
  'air-terjun-tumpak-sewu': Wisata(
    id: 'air-terjun-tumpak-sewu',
    nama: 'Air Terjun Tumpak Sewu',
    provinsi: 'Jawa Timur',
    kategori: 'Air Terjun & Danau',
    alamat: 'Jl. Raya Dampit–Lumajang, Sidomulyo, Kab. Lumajang, Jawa Timur',
    jamOperasional: 'Setiap hari • 07.00 – 17.00 WIB',
    deskripsi:
        'Air terjun tirai lebar yang jatuh dari tebing melengkung, sering dijuluki Niagara-nya Indonesia.',
    lat: -8.2285,
    lon: 112.9189,
  ),
  'kebun-raya-bogor': Wisata(
    id: 'kebun-raya-bogor',
    nama: 'Kebun Raya Bogor',
    provinsi: 'Jawa Barat',
    kategori: 'Taman',
    alamat: 'Jl. Ir. H. Juanda No. 13, Paledang, Kota Bogor, Jawa Barat',
    jamOperasional: 'Setiap hari • 08.00 – 16.00 WIB',
    deskripsi:
        'Kebun botani tertua di Indonesia dengan ribuan koleksi tumbuhan, taman luas, dan suasana asri di tengah kota.',
    lat: -6.5976,
    lon: 106.7997,
  ),
  'taman-mini-indonesia-indah': Wisata(
    id: 'taman-mini-indonesia-indah',
    nama: 'Taman Mini Indonesia Indah',
    provinsi: 'DKI Jakarta',
    kategori: 'Taman',
    alamat: 'Jl. Taman Mini Indonesia Indah, Cipayung, Jakarta Timur, DKI Jakarta',
    jamOperasional: 'Setiap hari • 06.00 – 18.00 WIB',
    deskripsi:
        'Taman wisata budaya dengan anjungan rumah adat dari seluruh provinsi, museum, dan berbagai wahana keluarga.',
    lat: -6.3025,
    lon: 106.8951,
  ),
  'taman-nasional-komodo': Wisata(
    id: 'taman-nasional-komodo',
    nama: 'Taman Nasional Komodo',
    provinsi: 'Nusa Tenggara Timur',
    kategori: 'Taman',
    alamat: 'Pulau Komodo, Kec. Komodo, Kab. Manggarai Barat, Nusa Tenggara Timur',
    jamOperasional: 'Setiap hari • 06.00 – 17.00 WITA',
    deskripsi:
        'Habitat asli komodo yang berpadu dengan pantai pink dan spot snorkeling kelas dunia.',
    lat: -8.5500,
    lon: 119.4833,
    populer: true,
  ),
  'pantai-pink-lombok': Wisata(
    id: 'pantai-pink-lombok',
    nama: 'Pantai Tangsi (Pink Beach)',
    provinsi: 'Nusa Tenggara Barat',
    kategori: 'Pantai',
    alamat: 'Desa Sekaroh, Kec. Jerowaru, Kab. Lombok Timur, Nusa Tenggara Barat',
    jamOperasional: 'Setiap hari • 24 Jam',
    deskripsi:
        'Pantai berpasir merah muda alami di Lombok Timur hasil perpaduan pasir putih dan serpihan karang merah dengan teluk yang tenang.',
    lat: -8.8489,
    lon: 116.5614,
  ),
};
