import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/auth_provider.dart';
import '../notifications/notification_service.dart';
import '../theme/app_theme.dart';
import '../wisata/address_lookup.dart';
import '../wisata/edit_wisata_screen.dart';
import '../wisata/kategori.dart';
import '../wisata/rating_provider.dart';
import '../wisata/rating_widget.dart';
import '../wisata/wisata_model.dart';
import '../wisata/wisata_provider.dart';
import '../wisata/wisata_widgets.dart';
import 'weather_model.dart';
import 'weather_service.dart';

/// Layar Profil Lokasi Wisata (bergaya Google Maps + dark glassmorphism):
/// foto penuh memudar ke latar gelap, nama lokasi, rating, tipe lokasi, alamat,
/// jam operasional, info cuaca real-time, serta daftar ulasan pengguna di bawah.
class WeatherScreen extends StatefulWidget {
  final String wisataId;
  final String nama;
  final String provinsi;
  final String deskripsi;
  final String alamat;
  final String jamOperasional;
  final String gambarUrl;
  final double lat;
  final double lon;
  final String kategori;
  final bool populer;

  const WeatherScreen({
    super.key,
    required this.wisataId,
    required this.nama,
    required this.provinsi,
    required this.deskripsi,
    this.alamat = '',
    this.jamOperasional = '',
    required this.gambarUrl,
    required this.lat,
    required this.lon,
    this.kategori = KategoriWisata.lainnya,
    this.populer = false,
  });

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final _ulasanKey = GlobalKey();
  bool _weatherWarned = false;
  bool _expandedDesc = false;
  String? _resolvedAlamat;
  bool _loadingAlamat = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadWeather();
      _loadAlamatJikaPerlu();
      context.read<RatingProvider>().loadRatings(widget.wisataId);
    });
  }

  Future<void> _loadAlamatJikaPerlu() async {
    final awal = widget.alamat.trim();
    if (awal.isNotEmpty &&
        awal.toLowerCase() != widget.provinsi.trim().toLowerCase()) {
      return;
    }

    setState(() => _loadingAlamat = true);
    final hasil = await AddressLookup.fromCoordinates(
      lat: widget.lat,
      lon: widget.lon,
      fallbackProvinsi: widget.provinsi,
    );
    if (!mounted) return;
    setState(() {
      _resolvedAlamat = hasil;
      _loadingAlamat = false;
    });
  }

  bool _isSevereWeather(String description, double windSpeed) {
    final desc = description.toLowerCase();
    const keywords = ['hujan', 'badai', 'petir', 'gerimis', 'rain', 'storm'];
    return keywords.any(desc.contains) || windSpeed >= 10;
  }

  Future<void> _loadWeather() async {
    final service = context.read<WeatherService>();
    await service.fetchWeather(lat: widget.lat, lon: widget.lon);
    if (!mounted || _weatherWarned) return;

    final weather = service.weather;
    if (weather != null &&
        _isSevereWeather(weather.description, weather.windSpeed)) {
      _weatherWarned = true;
      await NotificationService().showWeatherWarning(
        weather.description,
        lokasi: widget.nama,
        wisataId: widget.wisataId,
      );
    }
  }

  Future<void> _mulaiNavigasi() async {
    final geoUri = Uri.parse(
      'geo:${widget.lat},${widget.lon}?q=${widget.lat},${widget.lon}(${Uri.encodeComponent(widget.nama)})',
    );
    final webUri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${widget.lat},${widget.lon}',
    });

    try {
      final launchedGeo = await launchUrl(
        geoUri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedGeo) return;

      final launchedWeb = await launchUrl(
        webUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launchedWeb && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka aplikasi peta.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka navigasi peta.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _scrollKeUlasan() async {
    final target = _ulasanKey.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  Future<void> _salinAlamat(String teksAlamat) async {
    await Clipboard.setData(ClipboardData(text: teksAlamat));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alamat berhasil disalin.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final wisataProvider = context.watch<WisataProvider>();
    final ratingProvider = context.watch<RatingProvider>();
    final isFav = wisataProvider.isFavorite(widget.wisataId);
    final kategori = KategoriWisata.normalisasi(widget.kategori);

    final wisataObj = Wisata(
      id: widget.wisataId,
      nama: widget.nama,
      provinsi: widget.provinsi,
      kategori: kategori,
      deskripsi: widget.deskripsi,
      alamat: widget.alamat,
      jamOperasional: widget.jamOperasional,
      gambarUrl: widget.gambarUrl,
      lat: widget.lat,
      lon: widget.lon,
      populer: widget.populer,
    );

    final teksAlamat = widget.alamat.trim().isNotEmpty &&
            widget.alamat.trim().toLowerCase() !=
                widget.provinsi.trim().toLowerCase()
        ? widget.alamat.trim()
        : (_resolvedAlamat ??
            (_loadingAlamat ? 'Memuat detail alamat...' : widget.provinsi));
    final teksJam = widget.jamOperasional.trim().isNotEmpty
        ? widget.jamOperasional.trim()
        : 'Buka setiap hari • 24 Jam';

    final screenH = MediaQuery.sizeOf(context).height;
    final topPadding = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            // Foto destinasi penuh di belakang, memudar ke dasar gelap
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: screenH * 0.60,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WisataImage(url: widget.gambarUrl, kategori: kategori),
                  // Scrim tipis di atas agar ikon status bar tetap terbaca
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topPadding + 68,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.background.withValues(alpha: 0.72),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Gradien memudar ke latar gelap #0B0E0A
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.background.withValues(alpha: 0.86),
                            AppColors.background,
                          ],
                          stops: const [0.46, 0.75, 0.94],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Konten scrollable
            CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(height: screenH * 0.36),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.edge,
                      0,
                      AppSpacing.edge,
                      120,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Nama lokasi
                        Text(
                          widget.nama,
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                        ),
                        const SizedBox(height: 8),

                        // 2. Rating + 3. Tipe lokasi (ala Google Maps)
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: _scrollKeUlasan,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (ratingProvider.jumlahRating > 0) ...[
                                  Text(
                                    ratingProvider.rataRataRating
                                        .toStringAsFixed(1),
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  _InlineStars(
                                    rating: ratingProvider.rataRataRating,
                                  ),
                                  Text(
                                    '(${ratingProvider.jumlahRating})',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ] else ...[
                                  const Icon(
                                    Icons.star_outline_rounded,
                                    size: 16,
                                    color: AppColors.star,
                                  ),
                                  const Text(
                                    'Belum ada ulasan',
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                                const Text(
                                  '•',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: ShapeDecoration(
                                    color:
                                        AppColors.accent.withValues(alpha: 0.16),
                                    shape: StadiumBorder(
                                      side: BorderSide(
                                        color: AppColors.accent
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        KategoriWisata.ikon(kategori),
                                        size: 13,
                                        color: AppColors.accent,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        kategori,
                                        style: const TextStyle(
                                          color: AppColors.accent,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Deskripsi singkat lokasi
                        _ExpandableDescription(
                          text: widget.deskripsi,
                          expanded: _expandedDesc,
                          onToggle: () =>
                              setState(() => _expandedDesc = !_expandedDesc),
                        ),
                        const SizedBox(height: 16),

                        // 4. Alamat & 5. Jam Operasional & Tipe Lokasi (kartu info ala Google Maps)
                        GlassCard(
                          radius: AppRadii.panel,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Column(
                            children: [
                              _PlaceDetailRow(
                                icon: Icons.location_on_outlined,
                                label: 'Alamat',
                                value: teksAlamat,
                                trailing: IconButton(
                                  tooltip: 'Salin alamat',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 16,
                                    color: AppColors.muted,
                                  ),
                                  onPressed: () => _salinAlamat(teksAlamat),
                                ),
                              ),
                              const Divider(height: 20),
                              _PlaceDetailRow(
                                icon: Icons.access_time_rounded,
                                label: 'Jam Operasional',
                                value: teksJam,
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: AppColors.accent
                                        .withValues(alpha: 0.14),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: const Text(
                                    'Buka',
                                    style: TextStyle(
                                      color: AppColors.accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(height: 20),
                              _PlaceDetailRow(
                                icon: KategoriWisata.ikon(kategori),
                                label: 'Tipe Lokasi & Wilayah',
                                value: '$kategori • ${widget.provinsi}',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Kartu cuaca kaca gelap
                        Consumer<WeatherService>(
                          builder: (_, weatherService, _) {
                            return _LightWeatherCard(
                              isLoading: weatherService.isLoading,
                              errorMessage: weatherService.errorMessage,
                              weather: weatherService.weather,
                              onRetry: _loadWeather,
                              isSevere: weatherService.weather != null &&
                                  _isSevereWeather(
                                    weatherService.weather!.description,
                                    weatherService.weather!.windSpeed,
                                  ),
                            );
                          },
                        ),
                        const SizedBox(height: 22),

                        // Paling bawah: Rating & Ulasan pengguna (ala Google Maps)
                        Container(
                          key: _ulasanKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ulasan & Rating',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              RatingWidget(wisataId: widget.wisataId),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Tombol kaca putih bulat di atas (Kembali & Menu Admin)
            Positioned(
              top: topPadding + 10,
              left: AppSpacing.edge,
              right: AppSpacing.edge,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GlassCircleButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    tooltip: 'Kembali',
                    iconColor: AppColors.ink,
                    fillColor: AppColors.surface.withValues(alpha: 0.72),
                    borderColor: Colors.white.withValues(alpha: 0.20),
                    onTap: () => Navigator.pop(context),
                  ),
                  if (isAdmin)
                    PopupMenuButton<String>(
                      tooltip: 'Menu Admin',
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EditWisataScreen(wisata: wisataObj),
                            ),
                          );
                        } else if (value == 'hapus') {
                          final deleted = await confirmAndDeleteWisata(
                            context,
                            wisataProvider,
                            wisataObj,
                          );
                          if (deleted && context.mounted) {
                            Navigator.pop(context);
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 10),
                              Text('Edit Destinasi'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'hapus',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.danger,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Hapus Destinasi',
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ],
                          ),
                        ),
                      ],
                      child: AbsorbPointer(
                        child: GlassCircleButton(
                          icon: Icons.more_horiz_rounded,
                          iconColor: AppColors.ink,
                          fillColor: AppColors.surface.withValues(alpha: 0.72),
                          borderColor: Colors.white.withValues(alpha: 0.20),
                          onTap: () {},
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Bar aksi putih menempel di bawah
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.edge,
                  12,
                  AppSpacing.edge,
                  MediaQuery.paddingOf(context).bottom + 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: const Border(top: BorderSide(color: AppColors.line)),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _mulaiNavigasi,
                          icon: const Icon(Icons.navigation_rounded, size: 19),
                          label: const Text('Mulai Navigasi'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _BottomSquareButton(
                      icon: isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: AppColors.accent,
                      tooltip: isFav ? 'Hapus dari favorit' : 'Simpan favorit',
                      onTap: () => wisataProvider.toggleFavorite(widget.wisataId),
                    ),
                    const SizedBox(width: 10),
                    _BottomSquareButton(
                      icon: Icons.rate_review_outlined,
                      color: AppColors.ink,
                      tooltip: 'Lihat & tulis ulasan',
                      onTap: _scrollKeUlasan,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineStars extends StatelessWidget {
  const _InlineStars({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final full = i + 1 <= rating;
        final half = !full && (i + 0.5) <= rating;
        return Icon(
          full
              ? Icons.star_rounded
              : (half ? Icons.star_half_rounded : Icons.star_border_rounded),
          size: 16,
          color: AppColors.star,
        );
      }),
    );
  }
}

class _PlaceDetailRow extends StatelessWidget {
  const _PlaceDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: AppColors.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

class _BottomSquareButton extends StatelessWidget {
  const _BottomSquareButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.background,
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 50,
            height: 50,
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}

class _ExpandableDescription extends StatelessWidget {
  const _ExpandableDescription({
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  final String text;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isLong = text.trim().length > 140;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: expanded || !isLong ? null : 3,
          overflow:
              expanded || !isLong ? TextOverflow.visible : TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.body,
            fontSize: 13.5,
            height: 1.55,
          ),
        ),
        if (isLong) ...[
          const SizedBox(height: 6),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                expanded ? 'Tutup' : 'Baca Selengkapnya',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LightWeatherCard extends StatelessWidget {
  const _LightWeatherCard({
    required this.isLoading,
    required this.errorMessage,
    required this.weather,
    required this.onRetry,
    required this.isSevere,
  });

  final bool isLoading;
  final String? errorMessage;
  final WeatherModel? weather;
  final VoidCallback onRetry;
  final bool isSevere;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GlassCard(
        radius: AppRadii.panel,
        padding: const EdgeInsets.all(16),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.accent,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Memuat cuaca real-time...',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Column(
        children: [
          Text(
            errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.danger, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba Lagi'),
          ),
        ],
      );
    }

    if (weather == null) {
      return const Text(
        'Data cuaca belum tersedia.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 13),
      );
    }

    final w = weather!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isSevere) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: AppColors.danger,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Peringatan cuaca: periksa kondisi sebelum berangkat.',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wb_sunny_outlined,
                color: AppColors.accent,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${w.temperature.toStringAsFixed(1)}°C',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    w.description,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Lembap ${w.humidity}%',
                  style: const TextStyle(
                    color: AppColors.body,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Angin ${w.windSpeed.toStringAsFixed(1)} m/s',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
