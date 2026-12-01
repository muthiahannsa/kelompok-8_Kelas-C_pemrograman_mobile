import 'dart:convert';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        alamat: wisata.alamat,
        jamOperasional: wisata.jamOperasional,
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
                              color: AppColors.accentText,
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
// Latar atmosfer gelap & komponen kaca (Glassmorphism)
// ---------------------------------------------------------------------------

/// Latar obsidian dengan pendaran olive-moss lembut dari bagian atas.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.background),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.35, -0.95),
                  radius: 1.15,
                  colors: [
                    AppColors.ambientTop.withValues(alpha: 0.85),
                    AppColors.ambientMid.withValues(alpha: 0.55),
                    AppColors.background,
                  ],
                  stops: const [0.0, 0.44, 0.88],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, -0.78),
                  radius: 0.85,
                  colors: [
                    AppColors.pistachio.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Kartu kaca gelap dengan border tipis bercahaya.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.radius = AppRadii.panel,
    this.padding = const EdgeInsets.all(16),
    this.blur = 14,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.08),
                Colors.white.withValues(alpha: 0.03),
              ],
            ),
            color: AppColors.surface.withValues(alpha: 0.72),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Tombol kaca bulat dengan area sentuh minimal 44dp.
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 44,
    this.iconSize = 20,
    this.iconColor = AppColors.ink,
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
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: fillColor ?? Colors.white.withValues(alpha: 0.07),
          shape: CircleBorder(
            side: BorderSide(
              color: borderColor ?? Colors.white.withValues(alpha: 0.16),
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
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: const Color(0xFF0E130B).withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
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
// Efek tekan lembut & tombol favorit kaca
// ---------------------------------------------------------------------------

class _PressableScale extends StatefulWidget {
  const _PressableScale({required this.child});

  final Widget child;

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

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
    return Tooltip(
      message: isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: isFavorite
                  ? AppColors.accent
                  : const Color(0xFF0E130B).withValues(alpha: 0.62),
              shape: BoxShape.circle,
              border: Border.all(
                color: isFavorite
                    ? AppColors.pistachioSoft
                    : Colors.white.withValues(alpha: 0.22),
                width: 1.1,
              ),
              boxShadow: isFavorite ? AppShadows.neonGlow : AppShadows.card,
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      key: ValueKey(isFavorite),
                      size: iconSize,
                      color: isFavorite ? AppColors.accentText : AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kolom pencarian pil kaca gelap + tombol filter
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
    this.onTap,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;
  final bool hasActiveFilter;
  final bool withShadow;
  final String hintText;
  final VoidCallback? onTap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
            boxShadow: withShadow ? AppShadows.card : null,
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              const Icon(
                Icons.search_rounded,
                color: AppColors.searchIcon,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  autofocus: autofocus,
                  readOnly: onTap != null,
                  onTap: onTap,
                  textInputAction: TextInputAction.search,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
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
                      HapticFeedback.selectionClick();
                      controller.clear();
                      onChanged('');
                    },
                  );
                },
              ),
              Container(
                width: 1,
                height: 22,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              const SizedBox(width: 4),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Tooltip(
                    message: 'Filter provinsi',
                    child: Material(
                      color: hasActiveFilter
                          ? AppColors.accent.withValues(alpha: 0.18)
                          : Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onFilterTap();
                        },
                        child: SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: hasActiveFilter
                                ? AppColors.accent
                                : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (hasActiveFilter)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 6),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chip kategori pil kaca gelap / lime aktif
// ---------------------------------------------------------------------------

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: ShapeDecoration(
        color: selected
            ? AppColors.accent
            : Colors.white.withValues(alpha: 0.05),
        shape: StadiumBorder(
          side: BorderSide(
            color: selected
                ? AppColors.accent
                : Colors.white.withValues(alpha: 0.11),
          ),
        ),
        shadows: selected
            ? [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpacing.touchMin),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? AppColors.accentText : AppColors.accent,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: selected ? AppColors.accentText : AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 5),
                  Icon(
                    trailingIcon,
                    size: 16,
                    color: selected ? AppColors.accentText : AppColors.ink,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Judul bagian + tautan "Lihat semua"
// ---------------------------------------------------------------------------

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.edge),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.selectionClick();
                onAction!();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 11,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carousel Destinasi Pilihan (PageView + indikator neon lime)
// ---------------------------------------------------------------------------

class RecommendationCarousel extends StatefulWidget {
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
  State<RecommendationCarousel> createState() => _RecommendationCarouselState();
}

class _RecommendationCarouselState extends State<RecommendationCarousel> {
  late final PageController _pageController;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.87);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 204,
          child: PageView.builder(
            controller: _pageController,
            padEnds: false,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            onPageChanged: (index) => setState(() => _current = index),
            itemBuilder: (context, index) {
              final w = items[index];
              final isFirst = index == 0;
              final isLast = index == items.length - 1;
              return Padding(
                padding: EdgeInsets.only(
                  left: isFirst ? AppSpacing.edge : 0,
                  right: isLast ? AppSpacing.edge : AppSpacing.card,
                  bottom: 6,
                ),
                child: _LargeWisataCard(
                  wisata: w,
                  isFavorite: widget.isFavorite(w.id),
                  onToggleFavorite: () => widget.onToggleFavorite(w.id),
                  onEdit: widget.onEdit != null
                      ? () => widget.onEdit!(w)
                      : null,
                  onDelete: widget.onDelete != null
                      ? () => widget.onDelete!(w)
                      : null,
                ),
              );
            },
          ),
        ),
        if (items.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(items.length, (i) {
              final active = i == _current;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 5,
                width: active ? 22 : 5,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.accent
                      : Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _AdminActionPill extends StatelessWidget {
  const _AdminActionPill({this.onEdit, this.onDelete});

  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF0E130B).withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onEdit != null)
                _AdminIconAction(
                  icon: Icons.edit_rounded,
                  tooltip: 'Edit destinasi',
                  onTap: onEdit!,
                ),
              if (onEdit != null && onDelete != null)
                Container(
                  width: 1,
                  height: 15,
                  color: Colors.white.withValues(alpha: 0.22),
                ),
              if (onDelete != null)
                _AdminIconAction(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Hapus destinasi',
                  onTap: onDelete!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminIconAction extends StatelessWidget {
  const _AdminIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 15, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _CategoryGlassBadge extends StatelessWidget {
  const _CategoryGlassBadge({required this.kategori});

  final String kategori;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF0E130B).withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                KategoriWisata.ikon(kategori),
                size: 12.5,
                color: AppColors.accent,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  kategori,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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

    return _PressableScale(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.cardLarge),
          border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
          boxShadow: AppShadows.card,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.cardLarge),
          child: Material(
            color: AppColors.surface,
            child: InkWell(
              onTap: () => openWisataDetail(context, wisata),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WisataImage(url: wisata.gambarUrl, kategori: kategori),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.22),
                              Colors.transparent,
                              const Color(0xFF0A0D08).withValues(alpha: 0.85),
                            ],
                            stops: const [0.0, 0.40, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (onEdit != null || onDelete != null)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: _AdminActionPill(
                        onEdit: onEdit,
                        onDelete: onDelete,
                      ),
                    )
                  else
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 64,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: _CategoryGlassBadge(kategori: kategori),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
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
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontFamily: 'CrimsonText',
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.0,
                                        color: AppColors.ink,
                                      ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.place_rounded,
                                      size: 13,
                                      color: AppColors.accent,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        wisata.provinsi,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: AppColors.body),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_outward_rounded,
                              size: 18,
                              color: AppColors.accentText,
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
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu grid 2 kolom (dark glass card ala Suggested Actions)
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
    final textTheme = Theme.of(context).textTheme;

    return _PressableScale(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.cardSmall),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.07),
              Colors.white.withValues(alpha: 0.02),
            ],
          ),
          color: AppColors.surface,
          border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.cardSmall),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openWisataDetail(context, wisata),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          WisataImage(
                            url: wisata.gambarUrl,
                            kategori: kategori,
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.18),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.45],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (onEdit != null || onDelete != null)
                            Positioned(
                              top: 7,
                              left: 7,
                              child: _AdminActionPill(
                                onEdit: onEdit,
                                onDelete: onDelete,
                              ),
                            )
                          else
                            Positioned(
                              top: 7,
                              left: 7,
                              right: 46,
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: _CategoryGlassBadge(kategori: kategori),
                              ),
                            ),
                          Positioned(
                            top: 7,
                            right: 7,
                            child: FavoriteButton(
                              isFavorite: isFavorite,
                              onTap: onToggleFavorite,
                              size: 34,
                              iconSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(5, 9, 4, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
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
                                style: textTheme.titleSmall?.copyWith(
                                  fontFamily: 'CrimsonText',
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.0,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.place_rounded,
                                    size: 12,
                                    color: AppColors.accent,
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: Text(
                                      wisata.provinsi,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: wisata.populer
                                ? AppColors.accent
                                : Colors.white.withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                            border: wisata.populer
                                ? null
                                : Border.all(
                                    color: Colors.white.withValues(alpha: 0.12),
                                  ),
                          ),
                          child: Icon(
                            Icons.arrow_outward_rounded,
                            size: 13.5,
                            color: wisata.populer
                                ? AppColors.accentText
                                : AppColors.ink,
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
        final alpha = 0.04 + (_controller.value * 0.05);
        final blockColor = Colors.white.withValues(alpha: alpha);

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.edge),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.card,
            crossAxisSpacing: AppSpacing.card,
            mainAxisExtent: 232,
          ),
          itemCount: widget.count,
          itemBuilder: (_, _) => Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.cardSmall),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: blockColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(5, 10, 4, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 94,
                        height: 11,
                        decoration: BoxDecoration(
                          color: blockColor,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 64,
                        height: 9,
                        decoration: BoxDecoration(
                          color: blockColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.line),
            ),
            child: Icon(icon, size: 30, color: AppColors.accent),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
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
