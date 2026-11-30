import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../notifications/notification_service.dart';
import '../theme/app_theme.dart';
import 'add_wisata_screen.dart';
import 'edit_wisata_screen.dart';
import 'kategori.dart';
import 'wisata_model.dart';
import 'wisata_provider.dart';
import 'wisata_widgets.dart';

/// Halaman Beranda: header gradasi teal bergelombang dengan foto kanan,
/// sapaan & edit nama, pencarian pil, kategori, carousel pilihan, dan grid.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onOpenSearch});

  final VoidCallback? onOpenSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  List<Wisata> _recommendations(List<Wisata> all) {
    var pool = all.where((w) => w.populer).toList();
    if (pool.isEmpty) pool = List<Wisata>.of(all);
    if (pool.isEmpty) return [];

    pool.sort((a, b) => a.id.compareTo(b.id));
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    pool.shuffle(Random(now.year * 1000 + dayOfYear));
    return pool.take(6).toList();
  }

  Future<void> _toggleFavorite(WisataProvider provider, String id) async {
    try {
      await provider.toggleFavorite(id);
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  Future<void> _pilihProvinsi(WisataProvider provider) async {
    final terpilih = provider.selectedProvinsi;

    final hasil = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheetCtx) {
        final daftar = provider.daftarProvinsi;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.6,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Pilih Provinsi',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.public_rounded),
                  title: const Text('Semua Provinsi'),
                  trailing: terpilih == null
                      ? const Icon(Icons.check_rounded, color: AppColors.accent)
                      : null,
                  onTap: () => Navigator.pop(sheetCtx, ''),
                ),
                for (final p in daftar)
                  ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(p),
                    trailing: terpilih == p
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.accent,
                          )
                        : null,
                    onTap: () => Navigator.pop(sheetCtx, p),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (hasil == null || !mounted) return;
    provider.filterByProvinsi(hasil.isEmpty ? null : hasil);
  }

  Future<void> _bukaNotifikasi() async {
    final notif = NotificationService();
    notif.markAllAsRead();

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheetCtx) {
        return ValueListenableBuilder<List<AppNotification>>(
          valueListenable: notif.historyNotifier,
          builder: (_, riwayat, _) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.65,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Riwayat Notifikasi',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          if (riwayat.isNotEmpty)
                            TextButton(
                              onPressed: () =>
                                  notif.historyNotifier.value = const [],
                              child: const Text('Bersihkan'),
                            ),
                        ],
                      ),
                    ),
                    if (riwayat.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Belum ada notifikasi masuk.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: riwayat.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) =>
                              _NotificationTile(item: riwayat[i]),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final userName = displayUserName(auth.user);
    final isAdmin = auth.isAdmin;

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cardExtent = 204.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 28.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Consumer<WisataProvider>(
          builder: (context, provider, _) {
            final list = provider.filteredWisata;
            final recs = _recommendations(provider.daftarWisata);
            final hasProv = provider.selectedProvinsi != null;
            final hasCat = provider.selectedKategori != null;
            final isFiltering =
                provider.searchQuery.isNotEmpty || hasProv || hasCat;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _BerandaHeader(
                    userName: userName,
                    onTapEditName: () => showEditNameSheet(context),
                    onTapNotif: _bukaNotifikasi,
                    searchController: _searchController,
                    onSearchChanged: provider.searchWisata,
                    onTapFilter: () => _pilihProvinsi(provider),
                    hasActiveFilter: hasProv,
                  ),
                ),

                // Chip kategori pil
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 68,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.edge,
                        vertical: 12,
                      ),
                      children: [
                        AppFilterChip(
                          label: 'Semua',
                          selected: !hasCat && !hasProv,
                          onTap: () {
                            _searchController.clear();
                            provider.searchWisata('');
                            provider.filterByKategori(null);
                            provider.filterByProvinsi(null);
                          },
                        ),
                        for (final k in KategoriWisata.untukFilter) ...[
                          const SizedBox(width: 8),
                          AppFilterChip(
                            label: k,
                            selected: provider.selectedKategori == k,
                            onTap: () => provider.filterByKategori(
                              provider.selectedKategori == k ? null : k,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Carousel "Destinasi Pilihan"
                if (!isFiltering && recs.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: SectionHeader(title: 'Destinasi Pilihan'),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  SliverToBoxAdapter(
                    child: RecommendationCarousel(
                      items: recs,
                      isFavorite: provider.isFavorite,
                      onToggleFavorite: (id) => _toggleFavorite(provider, id),
                      onEdit: isAdmin
                          ? (w) => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EditWisataScreen(wisata: w),
                                ),
                              )
                          : null,
                      onDelete: isAdmin
                          ? (w) => confirmAndDeleteWisata(context, provider, w)
                          : null,
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.section + 6),
                  ),
                ],

                // Bagian "Jelajahi Destinasi" + "Lihat semua"
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Jelajahi Destinasi',
                    actionLabel: widget.onOpenSearch != null
                        ? 'Lihat semua'
                        : null,
                    onAction: widget.onOpenSearch,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),

                if (provider.isLoading)
                  const SliverToBoxAdapter(child: WisataGridSkeleton())
                else if (list.isEmpty)
                  SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.explore_off_rounded,
                      title: 'Destinasi tidak ditemukan',
                      subtitle: isFiltering
                          ? 'Coba kata kunci, kategori, atau provinsi lain.'
                          : 'Belum ada destinasi wisata tersimpan.',
                      actionLabel: isFiltering ? 'Reset filter' : null,
                      onAction: isFiltering
                          ? () {
                              _searchController.clear();
                              provider.searchWisata('');
                              provider.filterByKategori(null);
                              provider.filterByProvinsi(null);
                            }
                          : null,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.edge,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: AppSpacing.card,
                        crossAxisSpacing: AppSpacing.card,
                        mainAxisExtent: cardExtent,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) {
                          final w = list[i];
                          return WisataGridCard(
                            wisata: w,
                            isFavorite: provider.isFavorite(w.id),
                            onToggleFavorite: () =>
                                _toggleFavorite(provider, w.id),
                            onEdit: isAdmin
                                ? () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            EditWisataScreen(wisata: w),
                                      ),
                                    )
                                : null,
                            onDelete: isAdmin
                                ? () => confirmAndDeleteWisata(
                                      context,
                                      provider,
                                      w,
                                    )
                                : null,
                          );
                        },
                        childCount: list.length,
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            );
          },
        ),
        floatingActionButton: isAdmin
            ? Padding(
                padding: const EdgeInsets.only(bottom: 84),
                child: FloatingActionButton(
                  tooltip: 'Tambah Destinasi',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddWisataScreen()),
                  ),
                  child: const Icon(Icons.add_rounded, size: 28),
                ),
              )
            : null,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header Beranda: gradasi teal, foto kanan memudar, gelombang bawah, doodle
