import 'dart:convert';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../cuaca/weather_screen.dart';
import '../theme/app_theme.dart';
import 'kategori.dart';
import 'wisata_model.dart';
import 'wisata_provider.dart';

/// Urutan nama tampilan: `displayName`; jika kosong, bagian lokal email;
/// jika email kosong, `'Traveler'`. Dipakai bersama di Beranda dan Profil.
String displayUserName(User? user) {
  final displayName = user?.displayName?.trim() ?? '';
  if (displayName.isNotEmpty) return displayName;

  final email = user?.email?.trim() ?? '';
  if (email.isEmpty) return 'Traveler';
  final local = email.split('@').first;
  if (local.isEmpty) return 'Traveler';
  return local[0].toUpperCase() + local.substring(1);
}

/// Navigasi ke halaman detail (WeatherScreen) membawa data wisata.
void openWisataDetail(BuildContext context, Wisata wisata) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => WeatherScreen(
        wisataId: wisata.id,
        nama: wisata.nama,
        provinsi: wisata.provinsi,
        deskripsi: wisata.deskripsi,
        gambarUrl: wisata.gambarUrl,
        lat: wisata.lat,
        lon: wisata.lon,
        kategori: wisata.kategori,
        populer: wisata.populer,
      ),
    ),
  );
}

/// Bottom sheet "Ubah Nama" yang aman terhadap keyboard dan klik ganda.
Future<void> showEditNameSheet(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final currentName = displayUserName(auth.user);
  final messenger = ScaffoldMessenger.of(context);

  final updated = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheetCtx) => _EditNameSheet(
      initialName: currentName,
      onSuccess: () => Navigator.pop(sheetCtx, true),
    ),
  );

  if (updated == true && context.mounted) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Nama berhasil diubah')),
    );
  }
}

class _EditNameSheet extends StatefulWidget {
  const _EditNameSheet({
    required this.initialName,
    required this.onSuccess,
  });

  final String initialName;
  final VoidCallback onSuccess;

  @override
  State<_EditNameSheet> createState() => _EditNameSheetState();
}

