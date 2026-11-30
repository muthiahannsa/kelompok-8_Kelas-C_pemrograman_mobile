import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../wisata/wisata_model.dart';
import '../wisata/wisata_provider.dart';
import '../wisata/wisata_widgets.dart';
import 'trip_actions.dart';
import 'trip_model.dart';
import 'trip_provider.dart';
import 'trip_route_screen.dart';

/// Halaman Detail Perjalanan: daftar destinasi terurut (drag-and-drop),
/// tambah destinasi satu provinsi, lihat peta rute, dan navigasi.
class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  final Set<String> _removingIds = {};
  bool _isReordering = false;

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  List<Wisata> _resolveDestinations(
    TripPlan trip,
    WisataProvider wisataProvider,
  ) {
    final map = {for (final w in wisataProvider.daftarWisata) w.id: w};
    return [
      for (final id in trip.destinasiIds)
        if (map[id] != null) map[id]!,
    ];
  }

  Future<void> _onReorder(
    TripPlan trip,
    List<Wisata> destinations,
    int oldIndex,
    int newIndex,
  ) async {
    if (_isReordering) return;
    if (oldIndex == newIndex) return;

    final reordered = List<Wisata>.of(destinations);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    final urutanBaru = [
      ...reordered.map((w) => w.id),
      // Pertahankan ID bila ada yang belum termuat di cache WisataProvider
      for (final id in trip.destinasiIds)
        if (!reordered.any((w) => w.id == id)) id,
    ];

    setState(() => _isReordering = true);
    try {
      await context.read<TripProvider>().ubahUrutan(trip.id, urutanBaru);
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _isReordering = false);
    }
  }

  Future<void> _hapusDestinasi(TripPlan trip, Wisata wisata) async {
    if (_removingIds.contains(wisata.id)) return;
    setState(() => _removingIds.add(wisata.id));

    try {
      await context.read<TripProvider>().hapusDestinasi(trip.id, wisata.id);
      if (!mounted) return;
      _snack('"${wisata.nama}" dihapus dari perjalanan.');
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _removingIds.remove(wisata.id));
    }
  }

  Future<void> _bukaTambahDestinasiSheet(TripPlan trip) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _AddDestinationSheet(tripId: trip.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripProvider = context.watch<TripProvider>();
    final wisataProvider = context.watch<WisataProvider>();
    final trip = tripProvider.getById(widget.tripId);

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(
          leading: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Center(
              child: GlassCircleButton(
                icon: Icons.arrow_back_ios_new_rounded,
                tooltip: 'Kembali',
                size: 40,
                iconSize: 18,
                onTap: () => Navigator.pop(context),
              ),
            ),
          ),
          title: const Text('Detail Perjalanan'),
        ),
        body: AmbientBackground(
          child: tripProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : EmptyState(
                  icon: Icons.map_outlined,
                  title: 'Perjalanan tidak ditemukan',
                  subtitle: 'Rencana perjalanan ini mungkin sudah dihapus.',
                  actionLabel: 'Kembali',
                  onAction: () => Navigator.pop(context),
                ),
        ),
      );
    }

    final destinations = _resolveDestinations(trip, wisataProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: GlassCircleButton(
              icon: Icons.arrow_back_ios_new_rounded,
              tooltip: 'Kembali',
              size: 40,
              iconSize: 18,
              onTap: () => Navigator.pop(context),
            ),
          ),
        ),
        title: Text(
          trip.nama,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Menu perjalanan',
            onSelected: (value) async {
              if (value == 'rename') {
                await showRenameTripSheet(context, tripProvider, trip);
              } else if (value == 'delete') {
                final deleted =
                    await confirmAndDeleteTrip(context, tripProvider, trip);
                if (deleted && context.mounted) {
                  Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Ubah nama'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    SizedBox(width: 10),
                    Text('Hapus', style: TextStyle(color: AppColors.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: AmbientBackground(
        child: Column(
          children: [
            // Chip ringkasan & tombol "+ Tambah"
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.edge,
                8,
                AppSpacing.edge,
                12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _DetailChip(
                          label: '${destinations.length} Destinasi',
                          highlighted: true,
                        ),
                        _DetailChip(
                          icon: Icons.place_rounded,
                          label: trip.provinsi,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: trip.destinasiIds.length >= TripPlan.maxDestinasi
                        ? () => _snack(
                              'Maksimal ${TripPlan.maxDestinasi} destinasi per perjalanan.',
                              isError: true,
                            )
                        : () => _bukaTambahDestinasiSheet(trip),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
            ),

            // Daftar destinasi terurut atau empty/loading state
            Expanded(
              child: wisataProvider.isLoading && destinations.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : wisataProvider.errorMessage != null && destinations.isEmpty
                      ? EmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'Gagal Memuat Destinasi',
                          subtitle: wisataProvider.errorMessage!,
                        )
                      : destinations.isEmpty
                          ? SingleChildScrollView(
                              child: EmptyState(
                                icon: Icons.add_location_alt_outlined,
                                title: 'Belum ada destinasi',
                                subtitle:
                                    'Tambahkan destinasi wisata di ${trip.provinsi} untuk menyusun rute perjalanan.',
                                actionLabel: '+ Tambah Destinasi',
                                onAction: () =>
                                    _bukaTambahDestinasiSheet(trip),
                              ),
                            )
                          : Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.edge,
                                    0,
                                    AppSpacing.edge,
                                    8,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.drag_indicator_rounded,
                                        size: 15,
                                        color: AppColors.muted,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Seret untuk mengubah urutan kunjungan',
                                          style: textTheme.bodySmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: ReorderableListView.builder(
                                    buildDefaultDragHandles: false,
                                    padding: const EdgeInsets.fromLTRB(
                                      AppSpacing.edge,
                                      0,
                                      AppSpacing.edge,
                                      16,
                                    ),
                                    itemCount: destinations.length,
                                    onReorderItem: (oldIndex, newIndex) =>
                                        _onReorder(
                                      trip,
                                      destinations,
                                      oldIndex,
                                      newIndex,
                                    ),
                                    proxyDecorator: (child, index, animation) {
                                      return Material(
                                        color: Colors.transparent,
                                        elevation: 8,
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.panelSmall,
                                        ),
                                        child: child,
                                      );
                                    },
                                    itemBuilder: (context, index) {
                                      final wisata = destinations[index];
                                      final isRemoving =
                                          _removingIds.contains(wisata.id);

                                      return Padding(
                                        key: ValueKey(wisata.id),
                                        padding: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        child: _DestinationStopCard(
                                          index: index,
                                          wisata: wisata,
                                          isRemoving: isRemoving,
                                          onTap: () =>
                                              openWisataDetail(context, wisata),
                                          onDelete: () =>
                                              _hapusDestinasi(trip, wisata),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
            ),

            // Bar aksi bawah
            Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.edge,
                12,
                AppSpacing.edge,
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.94),
                border: const Border(top: BorderSide(color: AppColors.line)),
                boxShadow: AppShadows.floating,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: destinations.isEmpty
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TripRouteScreen(tripId: trip.id),
                                ),
                              );
                            },
                      icon: const Icon(Icons.map_outlined, size: 19),
                      label: const Text('Lihat di Peta'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: destinations.isEmpty
                          ? null
                          : () => launchTripGoogleMapsNavigation(
                                context,
                                destinations,
                              ),
                      icon: const Icon(Icons.navigation_rounded, size: 19),
                      label: const Text('Mulai Navigasi'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({
    required this.label,
    this.icon,
    this.highlighted = false,
  });

  final String label;
  final IconData? icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: highlighted
            ? AppColors.accent.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.06),
        shape: StadiumBorder(
          side: BorderSide(
            color: highlighted
                ? AppColors.accent.withValues(alpha: 0.36)
                : AppColors.line,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.accent),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: highlighted ? AppColors.accent : AppColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DestinationStopCard extends StatelessWidget {
  const _DestinationStopCard({
    required this.index,
    required this.wisata,
    required this.isRemoving,
    required this.onTap,
    required this.onDelete,
  });

  final int index;
  final Wisata wisata;
  final bool isRemoving;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      radius: AppRadii.panelSmall,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.panelSmall),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
            child: Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.drag_indicator_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: AppColors.accentText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: WisataImage(
                      url: wisata.gambarUrl,
                      kategori: wisata.kategori,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        wisata.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        wisata.provinsi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus dari perjalanan',
                  onPressed: isRemoving ? null : onDelete,
                  icon: isRemoving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                          size: 20,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddDestinationSheet extends StatefulWidget {
  const _AddDestinationSheet({required this.tripId});

  final String tripId;

  @override
  State<_AddDestinationSheet> createState() => _AddDestinationSheetState();
}

class _AddDestinationSheetState extends State<_AddDestinationSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _addingId;
  String? _errorText;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _tambah(TripPlan trip, Wisata wisata) async {
    if (_addingId != null) return;
    setState(() {
      _addingId = wisata.id;
      _errorText = null;
    });

    try {
      await context.read<TripProvider>().tambahDestinasi(trip.id, wisata);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${wisata.nama}" ditambahkan ke perjalanan.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _addingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<TripProvider>().getById(widget.tripId);
    final wisataProvider = context.watch<WisataProvider>();
    final textTheme = Theme.of(context).textTheme;

    if (trip == null) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Rencana perjalanan tidak tersedia.'),
        ),
      );
    }

    final existingIds = trip.destinasiIds.toSet();
    final sameProvince = wisataProvider.daftarWisata
        .where(
          (w) => trip.cocokProvinsi(w.provinsi) && !existingIds.contains(w.id),
        )
        .toList();

    final queryLower = _query.trim().toLowerCase();
    final candidates = queryLower.isEmpty
        ? sameProvince
        : sameProvince
            .where((w) => w.nama.toLowerCase().contains(queryLower))
            .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (sheetCtx, scrollController) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.edge,
                  0,
                  AppSpacing.edge,
                  10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tambah Destinasi', style: textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.34),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Hanya destinasi di ${trip.provinsi} yang bisa dipilih',
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Cari destinasi di ${trip.provinsi}...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Bersihkan',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _errorText!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: wisataProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : candidates.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                sameProvince.isEmpty
                                    ? 'Semua destinasi di ${trip.provinsi} sudah ada di perjalanan ini.'
                                    : 'Tidak ada destinasi "${_query.trim()}" di ${trip.provinsi}.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.edge,
                              12,
                              AppSpacing.edge,
                              24,
                            ),
                            itemCount: candidates.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final w = candidates[index];
                              final addingThis = _addingId == w.id;
                              return GlassCard(
                                radius: AppRadii.panelSmall,
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        width: 50,
                                        height: 50,
                                        child: WisataImage(
                                          url: w.gambarUrl,
                                          kategori: w.kategori,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            w.nama,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.titleSmall,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${w.kategori} • ${w.provinsi}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(76, 38),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                      ),
                                      onPressed: _addingId != null
                                          ? null
                                          : () => _tambah(trip, w),
                                      child: addingThis
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.accentText,
                                              ),
                                            )
                                          : const Text('Tambah'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}
