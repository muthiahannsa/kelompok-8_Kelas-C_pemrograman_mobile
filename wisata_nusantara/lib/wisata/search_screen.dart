import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../theme/app_theme.dart';
import 'edit_wisata_screen.dart';
import 'kategori.dart';
import 'wisata_model.dart';
import 'wisata_provider.dart';
import 'wisata_widgets.dart';

/// Halaman Cari — latar gelap atmosferik, pencarian pil kaca, chip filter,
/// grid kaca 2 kolom, empty state, dan tombol reset filter.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.autofocus = false});

  final bool autofocus;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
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
      builder: (sheetContext) {
        final daftar = provider.daftarProvinsi;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.6,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Pilih Provinsi',
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                ),
                ListTile(
                  title: const Text('Semua Provinsi'),
                  trailing: (terpilih == null || terpilih.isEmpty)
                      ? const Icon(Icons.check_rounded, color: AppColors.accent)
                      : null,
                  onTap: () => Navigator.pop(sheetContext, ''),
                ),
                for (final provinsi in daftar)
                  ListTile(
                    title: Text(provinsi),
                    trailing: terpilih == provinsi
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.accent,
                          )
                        : null,
                    onTap: () => Navigator.pop(sheetContext, provinsi),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (hasil == null) return;
    provider.filterByProvinsi(hasil.isEmpty ? null : hasil);
  }

  void _resetFilter(WisataProvider provider) {
    _searchController.clear();
    provider.resetFilter();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: AmbientBackground(
        child: Consumer<WisataProvider>(
          builder: (context, provider, _) {
            if (_searchController.text != provider.searchQuery &&
                provider.searchQuery.isEmpty) {
              _searchController.text = '';
            }

            final hasCat = provider.selectedKategori?.isNotEmpty ?? false;
            final hasProv = provider.selectedProvinsi?.isNotEmpty ?? false;
            final list = provider.filteredWisata;
            final isFiltering =
                provider.searchQuery.isNotEmpty || hasCat || hasProv;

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
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (Navigator.canPop(context)) ...[
                                GlassCircleButton(
                                  icon: Icons.arrow_back_ios_new_rounded,
                                  tooltip: 'Kembali',
                                  size: 40,
                                  iconSize: 18,
                                  onTap: () => Navigator.pop(context),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Text(
                                  'Cari Destinasi',
                                  style: Theme.of(context).textTheme.displaySmall,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Temukan pantai, gunung, candi, dan lainnya',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.muted),
                          ),
                          const SizedBox(height: AppSpacing.section),
                          SearchPillField(
                            controller: _searchController,
                            onChanged: provider.searchWisata,
                            hintText: 'Cari nama wisata...',
                            onFilterTap: () => _pilihProvinsi(provider),
                            hasActiveFilter: hasProv,
                            withShadow: false,
                            autofocus: widget.autofocus,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildFilterChips(provider, hasCat, hasProv),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.edge,
                        0,
                        AppSpacing.edge,
                        12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              provider.isLoading
                                  ? 'Memuat...'
                                  : '${list.length} destinasi'
                                      '${isFiltering ? ' ditemukan' : ' tersedia'}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (isFiltering)
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _resetFilter(provider),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'Reset filter',
                                  style: TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  ..._buildGrid(auth, provider, list, isFiltering),
                  const SliverToBoxAdapter(child: SizedBox(height: 120)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterChips(
    WisataProvider provider,
    bool hasCat,
    bool hasProv,
  ) {
    final terpilih = provider.selectedKategori;
    return SizedBox(
      height: 72,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.edge,
          vertical: AppSpacing.section,
        ),
        children: [
          AppFilterChip(
            label: 'Semua',
            icon: Icons.explore_rounded,
            selected: !hasCat && !hasProv,
            onTap: () => _resetFilter(provider),
          ),
          for (final k in KategoriWisata.untukFilter) ...[
            const SizedBox(width: 8),
            AppFilterChip(
              label: k,
              icon: KategoriWisata.ikon(k),
              selected: terpilih == k,
              onTap: () =>
                  provider.filterByKategori(terpilih == k ? null : k),
            ),
          ],
          const SizedBox(width: 8),
          AppFilterChip(
            label: hasProv ? provider.selectedProvinsi! : 'Provinsi',
            icon: Icons.place_rounded,
            trailingIcon: Icons.keyboard_arrow_down_rounded,
            selected: hasProv,
            onTap: () => _pilihProvinsi(provider),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGrid(
    AuthProvider auth,
    WisataProvider provider,
    List<Wisata> list,
    bool isFiltering,
  ) {
    if (provider.isLoading) {
      return [const SliverToBoxAdapter(child: WisataGridSkeleton())];
    }

    if (list.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Destinasi tidak ditemukan',
            subtitle: isFiltering
                ? 'Coba kata kunci, kategori, atau provinsi lain.'
                : 'Belum ada destinasi wisata.',
            actionLabel: isFiltering ? 'Reset filter' : null,
            onAction: isFiltering ? () => _resetFilter(provider) : null,
          ),
        ),
      ];
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cardExtent = 232.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 28.0);

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.edge),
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
                onToggleFavorite: () => _toggleFavorite(provider, w.id),
                onEdit: auth.isAdmin
                    ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditWisataScreen(wisata: w),
                          ),
                        )
                    : null,
                onDelete: auth.isAdmin
                    ? () => confirmAndDeleteWisata(context, provider, w)
                    : null,
              );
            },
            childCount: list.length,
          ),
        ),
      ),
    ];
  }
}
