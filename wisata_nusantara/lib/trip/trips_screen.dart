import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../wisata/kategori.dart';
import '../wisata/wisata_model.dart';
import '../wisata/wisata_provider.dart';
import '../wisata/wisata_widgets.dart';
import 'create_trip_screen.dart';
import 'trip_actions.dart';
import 'trip_detail_screen.dart';
import 'trip_model.dart';
import 'trip_provider.dart';

/// Halaman Tab "Perjalanan": daftar rencana perjalanan pengguna dengan
/// gaya kaca gelap sesuai tema beranda dan favorit.
class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  void _bukaBuatPerjalanan(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateTripScreen()),
    );
  }

  Wisata? _destinasiPertama(TripPlan trip, Map<String, Wisata> byId) {
    for (final id in trip.destinasiIds) {
      final w = byId[id];
      if (w != null) return w;
    }
    return null;
  }

  int _jumlahDestinasiValid(TripPlan trip, Map<String, Wisata> byId) {
    if (byId.isEmpty) return trip.destinasiIds.length;
    return trip.destinasiIds.where(byId.containsKey).length;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: AmbientBackground(
        child: Consumer2<TripProvider, WisataProvider>(
          builder: (context, tripProvider, wisataProvider, _) {
            final trips = tripProvider.trips;
            final wisataById = {
              for (final w in wisataProvider.daftarWisata) w.id: w,
            };

            return SafeArea(
              bottom: false,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.edge,
                        14,
                        AppSpacing.edge,
                        AppSpacing.section,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rencana Perjalanan',
                                  style: textTheme.displaySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  tripProvider.isLoading
                                      ? 'Memuat rencana...'
                                      : trips.isEmpty
                                          ? 'Susun rute liburan dalam satu provinsi'
                                          : '${trips.length} rencana tersimpan',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          GlassCircleButton(
                            icon: Icons.add_rounded,
                            tooltip: 'Buat Perjalanan',
                            iconColor: AppColors.accent,
                            fillColor:
                                AppColors.accent.withValues(alpha: 0.14),
                            borderColor:
                                AppColors.accent.withValues(alpha: 0.38),
                            onTap: () => _bukaBuatPerjalanan(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (tripProvider.isLoading)
                    const SliverToBoxAdapter(child: _TripListSkeleton())
                  else if (tripProvider.errorMessage != null && trips.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Gagal Memuat Perjalanan',
                        subtitle: tripProvider.errorMessage!,
                        actionLabel: 'Coba Lagi',
                        onAction: tripProvider.muatUlang,
                      ),
                    )
                  else if (trips.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.map_outlined,
                        title: 'Belum ada rencana perjalanan',
                        subtitle:
                            'Yuk buat rencana perjalanan wisata pertamamu!',
                        actionLabel: 'Buat Perjalanan',
                        onAction: () => _bukaBuatPerjalanan(context),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.edge,
                      ),
                      sliver: SliverList.separated(
                        itemCount: trips.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.card),
                        itemBuilder: (context, index) {
                          final trip = trips[index];
                          final cover = _destinasiPertama(trip, wisataById);
                          final count = _jumlahDestinasiValid(trip, wisataById);

                          return _TripCard(
                            trip: trip,
                            coverWisata: cover,
                            jumlahDestinasi: count,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TripDetailScreen(tripId: trip.id),
                                ),
                              );
                            },
                            onRename: () => showRenameTripSheet(
                              context,
                              tripProvider,
                              trip,
                            ),
                            onDelete: () => confirmAndDeleteTrip(
                              context,
                              tripProvider,
                              trip,
                            ),
                          );
                        },
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 120)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.coverWisata,
    required this.jumlahDestinasi,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  final TripPlan trip;
  final Wisata? coverWisata;
  final int jumlahDestinasi;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      radius: AppRadii.cardSmall,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.cardSmall),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: WisataImage(
                      url: coverWisata?.gambarUrl ?? '',
                      kategori:
                          coverWisata?.kategori ?? KategoriWisata.lainnya,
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
                        trip.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_rounded,
                            size: 13.5,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              trip.provinsi,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: ShapeDecoration(
                          color: AppColors.accent.withValues(alpha: 0.14),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: AppColors.accent.withValues(alpha: 0.34),
                            ),
                          ),
                        ),
                        child: Text(
                          '$jumlahDestinasi Destinasi',
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Menu perjalanan',
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.muted,
                  ),
                  onSelected: (value) {
                    if (value == 'rename') {
                      onRename();
                    } else if (value == 'delete') {
                      onDelete();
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
                          Text(
                            'Hapus',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TripListSkeleton extends StatefulWidget {
  const _TripListSkeleton();

  @override
  State<_TripListSkeleton> createState() => _TripListSkeletonState();
}

class _TripListSkeletonState extends State<_TripListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        final blockColor =
            Colors.white.withValues(alpha: 0.04 + (_controller.value * 0.05));
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.edge),
          child: Column(
            children: List.generate(
              3,
              (i) => Padding(
                padding: EdgeInsets.only(bottom: i == 2 ? 0 : AppSpacing.card),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.cardSmall),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: blockColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 140,
                              height: 14,
                              decoration: BoxDecoration(
                                color: blockColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: 100,
                              height: 10,
                              decoration: BoxDecoration(
                                color: blockColor,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: 80,
                              height: 20,
                              decoration: BoxDecoration(
                                color: blockColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
