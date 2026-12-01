import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../notifications/notification_service.dart';
import '../theme/app_theme.dart';
import 'edit_wisata_screen.dart';
import 'kategori.dart';
import 'wisata_model.dart';
import 'wisata_provider.dart';
import 'wisata_widgets.dart';

/// Halaman Beranda: atmosfer olive-moss gelap, top bar kaca, tipografi Inter
/// dua warna, pencarian pil kaca, chip filter, carousel, dan grid kaca 2 kolom.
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
    final searchCtrl = TextEditingController();

    final hasil = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheetCtx) {
        final daftar = provider.daftarProvinsi;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final q = searchCtrl.text.trim().toLowerCase();
            final filtered = q.isEmpty
                ? daftar
                : daftar.where((p) => p.toLowerCase().contains(q)).toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(ctx).bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.65,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: Text(
                          'Pilih Provinsi',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: TextField(
                          controller: searchCtrl,
                          onChanged: (_) => setSheetState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Cari nama provinsi...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: q.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      searchCtrl.clear();
                                      setSheetState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                          children: [
                            if (q.isEmpty)
                              _ProvinceTile(
                                icon: Icons.public_rounded,
                                label: 'Semua Provinsi',
                                selected: terpilih == null,
                                onTap: () => Navigator.pop(ctx, ''),
                              ),
                            for (final p in filtered)
                              _ProvinceTile(
                                icon: Icons.place_outlined,
                                label: p,
                                selected: terpilih == p,
                                onTap: () => Navigator.pop(ctx, p),
                              ),
                            if (filtered.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'Provinsi "$q" tidak ditemukan.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(ctx).textTheme.bodySmall,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    searchCtrl.dispose();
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
                          Expanded(
                            child: Text(
                              'Riwayat Notifikasi',
                              style: Theme.of(sheetCtx).textTheme.titleLarge,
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
    final cardExtent = 232.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 28.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: AmbientBackground(
          child: Consumer<WisataProvider>(
            builder: (context, provider, _) {
              final list = provider.filteredWisata;
              final recs = _recommendations(provider.daftarWisata);
              final hasProv = provider.selectedProvinsi != null;
              final hasCat = provider.selectedKategori != null;
              final isFiltering =
                  provider.searchQuery.isNotEmpty || hasProv || hasCat;

              return SafeArea(
                bottom: false,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _BerandaHeader(
                        userName: userName,
                        totalDestinasi: provider.daftarWisata.length,
                        onTapNotif: _bukaNotifikasi,
                        searchController: _searchController,
                        onSearchChanged: provider.searchWisata,
                        onTapSearch: widget.onOpenSearch,
                        onTapFilter: () => _pilihProvinsi(provider),
                        hasActiveFilter: hasProv,
                      ),
                    ),

                    // Chip kategori pil & provinsi aktif
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 68,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.edge,
                            vertical: 12,
                          ),
                          children: [
                            if (hasProv) ...[
                              AppFilterChip(
                                label: provider.selectedProvinsi!,
                                icon: Icons.place_rounded,
                                trailingIcon: Icons.close_rounded,
                                selected: true,
                                onTap: () => provider.filterByProvinsi(null),
                              ),
                              const SizedBox(width: 8),
                            ],
                            AppFilterChip(
                              label: 'Semua',
                              icon: Icons.explore_rounded,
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
                                icon: KategoriWisata.ikon(k),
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

                    const SliverToBoxAdapter(child: SizedBox(height: 6)),

                    // Carousel "Destinasi Pilihan"
                    if (!isFiltering && recs.isNotEmpty) ...[
                      const SliverToBoxAdapter(
                        child: SectionHeader(
                          title: 'Destinasi Pilihan',
                          subtitle: 'Rekomendasi terbaik hari ini',
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      SliverToBoxAdapter(
                        child: RecommendationCarousel(
                          items: recs,
                          isFavorite: provider.isFavorite,
                          onToggleFavorite: (id) =>
                              _toggleFavorite(provider, id),
                          onEdit: isAdmin
                              ? (w) => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          EditWisataScreen(wisata: w),
                                    ),
                                  )
                              : null,
                          onDelete: isAdmin
                              ? (w) =>
                                  confirmAndDeleteWisata(context, provider, w)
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
                        title: isFiltering
                            ? 'Hasil Filter'
                            : 'Jelajahi Destinasi',
                        subtitle: provider.isLoading
                            ? null
                            : '${list.length} destinasi tersedia',
                        actionLabel: isFiltering
                            ? 'Reset'
                            : (widget.onOpenSearch != null
                                ? 'Lihat semua'
                                : null),
                        onAction: isFiltering
                            ? () {
                                _searchController.clear();
                                provider.searchWisata('');
                                provider.filterByKategori(null);
                                provider.filterByProvinsi(null);
                              }
                            : widget.onOpenSearch,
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
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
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
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header Beranda: top bar kaca, judul editorial 2 warna, search pil kaca
// ---------------------------------------------------------------------------

class _BerandaHeader extends StatelessWidget {
  const _BerandaHeader({
    required this.userName,
    required this.totalDestinasi,
    required this.onTapNotif,
    required this.searchController,
    required this.onSearchChanged,
    this.onTapSearch,
    required this.onTapFilter,
    required this.hasActiveFilter,
  });

  final String userName;
  final int totalDestinasi;
  final VoidCallback onTapNotif;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback? onTapSearch;
  final VoidCallback onTapFilter;
  final bool hasActiveFilter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.edge,
        12,
        AppSpacing.edge,
        6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top bar: avatar + pil sapaan kaca di kiri, notifikasi kaca di kanan atas
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent.withValues(alpha: 0.16),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.45),
                          width: 1.4,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/nura_logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                          child: Material(
                            color: Colors.white.withValues(alpha: 0.06),
                            shape: StadiumBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.13),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.explore_rounded,
                                    size: 15,
                                    color: AppColors.accent,
                                  ),
                                  const SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      'Halo, $userName',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelLarge?.copyWith(
                                        fontSize: 13,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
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
                        size: 42,
                        onTap: onTapNotif,
                      ),
                      if (hasUnread)
                        Positioned(
                          right: 3,
                          top: 3,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppColors.notifDot,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.background,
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

          const SizedBox(height: 22),

          // Branding NURA + subjudul jumlah destinasi
          Text(
            'NURA',
            style: textTheme.displaySmall?.copyWith(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: 3.5,
              height: 1.05,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Nuansa Nusantara',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.ink.withValues(alpha: 0.85),
              fontSize: 13,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            totalDestinasi > 0
                ? 'Selamat menjelajah • $totalDestinasi destinasi'
                : 'Selamat menjelajah Indonesia',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 18),

          // Kolom pencarian pil kaca gelap
          SearchPillField(
            controller: searchController,
            onChanged: onSearchChanged,
            onFilterTap: onTapFilter,
            hasActiveFilter: hasActiveFilter,
            onTap: onTapSearch,
          ),
        ],
      ),
    );
  }
}

class _ProvinceTile extends StatelessWidget {
  const _ProvinceTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? AppColors.accent.withValues(alpha: 0.14)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: Icon(
            icon,
            color: selected ? AppColors.accent : AppColors.muted,
          ),
          title: Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: selected ? AppColors.accent : AppColors.ink,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
          ),
          trailing: selected
              ? const Icon(Icons.check_rounded, color: AppColors.accent)
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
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
        color: AppColors.surfaceElevated,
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
              color: AppColors.accentText,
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
                          fontWeight: FontWeight.w600,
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