class _EditNameSheetState extends State<_EditNameSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _isSaving = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_isSaving) return;
    setState(() => _serverError = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final error = await context.read<AuthProvider>().ubahNama(_controller.text);
    if (!mounted) return;

    if (error == null) {
      widget.onSuccess();
    } else {
      setState(() {
        _isSaving = false;
        _serverError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.edge,
        4,
        AppSpacing.edge,
        bottomInset + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ubah Nama',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Nama ini akan tampil di sapaan Beranda dan Profil.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              enabled: !_isSaving,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _simpan(),
              decoration: const InputDecoration(
                hintText: 'Masukkan nama lengkap atau panggilan',
                fillColor: AppColors.background,
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (val) {
                final v = val?.trim() ?? '';
                if (v.isEmpty) return 'Nama tidak boleh kosong.';
                if (v.length < 2) return 'Nama minimal 2 karakter.';
                if (v.length > 30) return 'Nama maksimal 30 karakter.';
                return null;
              },
            ),
            if (_serverError != null) ...[
              const SizedBox(height: 10),
              Text(
                _serverError!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _simpan,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog konfirmasi hapus destinasi wisata (dipakai oleh admin).
Future<bool> confirmAndDeleteWisata(
  BuildContext context,
  WisataProvider provider,
  Wisata wisata,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text(
        'Hapus Destinasi',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: Text('Yakin ingin menghapus "${wisata.nama}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return false;

  try {
    await provider.deleteWisata(wisata.id);
    if (!context.mounted) return true;
    messenger.showSnackBar(
      const SnackBar(content: Text('Destinasi berhasil dihapus.')),
    );
    return true;
  } catch (e) {
    if (!context.mounted) return false;
    messenger.showSnackBar(
      SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: AppColors.danger,
      ),
    );
    return false;
  }
}

// ---------------------------------------------------------------------------
// Efek kaca (BackdropFilter dalam ClipRRect)
// ---------------------------------------------------------------------------

/// Tombol kaca bulat dengan area sentuh minimal 44dp.
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 44,
    this.iconSize = 20,
    this.iconColor = Colors.white,
    this.fillColor,
    this.borderColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color iconColor;
  final Color? fillColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final button = ClipRRect(
      borderRadius: BorderRadius.circular(size / 2),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: fillColor ?? Colors.white.withValues(alpha: 0.20),
          shape: CircleBorder(
            side: BorderSide(
              color: borderColor ?? Colors.white.withValues(alpha: 0.30),
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: iconSize, color: iconColor),
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Panel kaca gelap untuk overlay teks di atas foto kartu.
class GlassDarkPanel extends StatelessWidget {
  const GlassDarkPanel({
    super.key,
    required this.child,
    this.radius = AppRadii.panel,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Gambar wisata (mendukung URL, base64, dan tampilan cadangan per kategori)
// ---------------------------------------------------------------------------

class WisataImage extends StatelessWidget {
  const WisataImage({
    super.key,
    required this.url,
    this.kategori = KategoriWisata.lainnya,
  });

  final String url;
  final String kategori;

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return _ImageFallback(kategori: kategori);

    if (trimmed.startsWith('data:image')) {
      try {
        final commaIdx = trimmed.indexOf(',');
        if (commaIdx != -1) {
          final bytes = base64Decode(trimmed.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => _ImageFallback(kategori: kategori),
          );
        }
      } catch (_) {
        return _ImageFallback(kategori: kategori);
      }
    }

    return Image.network(
      trimmed,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
          child: child,
        );
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _ImageFallback(kategori: kategori);
      },
      errorBuilder: (_, _, _) => _ImageFallback(kategori: kategori),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.kategori});

  final String kategori;

  @override
  Widget build(BuildContext context) {
    final colors = KategoriWisata.warna(kategori);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(
          KategoriWisata.ikon(kategori),
          size: 48,
          color: Colors.white.withValues(alpha: 0.72),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tombol favorit bulat putih
// ---------------------------------------------------------------------------

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
    this.size = 44,
    this.iconSize = 20,
  });

  final bool isFavorite;
  final VoidCallback onTap;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: AppColors.ink.withValues(alpha: 0.14),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: iconSize,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kolom pencarian pil + tombol filter
// ---------------------------------------------------------------------------

class SearchPillField extends StatelessWidget {
  const SearchPillField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onFilterTap,
    this.hasActiveFilter = false,
    this.withShadow = true,
    this.hintText = 'Cari destinasi wisata...',
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;
  final bool hasActiveFilter;
  final bool withShadow;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: withShadow ? null : Border.all(color: AppColors.line),
        boxShadow: withShadow
            ? [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          const Icon(
            Icons.search_rounded,
            color: AppColors.searchIcon,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13.5,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'Hapus pencarian',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.muted,
                ),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              );
            },
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: 'Filter provinsi',
                icon: const Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: AppColors.searchIcon,
                ),
                onPressed: onFilterTap,
              ),
              if (hasActiveFilter)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.notifDot,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chip kategori pil
// ---------------------------------------------------------------------------

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accent : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.accent : AppColors.line,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.touchMin),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(
                  trailingIcon,
                  size: 18,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Judul bagian + tautan aksi
// ---------------------------------------------------------------------------

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.edge),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carousel Destinasi Pilihan (kartu besar radius 30)
// ---------------------------------------------------------------------------

class RecommendationCarousel extends StatelessWidget {
  const RecommendationCarousel({
    super.key,
    required this.items,
    required this.isFavorite,
    required this.onToggleFavorite,
    this.onEdit,
    this.onDelete,
  });

  final List<Wisata> items;
  final bool Function(String id) isFavorite;
  final void Function(String id) onToggleFavorite;
  final void Function(Wisata wisata)? onEdit;
  final void Function(Wisata wisata)? onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.edge),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.card),
        itemBuilder: (context, index) {
          final w = items[index];
          return SizedBox(
            width: 312,
            child: _LargeWisataCard(
              wisata: w,
              isFavorite: isFavorite(w.id),
              onToggleFavorite: () => onToggleFavorite(w.id),
              onEdit: onEdit != null ? () => onEdit!(w) : null,
              onDelete: onDelete != null ? () => onDelete!(w) : null,
            ),
          );
        },
      ),
    );
  }
}

class _LargeWisataCard extends StatelessWidget {
  const _LargeWisataCard({
    required this.wisata,
    required this.isFavorite,
    required this.onToggleFavorite,
    this.onEdit,
    this.onDelete,
  });

  final Wisata wisata;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final kategori = KategoriWisata.normalisasi(wisata.kategori);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      child: Material(
        color: AppColors.surface,
        child: InkWell(
          onTap: () => openWisataDetail(context, wisata),
          child: Stack(
            fit: StackFit.expand,
            children: [
              WisataImage(url: wisata.gambarUrl, kategori: kategori),
              Positioned(
                top: 12,
                left: 12,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onEdit != null) ...[
                      GlassCircleButton(
                        icon: Icons.edit_rounded,
                        tooltip: 'Edit',
                        size: 36,
                        iconSize: 16,
                        onTap: onEdit!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onDelete != null)
                      GlassCircleButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Hapus',
                        size: 36,
                        iconSize: 16,
                        onTap: onDelete!,
                      ),
                  ],
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: FavoriteButton(
                  isFavorite: isFavorite,
                  onTap: onToggleFavorite,
                  size: 40,
                  iconSize: 19,
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: GlassDarkPanel(
                  radius: AppRadii.panelSmall,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              wisata.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              wisata.provinsi,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: ShapeDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          kategori,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu grid 2 kolom (radius 26)
// ---------------------------------------------------------------------------

class WisataGridCard extends StatelessWidget {
  const WisataGridCard({
    super.key,
    required this.wisata,
    required this.isFavorite,
    required this.onToggleFavorite,
    this.onEdit,
    this.onDelete,
  });

  final Wisata wisata;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final kategori = KategoriWisata.normalisasi(wisata.kategori);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.cardSmall),
      child: Material(
        color: AppColors.surface,
        child: InkWell(
          onTap: () => openWisataDetail(context, wisata),
          child: Stack(
            fit: StackFit.expand,
            children: [
              WisataImage(url: wisata.gambarUrl, kategori: kategori),
              Positioned(
                top: 10,
                left: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onEdit != null) ...[
                      GlassCircleButton(
                        icon: Icons.edit_rounded,
                        tooltip: 'Edit',
                        size: 34,
                        iconSize: 15,
                        onTap: onEdit!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onDelete != null)
                      GlassCircleButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Hapus',
                        size: 34,
                        iconSize: 15,
                        onTap: onDelete!,
                      ),
                  ],
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: FavoriteButton(
                  isFavorite: isFavorite,
                  onTap: onToggleFavorite,
                  size: 38,
                  iconSize: 18,
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: GlassDarkPanel(
                  radius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        wisata.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        wisata.provinsi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Skeleton & Empty state
// ---------------------------------------------------------------------------

class WisataGridSkeleton extends StatefulWidget {
  const WisataGridSkeleton({super.key, this.count = 4});

  final int count;

  @override
  State<WisataGridSkeleton> createState() => _WisataGridSkeletonState();
}

class _WisataGridSkeletonState extends State<WisataGridSkeleton>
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
      builder: (context, _) {
        final color = Color.lerp(
          AppColors.line,
          AppColors.surface,
          _controller.value * 0.6,
        );
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.edge),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.card,
            crossAxisSpacing: AppSpacing.card,
            mainAxisExtent: 204,
          ),
          itemCount: widget.count,
          itemBuilder: (_, _) => Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadii.cardSmall),
            ),
          ),
        );
      },
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: AppColors.accent),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
