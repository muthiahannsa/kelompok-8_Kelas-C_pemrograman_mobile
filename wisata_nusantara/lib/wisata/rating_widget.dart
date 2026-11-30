import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import 'rating_provider.dart';

class RatingWidget extends StatefulWidget {
  final String wisataId;

  const RatingWidget({
    super.key,
    required this.wisataId,
  });

  @override
  State<RatingWidget> createState() => _RatingWidgetState();
}

class _RatingWidgetState extends State<RatingWidget> {
  final _ulasanController = TextEditingController();

  int _selectedRating = 5;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRating();
    });
  }

  Future<void> _loadRating() async {
    final provider = context.read<RatingProvider>();
    await provider.loadRatings(widget.wisataId);
    if (!mounted) return;

    final ratingSaya = provider.ratingSaya;
    if (ratingSaya != null) {
      setState(() {
        _selectedRating = ratingSaya.rating;
        _ulasanController.text = ratingSaya.ulasan;
      });
    }
  }

  @override
  void dispose() {
    _ulasanController.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    if (FirebaseAuth.instance.currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.', isError: true);
      return;
    }

    if (_ulasanController.text.trim().isEmpty) {
      _showMessage('Ulasan tidak boleh kosong.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await context.read<RatingProvider>().submitRating(
            wisataId: widget.wisataId,
            rating: _selectedRating,
            ulasan: _ulasanController.text,
          );

      if (!mounted) return;
      _showMessage('Rating berhasil disimpan.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan rating: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _deleteRating() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          title: const Text(
            'Hapus Rating',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Apakah kamu yakin ingin menghapus rating ini?',
          ),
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
        );
      },
    );

    if (konfirmasi != true || !mounted) return;

    try {
      await context.read<RatingProvider>().deleteRating(widget.wisataId);
      if (!mounted) return;

      setState(() {
        _selectedRating = 5;
        _ulasanController.clear();
      });

      _showMessage('Rating berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus rating: $e', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : null,
      ),
    );
  }

  Widget _buildStars({required int rating, double size = 18}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < rating ? Icons.star_rounded : Icons.star_border_rounded,
          color: AppColors.star,
          size: size,
        );
      }),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(AppRadii.panel),
      border: Border.all(color: AppColors.line),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RatingProvider>(
      builder: (context, provider, child) {
        final ratingSaya = provider.ratingSaya;
        final isLoggedIn = FirebaseAuth.instance.currentUser != null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ringkasan rata-rata rating
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDecoration(),
              child: Row(
                children: [
                  Column(
                    children: [
                      Text(
                        provider.rataRataRating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      _buildStars(
                        rating: provider.rataRataRating.round(),
                        size: 18,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${provider.jumlahRating} ulasan',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  const Expanded(
                    child: Text(
                      'Penilaian dari pengunjung yang telah datang ke destinasi ini.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Form rating
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Berikan Penilaianmu',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!isLoggedIn)
                    const Text(
                      'Silakan login untuk memberikan rating dan ulasan.',
                      style: TextStyle(color: AppColors.muted),
                    )
                  else ...[
                    Wrap(
                      spacing: 2,
                      children: List.generate(5, (index) {
                        final value = index + 1;
                        return IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(() => _selectedRating = value),
                          icon: Icon(
                            value <= _selectedRating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: AppColors.star,
                            size: 32,
                          ),
                        );
                      }),
                    ),
                    Text(
                      '$_selectedRating dari 5 bintang',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _ulasanController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText:
                            'Tuliskan pengalamanmu mengunjungi tempat ini...',
                        fillColor: AppColors.surface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitRating,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.accentText,
                                ),
                              )
                            : Text(
                                ratingSaya == null
                                    ? 'Kirim Rating'
                                    : 'Perbarui Rating',
                              ),
                      ),
                    ),
                    if (ratingSaya != null) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _isSubmitting ? null : _deleteRating,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                            size: 18,
                          ),
                          label: const Text(
                            'Hapus Rating Saya',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Daftar ulasan
            const Text(
              'Ulasan Pengguna',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),

            if (provider.isLoading && provider.daftarRating.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              )
            else if (provider.errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(),
                child: Column(
                  children: [
                    Text(
                      provider.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _loadRating,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              )
            else if (provider.daftarRating.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: _cardDecoration(),
                child: const Text(
                  'Belum ada ulasan untuk destinasi ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              )
            else
              ...provider.daftarRating.map((rating) {
                final shortUid = rating.uid.substring(
                  0,
                  rating.uid.length > 6 ? 6 : rating.uid.length,
                );
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: _cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.accent,
                            child: Icon(
                              Icons.person_rounded,
                              size: 18,
                              color: AppColors.accentText,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pengguna $shortUid',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          Text(
                            '${rating.createdAt.day}/${rating.createdAt.month}/${rating.createdAt.year}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildStars(rating: rating.rating, size: 16),
                      const SizedBox(height: 8),
                      Text(
                        rating.ulasan,
                        style: const TextStyle(
                          height: 1.45,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}
