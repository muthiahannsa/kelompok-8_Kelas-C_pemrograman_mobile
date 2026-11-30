import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../theme/app_theme.dart';
import 'address_lookup.dart';
import 'kategori.dart';
import 'map_picker_screen.dart';
import 'wisata_model.dart';
import 'wisata_provider.dart';
import 'wisata_widgets.dart';

class EditWisataScreen extends StatefulWidget {
  final Wisata wisata;

  const EditWisataScreen({super.key, required this.wisata});

  @override
  State<EditWisataScreen> createState() => _EditWisataScreenState();
}

class _EditWisataScreenState extends State<EditWisataScreen> {
  // Batas ukuran string gambar agar dokumen Firestore tidak melewati 1 MB
  static const int _maksUkuranGambar = 900000;

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _namaController;
  late final TextEditingController _provinsiController;
  late final TextEditingController _alamatController;
  late final TextEditingController _jamOperasionalController;
  late final TextEditingController _deskripsiController;
  late final TextEditingController _latController;
  late final TextEditingController _lonController;
  late String _selectedKategori;

  Uint8List? _fotoBytes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.wisata.nama);
    _provinsiController = TextEditingController(text: widget.wisata.provinsi);
    _alamatController = TextEditingController(text: widget.wisata.alamat);
    _jamOperasionalController =
        TextEditingController(text: widget.wisata.jamOperasional);
    _deskripsiController = TextEditingController(text: widget.wisata.deskripsi);
    _latController = TextEditingController(text: widget.wisata.lat.toString());
    _lonController = TextEditingController(text: widget.wisata.lon.toString());
    _selectedKategori = KategoriWisata.normalisasi(widget.wisata.kategori);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _provinsiController.dispose();
    _alamatController.dispose();
    _jamOperasionalController.dispose();
    _deskripsiController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  Future<void> _pilihFoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 70,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _fotoBytes = bytes);
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal memilih foto: $e', isError: true);
    }
  }

  Future<void> _pilihDiPeta() async {
    final lat = double.tryParse(_latController.text.trim());
    final lon = double.tryParse(_lonController.text.trim());
    final initial = (lat != null && lon != null) ? LatLng(lat, lon) : null;

    final hasil = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => MapPickerScreen(initial: initial)),
    );

    if (hasil == null || !mounted) return;
    setState(() {
      _latController.text = hasil.latitude.toStringAsFixed(6);
      _lonController.text = hasil.longitude.toStringAsFixed(6);
    });

    if (_alamatController.text.trim().isEmpty) {
      final resolved = await AddressLookup.fromCoordinates(
        lat: hasil.latitude,
        lon: hasil.longitude,
        fallbackProvinsi: _provinsiController.text.trim(),
      );
      if (resolved != null &&
          resolved.isNotEmpty &&
          mounted &&
          _alamatController.text.trim().isEmpty) {
        setState(() => _alamatController.text = resolved);
      }
    }
  }

  Future<void> _simpanPerubahan() async {
    if (!_formKey.currentState!.validate()) return;

    final latitude = double.tryParse(_latController.text.trim());
    final longitude = double.tryParse(_lonController.text.trim());

    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      _snack('Latitude atau longitude tidak valid.', isError: true);
      return;
    }

    final gambar = _fotoBytes != null
        ? 'data:image/jpeg;base64,${base64Encode(_fotoBytes!)}'
        : widget.wisata.gambarUrl;

    if (gambar.length > _maksUkuranGambar) {
      _snack('Foto terlalu besar, pilih foto lain.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updatedWisata = Wisata(
        id: widget.wisata.id,
        nama: _namaController.text.trim(),
        provinsi: _provinsiController.text.trim(),
        kategori: _selectedKategori,
        deskripsi: _deskripsiController.text.trim(),
        alamat: _alamatController.text.trim(),
        jamOperasional: _jamOperasionalController.text.trim(),
        gambarUrl: gambar,
        lat: latitude,
        lon: longitude,
        populer: widget.wisata.populer,
      );

      await context.read<WisataProvider>().updateWisata(updatedWisata);

      if (!mounted) return;
      _snack('Destinasi wisata berhasil diperbarui.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _snack(
        'Gagal memperbarui wisata: ${e.toString().replaceFirst('Exception: ', '')}',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Wisata')),
        body: const Center(
          child: Text(
            'Akses ditolak. Halaman ini hanya untuk Admin.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final adaFoto = _fotoBytes != null || widget.wisata.gambarUrl.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Destinasi')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.edge,
            8,
            AppSpacing.edge,
            32,
          ),
          children: [
            _EditFormCard(
              title: 'Foto Destinasi',
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                  child: SizedBox(
                    height: 180,
                    child: _fotoBytes != null
                        ? Image.memory(_fotoBytes!, fit: BoxFit.cover)
                        : WisataImage(
                            url: widget.wisata.gambarUrl,
                            kategori: _selectedKategori,
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _pilihFoto,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(
                    adaFoto ? 'Ganti foto' : 'Pilih foto dari galeri',
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.section),

            _EditFormCard(
              title: 'Informasi Destinasi',
              children: [
                _buildTextField(
                  controller: _namaController,
                  hint: 'Nama wisata, mis. Pantai Losari',
                  icon: Icons.place_outlined,
                  label: 'Nama Wisata',
                ),
                const SizedBox(height: 12),
                _buildTextField(
                  controller: _provinsiController,
                  hint: 'Provinsi, mis. Sulawesi Selatan',
                  icon: Icons.map_outlined,
                  label: 'Provinsi',
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedKategori,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    hintText: 'Kategori',
                    fillColor: AppColors.background,
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: [
                    for (final k in KategoriWisata.semua)
                      DropdownMenuItem(
                        value: k,
                        child: Row(
                          children: [
                            Icon(
                              KategoriWisata.ikon(k),
                              size: 18,
                              color: AppColors.ink,
                            ),
                            const SizedBox(width: 10),
                            Text(k),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedKategori = val);
                  },
                ),
                const SizedBox(height: 12),
                _buildTextField(
                  controller: _alamatController,
                  hint: 'Alamat lengkap, mis. Jl. Penghibur, Makassar',
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  requiredField: false,
                ),
                const SizedBox(height: 12),
                _buildTextField(
                  controller: _jamOperasionalController,
                  hint: 'Mis. Setiap hari, 08.00 – 17.00',
                  icon: Icons.access_time_rounded,
                  label: 'Jam Operasional',
                  requiredField: false,
                ),
                const SizedBox(height: 12),
                _buildTextField(
                  controller: _deskripsiController,
                  hint: 'Deskripsi destinasi wisata',
                  icon: Icons.description_outlined,
                  label: 'Deskripsi',
                  maxLines: 4,
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.section),

            _EditFormCard(
              title: 'Lokasi di Peta',
              children: [
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _pilihDiPeta,
                  icon: const Icon(Icons.map_rounded),
                  label: const Text('Ubah lokasi di peta'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _latController,
                        hint: 'Latitude',
                        icon: Icons.north_rounded,
                        label: 'Latitude',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTextField(
                        controller: _lonController,
                        hint: 'Longitude',
                        icon: Icons.east_rounded,
                        label: 'Longitude',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _simpanPerubahan,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.accentText,
                      ),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(
                _isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        fillColor: AppColors.background,
        prefixIcon: maxLines > 1
            ? Padding(
                padding: const EdgeInsets.only(bottom: 56),
                child: Icon(icon),
              )
            : Icon(icon),
      ),
      validator: (value) {
        final trimmed = value?.trim() ?? '';
        if (requiredField && trimmed.isEmpty) {
          return '$label wajib diisi';
        }
        if ((label == 'Latitude' || label == 'Longitude') &&
            trimmed.isNotEmpty) {
          if (double.tryParse(trimmed) == null) {
            return 'Angka tidak valid';
          }
        }
        return null;
      },
    );
  }
}

class _EditFormCard extends StatelessWidget {
  const _EditFormCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.cardSmall),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
