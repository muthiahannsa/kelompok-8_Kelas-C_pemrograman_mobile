import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../wisata/kategori.dart';
import '../wisata/wisata_model.dart';
import '../wisata/wisata_provider.dart';
import '../wisata/wisata_widgets.dart';
import 'trip_detail_screen.dart';
import 'trip_model.dart';
import 'trip_provider.dart';

/// Halaman Buat Perjalanan: mengisi nama dan memilih satu provinsi
/// yang terkunci untuk seluruh destinasi di dalam perjalanan.
class CreateTripScreen extends StatefulWidget {
  const CreateTripScreen({super.key});

  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();

  String? _selectedProvinsi;
  String? _provinsiError;
  String? _submitError;
  bool _isSaving = false;

  @override
  void dispose() {
    _namaController.dispose();
    super.dispose();
  }

  Future<void> _pilihProvinsi(WisataProvider wisataProvider) async {
    if (_isSaving) return;

    final daftar = wisataProvider.daftarProvinsi;
    final hasil = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheetCtx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.65,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    'Pilih Provinsi',
                    style: Theme.of(sheetCtx).textTheme.titleLarge,
                  ),
                ),
                if (wisataProvider.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (daftar.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Text(
                      'Belum ada data provinsi wisata tersedia.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                      itemCount: daftar.length,
                      itemBuilder: (_, index) {
                        final prov = daftar[index];
                        final selected = _selectedProvinsi == prov;
                        return ListTile(
                          leading: Icon(
                            Icons.place_rounded,
                            color: selected ? AppColors.accent : AppColors.muted,
                          ),
                          title: Text(
                            prov,
                            style: TextStyle(
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected ? AppColors.accent : AppColors.ink,
                            ),
                          ),
                          trailing: selected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.accent,
                                )
                              : null,
                          onTap: () => Navigator.pop(sheetCtx, prov),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || hasil == null) return;
    setState(() {
      _selectedProvinsi = hasil;
      _provinsiError = null;
      _submitError = null;
    });
  }

  Wisata? _sampulProvinsi(WisataProvider provider, String? provinsi) {
    if (provinsi == null || provinsi.isEmpty) return null;
    final norm = TripPlan.normalisasiProvinsi(provinsi);
    for (final w in provider.daftarWisata) {
      if (TripPlan.normalisasiProvinsi(w.provinsi) == norm &&
          w.gambarUrl.trim().isNotEmpty) {
        return w;
      }
    }
    return null;
  }

  Future<void> _simpan() async {
    if (_isSaving) return;

    final validNama = _formKey.currentState!.validate();
    final prov = _selectedProvinsi?.trim() ?? '';
    setState(() {
      _provinsiError = prov.isEmpty ? 'Provinsi wajib dipilih.' : null;
      _submitError = null;
    });

    if (!validNama || prov.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final created = await context.read<TripProvider>().buatPerjalanan(
            nama: _namaController.text,
            provinsi: prov,
          );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TripDetailScreen(tripId: created.id),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final wisataProvider = context.watch<WisataProvider>();
    final coverWisata = _sampulProvinsi(wisataProvider, _selectedProvinsi);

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
        title: const Text('Buat Perjalanan'),
      ),
      body: AmbientBackground(
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.edge,
              12,
              AppSpacing.edge,
              28,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Banner sampul perjalanan
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.cardLarge),
                    child: SizedBox(
                      height: 156,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (coverWisata != null)
                            WisataImage(
                              url: coverWisata.gambarUrl,
                              kategori: coverWisata.kategori,
                            )
                          else
                            Image.asset(
                              'assets/images/header.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const WisataImage(
                                url: '',
                                kategori: KategoriWisata.lainnya,
                              ),
                            ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.12),
                                  AppColors.deepForest.withValues(alpha: 0.85),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 14,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _selectedProvinsi ??
                                            'Pilih provinsi tujuanmu',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.titleLarge?.copyWith(
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Rencana perjalanan baru',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.body,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Nama Perjalanan
                  Text('Nama Perjalanan', style: textTheme.titleSmall),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _namaController,
                    enabled: !_isSaving,
                    maxLength: TripPlan.maxNamaLength,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Liburan di Makassar',
                      prefixIcon: Icon(Icons.edit_location_alt_outlined),
                    ),
                    validator: (val) {
                      final v = val?.trim() ?? '';
                      if (v.isEmpty) return 'Nama perjalanan wajib diisi.';
                      if (v.length > TripPlan.maxNamaLength) {
                        return 'Maksimal ${TripPlan.maxNamaLength} karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Pemilih Provinsi
                  Text('Provinsi', style: textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Material(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadii.inputForm),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadii.inputForm),
                      onTap: _isSaving
                          ? null
                          : () => _pilihProvinsi(wisataProvider),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppRadii.inputForm),
                          border: Border.all(
                            color: _provinsiError != null
                                ? AppColors.danger
                                : AppColors.line,
                            width: _provinsiError != null ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.place_outlined,
                              size: 20,
                              color: _selectedProvinsi != null
                                  ? AppColors.accent
                                  : AppColors.muted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _selectedProvinsi ?? 'Pilih provinsi tujuan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _selectedProvinsi != null
                                      ? AppColors.ink
                                      : AppColors.muted,
                                  fontSize: 14,
                                  fontWeight: _selectedProvinsi != null
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_provinsiError != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        _provinsiError!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Catatan batasan provinsi
                  GlassCard(
                    radius: AppRadii.panelSmall,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Destinasi yang bisa ditambahkan hanya yang berada di provinsi ini. Provinsi tidak bisa diubah setelah dibuat.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.body,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_submitError != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _submitError!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _simpan,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.3,
                              color: AppColors.accentText,
                            ),
                          )
                        : const Text('Simpan'),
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