// ---------------------------------------------------------------------------

class _BerandaHeader extends StatelessWidget {
  const _BerandaHeader({
    required this.userName,
    required this.onTapEditName,
    required this.onTapNotif,
    required this.searchController,
    required this.onSearchChanged,
    required this.onTapFilter,
    required this.hasActiveFilter,
  });

  final String userName;
  final VoidCallback onTapEditName;
  final VoidCallback onTapNotif;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onTapFilter;
  final bool hasActiveFilter;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final headerHeight = topPadding + 232;

    return SizedBox(
      height: headerHeight,
      child: Stack(
        children: [
          // Latar gradasi teal + foto kanan + gelombang bawah
          Positioned.fill(
            child: ClipPath(
              clipper: _HeaderWaveClipper(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: AppColors.headerGradient),
                  ),
                  Positioned(
                    right: -12,
                    top: 0,
                    bottom: 0,
                    width: 245,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) => const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Colors.transparent, Colors.white],
                        stops: [0.0, 0.55],
                      ).createShader(rect),
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (rect) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.white],
                          stops: [0.05, 0.48],
                        ).createShader(rect),
                        child: Image.asset(
                          'assets/images/header.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Konten header
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.edge,
              topPadding + 10,
              AppSpacing.edge,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris avatar + sapaan + edit nama + tombol notifikasi
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.8),
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        userName[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: onTapEditName,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Halo, $userName 👋',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.edit_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                              const Text(
                                'Selamat menjelajah Indonesia!',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedBuilder(
                      animation: NotificationService().historyNotifier,
                      builder: (_, _) {
                        final hasUnread = NotificationService().unreadCount > 0;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GlassCircleButton(
                              icon: Icons.notifications_none_rounded,
                              tooltip: 'Notifikasi',
                              onTap: onTapNotif,
                            ),
                            if (hasUnread)
                              Positioned(
                                right: 4,
                                top: 4,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.notifDot,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Judul "Wisata Nusantara" miring + hiasan doodle gunung & garis kuning
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _HeaderDoodlePainter()),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Wisata Nusantara',
                        style: GoogleFonts.caveat(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          height: 1.05,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Kolom pencarian pil putih
                SearchPillField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  onFilterTap: onTapFilter,
                  hasActiveFilter: hasActiveFilter,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..lineTo(0, h - 24)
      ..quadraticBezierTo(w * 0.25, h, w * 0.52, h - 18)
      ..quadraticBezierTo(w * 0.78, h - 34, w, h - 14)
      ..lineTo(w, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _HeaderDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final yellowPaint = Paint()
      ..color = AppColors.headerLine
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final whitePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Garis bawah kuning melengkung
    final underline = Path()
      ..moveTo(6, size.height - 4)
      ..quadraticBezierTo(95, size.height - 10, 195, size.height - 4);
    canvas.drawPath(underline, yellowPaint);

    // Garis gunung kecil di kanan judul
    final mountain = Path()
      ..moveTo(214, size.height - 18)
      ..lineTo(226, size.height - 32)
      ..lineTo(234, size.height - 23)
      ..lineTo(242, size.height - 30)
      ..lineTo(252, size.height - 18);
    canvas.drawPath(mountain, whitePaint);

    // Tiga garis kecil di kanan atas
    canvas.drawLine(
      Offset(258, size.height - 34),
      Offset(264, size.height - 39),
      yellowPaint..strokeWidth = 2.0,
    );
    canvas.drawLine(
      Offset(263, size.height - 28),
      Offset(271, size.height - 30),
      yellowPaint,
    );
    canvas.drawLine(
      Offset(262, size.height - 22),
      Offset(269, size.height - 20),
      yellowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    final t = item.timestamp;
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_active_outlined,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Text(
                      '$hh:$mm',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.body,
                  style: const TextStyle(
                    color: AppColors.body,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
