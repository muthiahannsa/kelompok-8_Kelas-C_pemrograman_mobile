import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import 'wisata_provider.dart';
import 'wisata_widgets.dart';

/// Halaman Favorit — latar gelap atmosferik, judul Inter, grid kaca 2 kolom.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  Future<void> _toggleFavorite(
    BuildContext context,
    WisataProvider provider,
    String id,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await provider.toggleFavorite(id);
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cardExtent = 232.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 28.0);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: AmbientBackground(
        child: Consumer<WisataProvider>(
          builder: (context, provider, _) {
            final favList = provider.daftarWisata
                .where((w) => provider.isFavorite(w.id))
                .toList();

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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Favorit', style: textTheme.displaySmall),
                          const SizedBox(height: 4),
                          Text(
                            favList.isEmpty
                                ? 'Destinasi yang kamu simpan akan muncul di sini'
                                : '${favList.length} destinasi tersimpan',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (provider.isLoading)
                    const SliverToBoxAdapter(
                      child: WisataGridSkeleton(count: 4),
                    )
                  else if (favList.isEmpty)
                    const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.favorite_border_rounded,
                        title: 'Belum ada favorit',
                        subtitle:
                            'Ketuk ikon hati pada destinasi untuk menyimpannya di sini.',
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
                            final w = favList[i];
                            return WisataGridCard(
                              wisata: w,
                              isFavorite: true,
                              onToggleFavorite: () =>
                                  _toggleFavorite(context, provider, w.id),
                            );
                          },
                          childCount: favList.length,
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
    );
  }
}
