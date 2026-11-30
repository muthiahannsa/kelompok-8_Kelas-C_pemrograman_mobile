import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import '../wisata/wisata_model.dart';
import 'trip_model.dart';
import 'trip_provider.dart';

/// Menampilkan bottom sheet ubah nama perjalanan sesuai tema gelap aplikasi.
Future<void> showRenameTripSheet(
  BuildContext context,
  TripProvider provider,
  TripPlan trip,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final updated = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheetCtx) => _RenameTripSheet(
      initialName: trip.nama,
      onSubmit: (namaBaru) => provider.ubahNama(trip.id, namaBaru),
      onSuccess: () => Navigator.pop(sheetCtx, true),
    ),
  );

  if (updated == true && context.mounted) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Nama perjalanan berhasil diubah.')),
    );
  }
}

class _RenameTripSheet extends StatefulWidget {
  const _RenameTripSheet({
    required this.initialName,
    required this.onSubmit,
    required this.onSuccess,
  });

  final String initialName;
  final Future<void> Function(String) onSubmit;
  final VoidCallback onSuccess;

  @override
  State<_RenameTripSheet> createState() => _RenameTripSheetState();
}

class _RenameTripSheetState extends State<_RenameTripSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _isSaving = false;
  String? _errorText;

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
    setState(() => _errorText = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSubmit(_controller.text);
      if (!mounted) return;
      widget.onSuccess();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = e.toString().replaceFirst('Exception: ', '');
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
              'Ubah Nama Perjalanan',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Provinsi perjalanan tetap terkunci dan tidak dapat diubah.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              enabled: !_isSaving,
              maxLength: TripPlan.maxNamaLength,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _simpan(),
              decoration: const InputDecoration(
                hintText: 'Masukkan nama perjalanan',
                fillColor: AppColors.background,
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
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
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

/// Dialog konfirmasi penghapusan rencana perjalanan.
Future<bool> confirmAndDeleteTrip(
  BuildContext context,
  TripProvider provider,
  TripPlan trip,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: const Text(
        'Hapus Perjalanan',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: Text('Yakin ingin menghapus rencana "${trip.nama}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(dialogCtx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return false;

  try {
    await provider.hapusPerjalanan(trip.id);
    if (!context.mounted) return true;
    messenger.showSnackBar(
      const SnackBar(content: Text('Rencana perjalanan dihapus.')),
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

/// Membuka Google Maps secara eksternal untuk navigasi berurutan sesuai daftar
/// destinasi (destinasi terakhir sebagai `destination`, sisanya sebagai `waypoints`).
Future<void> launchTripGoogleMapsNavigation(
  BuildContext context,
  List<Wisata> destinations,
) async {
  final messenger = ScaffoldMessenger.of(context);

  if (destinations.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Tambahkan minimal 1 destinasi untuk memulai navigasi.'),
        backgroundColor: AppColors.danger,
      ),
    );
    return;
  }

  final last = destinations.last;
  final params = <String, String>{
    'api': '1',
    'destination': '${last.lat},${last.lon}',
    'travelmode': 'driving',
  };

  if (destinations.length > 1) {
    final waypoints = destinations
        .sublist(0, destinations.length - 1)
        .map((w) => '${w.lat},${w.lon}')
        .join('|');
    params['waypoints'] = waypoints;
  }

  final uri = Uri.https('www.google.com', '/maps/dir/', params);

  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka aplikasi Google Maps.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  } catch (_) {
    if (!context.mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Gagal memulai navigasi ke Google Maps.'),
        backgroundColor: AppColors.danger,
      ),
    );
  }
}
