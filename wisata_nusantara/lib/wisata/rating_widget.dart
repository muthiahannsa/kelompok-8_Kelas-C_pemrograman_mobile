import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import 'rating_model.dart';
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
  final _replyController = TextEditingController();
  final _replyFocusNode = FocusNode();
  final _replyComposerKey = GlobalKey();
  final _formScrollKey = GlobalKey();

  int _selectedRating = 5;
  bool _isSubmitting = false;
  bool _isSubmittingReply = false;

  /// true = form "Beri Rating" sedang terbuka
  bool _showForm = false;

  /// ID rating yang sedang dalam mode edit (null = tidak ada)
  String? _editingRatingId;

  /// ID rating yang sedang menampilkan reply composer
  String? _activeReplyRatingId;
  String? _replyValidationError;

  @override
  void initState() {
    super.initState();
    _replyFocusNode.addListener(_handleReplyFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRating();
    });
  }

  @override
  void didUpdateWidget(covariant RatingWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wisataId != widget.wisataId) {
      setState(() {
        _selectedRating = 5;
        _showForm = false;
        _editingRatingId = null;
        _ulasanController.clear();
        _activeReplyRatingId = null;
        _replyValidationError = null;
        _replyController.clear();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadRating();
      });
    }
  }

  void _handleReplyFocusChange() {
    if (_replyFocusNode.hasFocus) {
      _scrollReplyComposerIntoView();
    }
  }

  void _scrollReplyComposerIntoView() {
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      final targetContext = _replyComposerKey.currentContext;
      if (targetContext != null && targetContext.mounted) {
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.25,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollFormIntoView() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      final targetContext = _formScrollKey.currentContext;
      if (targetContext != null && targetContext.mounted) {
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadRating() async {
    final provider = context.read<RatingProvider>();
    await provider.loadRatings(widget.wisataId);
  }

  @override
  void dispose() {
    _replyFocusNode.removeListener(_handleReplyFocusChange);
    _replyFocusNode.dispose();
    _ulasanController.dispose();
    _replyController.dispose();
    super.dispose();
  }

  /// Buka form untuk ulasan baru.
  void _openNewReviewForm() {
    if (FirebaseAuth.instance.currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.', isError: true);
      return;
    }
    setState(() {
      _showForm = true;
      _editingRatingId = null;
      _selectedRating = 5;
      _ulasanController.clear();
    });
    _scrollFormIntoView();
  }

  /// Buka form untuk mengedit ulasan yang sudah ada.
  void _openEditForm(Rating rating) {
    setState(() {
      _showForm = true;
      _editingRatingId = rating.id;
      _selectedRating = rating.rating;
      _ulasanController.text = rating.ulasan;
    });
    _scrollFormIntoView();
  }

  /// Tutup form dan reset state.
  void _closeForm() {
    setState(() {
      _showForm = false;
      _editingRatingId = null;
      _selectedRating = 5;
      _ulasanController.clear();
    });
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
      final provider = context.read<RatingProvider>();

      if (_editingRatingId != null) {
        // Mode edit ulasan yang sudah ada
        await provider.editRating(
          wisataId: widget.wisataId,
          ratingId: _editingRatingId!,
          rating: _selectedRating,
          ulasan: _ulasanController.text,
        );
        if (!mounted) return;
        _showMessage('Ulasan berhasil diperbarui.');
      } else {
        // Mode tambah ulasan baru
        await provider.submitRating(
          wisataId: widget.wisataId,
          rating: _selectedRating,
          ulasan: _ulasanController.text,
        );
        if (!mounted) return;
        _showMessage('Ulasan berhasil dikirim.');
      }

      if (!mounted) return;
      _closeForm();
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<bool> _confirmDelete({
    required String title,
    required String message,
  }) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Text(message),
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

    return konfirmasi == true && mounted;
  }

  Future<void> _deleteRating(String ratingId) async {
    final provider = context.read<RatingProvider>();
    final confirmed = await _confirmDelete(
      title: 'Hapus Ulasan',
      message: 'Apakah kamu yakin ingin menghapus ulasan ini?',
    );
    if (!confirmed || !mounted) return;

    try {
      await provider.deleteRating(widget.wisataId, ratingId);
      if (!mounted) return;

      // Jika sedang mengedit ulasan yang dihapus, tutup form
      if (_editingRatingId == ratingId) {
        _closeForm();
      }

      // Reset reply composer jika terkait ulasan yang dihapus
      if (_activeReplyRatingId == ratingId) {
        setState(() {
          _activeReplyRatingId = null;
          _replyController.clear();
          _replyValidationError = null;
        });
      }

      _showMessage('Ulasan berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus ulasan: $e', isError: true);
    }
  }

  void _toggleReplyComposer(String ratingId) {
    if (FirebaseAuth.instance.currentUser == null) {
      _showMessage('Silakan login terlebih dahulu untuk membalas.', isError: true);
      return;
    }

    setState(() {
      if (_activeReplyRatingId == ratingId) {
        _activeReplyRatingId = null;
        _replyValidationError = null;
        _replyController.clear();
      } else {
        _activeReplyRatingId = ratingId;
        _replyValidationError = null;
        _replyController.clear();
      }
    });

    if (_activeReplyRatingId == ratingId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _replyFocusNode.requestFocus();
        _scrollReplyComposerIntoView();
      });
    }
  }

  Future<void> _submitReply(String ratingId) async {
    if (FirebaseAuth.instance.currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.', isError: true);
      return;
    }

    final text = _replyController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _replyValidationError = 'Balasan tidak boleh kosong.';
      });
      return;
    }

    setState(() {
      _isSubmittingReply = true;
      _replyValidationError = null;
    });

    try {
      await context.read<RatingProvider>().submitReply(
            wisataId: widget.wisataId,
            ratingId: ratingId,
            balasan: text,
          );

      if (!mounted) return;
      setState(() {
        _replyController.clear();
        _activeReplyRatingId = null;
      });
      _showMessage('Balasan berhasil dikirim.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal mengirim balasan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmittingReply = false);
      }
    }
  }

  Future<void> _deleteReply({
    required String ratingId,
    required String replyId,
  }) async {
    final provider = context.read<RatingProvider>();
    final confirmed = await _confirmDelete(
      title: 'Hapus Balasan',
      message: 'Apakah kamu yakin ingin menghapus balasan ini?',
    );
    if (!confirmed || !mounted) return;

    try {
      await provider.deleteReply(
        wisataId: widget.wisataId,
        ratingId: ratingId,
        replyId: replyId,
      );
      if (!mounted) return;
      _showMessage('Balasan berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus balasan: $e', isError: true);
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

  String _displayNameOrFallback(String displayName, String uid) {
    final clean = displayName.trim();
    if (clean.isNotEmpty) return clean;
    final shortUid = uid.substring(0, uid.length > 6 ? 6 : uid.length);
    return 'Pengguna $shortUid';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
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

  Widget _buildAuthorHeader({
    required String displayName,
    required String? photoURL,
    required String uid,
    required DateTime createdAt,
    DateTime? updatedAt,
    required String? currentUid,
    double avatarRadius = 18,
    Widget? trailingAction,
  }) {
    final shownName = _displayNameOrFallback(displayName, uid);
    final isOwn = currentUid != null && uid == currentUid;
    final isEdited = updatedAt != null &&
        updatedAt.difference(createdAt).inSeconds > 5;

    return Row(
      children: [
        _ReviewerAvatar(
          displayName: displayName,
          photoURL: photoURL,
          radius: avatarRadius,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  shownName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: avatarRadius >= 18 ? 13.5 : 12.5,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (isOwn) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: const Text(
                    'Anda',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          isEdited ? '${_formatDate(createdAt)} (diedit)' : _formatDate(createdAt),
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11.5,
          ),
        ),
        ?trailingAction,
      ],
    );
  }

  Widget _buildReplyItem({
    required RatingReply reply,
    required String ratingId,
    required String? currentUid,
  }) {
    final isOwnReply = currentUid != null && reply.uid == currentUid;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAuthorHeader(
            displayName: reply.displayName,
            photoURL: reply.photoURL,
            uid: reply.uid,
            createdAt: reply.createdAt,
            currentUid: currentUid,
            avatarRadius: 14,
            trailingAction: isOwnReply
                ? IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    tooltip: 'Hapus balasan',
                    onPressed: _isSubmittingReply
                        ? null
                        : () => _deleteReply(
                              ratingId: ratingId,
                              replyId: reply.id,
                            ),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                      size: 17,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            reply.balasan,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.body,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyComposer(String ratingId) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      key: _replyComposerKey,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _replyController,
            focusNode: _replyFocusNode,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            scrollPadding: EdgeInsets.only(bottom: bottomInset + 120),
            onChanged: (_) {
              if (_replyValidationError != null) {
                setState(() => _replyValidationError = null);
              }
            },
            decoration: InputDecoration(
              hintText: 'Tulis balasan ulasan...',
              isDense: true,
              fillColor: AppColors.background,
              errorText: _replyValidationError,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _isSubmittingReply
                    ? null
                    : () => _toggleReplyComposer(ratingId),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: _isSubmittingReply
                    ? null
                    : () => _submitReply(ratingId),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.accentText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                icon: _isSubmittingReply
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accentText,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 15),
                label: const Text('Kirim'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard({
    required Rating rating,
    required RatingProvider provider,
    required String? currentUid,
  }) {
    final replies = provider.repliesFor(rating.id);
    final isLoadingReplies = provider.isLoadingReplies(rating.id);
    final replyError = provider.replyErrorFor(rating.id);
    final isReplying = _activeReplyRatingId == rating.id;
    final isOwnRating = currentUid != null && rating.uid == currentUid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAuthorHeader(
            displayName: rating.displayName,
            photoURL: rating.photoURL,
            uid: rating.uid,
            createdAt: rating.createdAt,
            updatedAt: rating.updatedAt,
            currentUid: currentUid,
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
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _toggleReplyComposer(rating.id),
                icon: Icon(
                  isReplying
                      ? Icons.close_rounded
                      : Icons.reply_rounded,
                  size: 16,
                  color: AppColors.accent,
                ),
                label: Text(
                  isReplying ? 'Tutup' : 'Balas',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
              ),
              if (replies.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  '${replies.length} balasan',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const Spacer(),
              // Tombol edit & hapus untuk ulasan milik sendiri
              if (isOwnRating) ...[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: 'Edit ulasan',
                  onPressed: _isSubmitting
                      ? null
                      : () => _openEditForm(rating),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.accent,
                    size: 18,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: 'Hapus ulasan',
                  onPressed: _isSubmitting
                      ? null
                      : () => _deleteRating(rating.id),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    size: 18,
                  ),
                ),
              ],
            ],
          ),
          if (isLoadingReplies && replies.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8, left: 12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              ),
            )
          else if (replyError != null && replies.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Gagal memuat balasan.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context
                        .read<RatingProvider>()
                        .loadReplies(widget.wisataId, rating.id),
                    child: const Text(
                      'Muat Ulang',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            )
          else if (replies.isNotEmpty || isReplying)
            Container(
              margin: const EdgeInsets.only(top: 4, left: 8),
              padding: const EdgeInsets.only(left: 12),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: AppColors.line, width: 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...replies.map(
                    (reply) => _buildReplyItem(
                      reply: reply,
                      ratingId: rating.id,
                      currentUid: currentUid,
                    ),
                  ),
                  if (isReplying) _buildReplyComposer(rating.id),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Membangun form "Beri Rating" / "Edit Ulasan".
  Widget _buildReviewForm({
    required bool isLoggedIn,
    required double bottomInset,
  }) {
    final isEditMode = _editingRatingId != null;

    return Container(
      key: _formScrollKey,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isEditMode ? 'Edit Ulasan' : 'Tulis Ulasan Baru',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _isSubmitting ? null : _closeForm,
                tooltip: 'Tutup form',
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
            scrollPadding: EdgeInsets.only(bottom: bottomInset + 120),
            decoration: const InputDecoration(
              hintText: 'Tuliskan pengalamanmu mengunjungi tempat ini...',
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
                  : Text(isEditMode ? 'Simpan Perubahan' : 'Kirim Ulasan'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Consumer<RatingProvider>(
      builder: (context, provider, child) {
        final currentUser = FirebaseAuth.instance.currentUser;
        final isLoggedIn = currentUser != null;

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

            // Tombol "Beri Rating" atau form ulasan
            if (!isLoggedIn)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(),
                child: const Text(
                  'Silakan login untuk memberikan rating dan ulasan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              )
            else if (_showForm)
              _buildReviewForm(
                isLoggedIn: isLoggedIn,
                bottomInset: bottomInset,
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openNewReviewForm,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.accent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.panel),
                    ),
                  ),
                  icon: const Icon(
                    Icons.rate_review_outlined,
                    color: AppColors.accent,
                  ),
                  label: const Text(
                    'Beri Rating',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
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
              ...provider.daftarRating.map(
                (rating) => _buildReviewCard(
                  rating: rating,
                  provider: provider,
                  currentUid: currentUser?.uid,
                ),
              ),

            // Ruang ekstra agar input tetap dapat digulir di atas keyboard
            SizedBox(height: bottomInset),
          ],
        );
      },
    );
  }
}

class _ReviewerAvatar extends StatelessWidget {
  final String displayName;
  final String? photoURL;
  final double radius;

  const _ReviewerAvatar({
    required this.displayName,
    required this.photoURL,
    this.radius = 18,
  });

  Widget _buildFallback() {
    final trimmed = displayName.trim();
    final initial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '';

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.accent,
      child: initial.isNotEmpty
          ? Text(
              initial,
              style: TextStyle(
                color: AppColors.accentText,
                fontWeight: FontWeight.w800,
                fontSize: radius * 0.85,
              ),
            )
          : Icon(
              Icons.person_rounded,
              size: radius,
              color: AppColors.accentText,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = photoURL?.trim() ?? '';
    if (url.isEmpty) {
      return _buildFallback();
    }

    final size = radius * 2;
    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildFallback(),
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : _buildFallback(),
      ),
    );
  }
}
