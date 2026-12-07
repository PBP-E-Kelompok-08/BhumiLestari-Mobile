import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';

import '../review.dart';
import '../review_service.dart';
import '../widgets/review_card.dart';
import 'review_form_page.dart';
import '../widgets/review_text_action_dialog.dart';

class StoreReviewsArguments {
  const StoreReviewsArguments({required this.storeId, this.productId});
  final int storeId;
  final String? productId;
}

class StoreReviewsPage extends StatefulWidget {
  const StoreReviewsPage({
    super.key,
    required this.storeId,
    this.productId,
    this.service,
    this.onReviewChanged,
    this.managedStoreId,
    this.onPreviewRoleChanged,
    this.onPreviewModeration,
  });

  final int storeId;
  final String? productId;
  final ReviewService? service;
  final void Function(int id, StoreReview? review)? onReviewChanged;
  final int? managedStoreId;
  final ValueChanged<bool>? onPreviewRoleChanged;
  final Future<Set<int>> Function(BuildContext)? onPreviewModeration;

  @override
  State<StoreReviewsPage> createState() => _StoreReviewsPageState();
}

class _StoreReviewsPageState extends State<StoreReviewsPage> {
  late final ReviewService _service;
  StoreReviewPageData? _data;
  bool _loading = true;
  bool _loadingMore = false;
  String? _moreError;
  int _request = 0;
  final _reviews = <StoreReview>[];
  String? _error;
  int _page = 1;
  int? _rating;
  String _order = 'terbaru';
  bool _mutating = false;
  int? _managedStoreId;
  final _reported = <int>{};

  Future<void> _resolveStoreOwner() async {
    try {
      final user = await UserSession.currentUser();
      final profile = user?['seller_profile'];
      if (!mounted) return;
      if (user?['role'] == 'seller' && profile is Map) {
        setState(() => _managedStoreId = (profile['id'] as num?)?.toInt());
      }
    } on Object {
      /* Unknown identity exposes no seller actions. */
    }
  }

  bool _canManage(StoreReview review) =>
      _managedStoreId == widget.storeId && !review.hidden;

  Future<void> _textAction(StoreReview review, {required bool report}) async {
    if (_mutating || !_canManage(review)) return;
    setState(() => _mutating = true);
    StoreReview? updated;
    final success = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReviewTextActionDialog(
        title: report
            ? 'Laporkan Ulasan'
            : review.reply == null
            ? 'Balas Ulasan'
            : 'Edit Balasan',
        label: report ? 'Alasan laporan' : 'Pesan balasan',
        submitLabel: report ? 'Kirim Laporan' : 'Simpan Balasan',
        minLength: report ? 5 : 1,
        initialText: report ? '' : review.reply ?? '',
        onSubmit: (text) async {
          if (report) {
            await _service.report(review.id, text);
          } else {
            updated = await _service.reply(
              review.id,
              text,
              edit: review.reply != null,
            );
          }
        },
      ),
    );
    if (!mounted) return;
    setState(() {
      _mutating = false;
      if (success == true && report) _reported.add(review.id);
    });
    if (success != true) return;
    if (report) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan terkirim untuk ditinjau admin.')),
      );
    } else {
      widget.onReviewChanged?.call(review.id, updated);
      await _load();
    }
  }

  Future<void> _deleteReply(StoreReview review) async {
    if (_mutating || !_canManage(review)) return;
    setState(() => _mutating = true);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ReviewColors.surface,
        title: const Text('Hapus balasan?'),
        content: const Text(
          'Hanya balasan penjual yang dihapus. Ulasan pembeli tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    try {
      if (confirm != true) return;
      await _service.deleteReply(review.id);
      if (!mounted) return;
      await _load();
      for (final updated in _data?.reviews ?? <StoreReview>[]) {
        if (updated.id == review.id) {
          widget.onReviewChanged?.call(review.id, updated);
        }
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<void> _edit(StoreReview review) async {
    if (_mutating || !review.canEdit) return;
    setState(() => _mutating = true);
    final updated = await Navigator.of(context).push<StoreReview>(
      MaterialPageRoute(
        builder: (_) => ReviewFormPage(
          arguments: ReviewFormArguments(
            storeId: widget.storeId,
            productId: review.productId ?? '',
            storeName: _data?.storeName ?? '',
            productName: review.productName,
          ),
          initialReview: review,
          service: _service,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _mutating = false);
    if (updated == null) return;
    widget.onReviewChanged?.call(review.id, updated);
    await _load();
  }

  Future<void> _delete(StoreReview review) async {
    if (_mutating || !review.canDelete) return;
    setState(() => _mutating = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ReviewColors.surface,
        title: const Text('Hapus ulasan?'),
        content: const Text(
          'Ulasan beserta fotonya akan dihapus. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _mutating = false);
      return;
    }
    try {
      await _service.delete(review.id);
      if (!mounted) return;
      widget.onReviewChanged?.call(review.id, null);
      await _load();
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ReviewService(UserSession.apiClient);
    _managedStoreId = widget.managedStoreId;
    widget.onPreviewRoleChanged?.call(false);
    if (widget.service == null && _managedStoreId == null) _resolveStoreOwner();
    _load();
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || _loadingMore || !(_data?.hasNext ?? false))) {
      return;
    }
    final request = ++_request;
    final page = append ? _page + 1 : 1;
    setState(() {
      _loading = !append;
      _loadingMore = append;
      _error = null;
      _moreError = null;
    });
    try {
      final data = await _service.list(
        storeId: widget.storeId,
        productId: widget.productId,
        page: page,
        rating: _rating,
        order: _order,
      );
      if (!mounted || request != _request) return;
      setState(() {
        if (!append) _reviews.clear();
        final ids = _reviews.map((review) => review.id).toSet();
        _reviews.addAll(data.reviews.where((review) => ids.add(review.id)));
        _data = data;
        _page = page;
      });
    } on Object catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        final message = error is ApiException
            ? error.message
            : 'Ulasan belum dapat dimuat. Coba lagi.';
        if (append) {
          _moreError = message;
        } else {
          _error = message;
        }
      });
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.forestGreen),
        textTheme: Theme.of(context).textTheme.apply(fontFamily: 'ReviewLatin'),
      ),
      child: Scaffold(
        backgroundColor: ReviewColors.surface,
        appBar: AppBar(
          backgroundColor: ReviewColors.surface,
          foregroundColor: ReviewColors.green,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          titleSpacing: 8,
          title: Text(
            widget.productId == null ? 'Ulasan Toko' : 'Ulasan Produk',
            style: const TextStyle(
              fontFamily: 'ReviewPrompt',
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          actions: [
            if (widget.onPreviewModeration != null)
              IconButton(
                tooltip: 'Moderasi admin (pratinjau)',
                icon: const Icon(Icons.admin_panel_settings_outlined),
                onPressed: _mutating || _loading
                    ? null
                    : () async {
                        setState(() => _mutating = true);
                        try {
                          final removed = await widget.onPreviewModeration!(
                            context,
                          );
                          if (!mounted) return;
                          for (final id in removed) {
                            widget.onReviewChanged?.call(id, null);
                          }
                          await _load();
                        } finally {
                          if (mounted) setState(() => _mutating = false);
                        }
                      },
              ),
            if (widget.onPreviewRoleChanged != null)
              PopupMenuButton<bool>(
                tooltip: 'Ganti peran pratinjau',
                enabled: !_mutating,
                icon: Icon(
                  _managedStoreId == widget.storeId
                      ? Icons.storefront_outlined
                      : Icons.person_outline,
                ),
                onSelected: (seller) {
                  widget.onPreviewRoleChanged!(seller);
                  setState(() {
                    _managedStoreId = seller ? widget.storeId : null;
                    _reported.clear();
                  });
                  _load();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: false, child: Text('Sebagai pembeli')),
                  PopupMenuItem(value: true, child: Text('Sebagai penjual')),
                ],
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 40),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : data == null
            ? const SizedBox.shrink()
            : ScrollConfiguration(
                behavior: ScrollConfiguration.of(context)
                    .copyWith(overscroll: false),
                child: RefreshIndicator(
                  onRefresh: _load,
                  color: ReviewColors.green,
                  child: ListView(
                    key: const Key('store-reviews-scroll'),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: ReviewColors.canvas,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.storefront_outlined,
                              color: ReviewColors.green,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.storeName,
                                  style: const TextStyle(
                                    fontFamily: 'ReviewPrompt',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: ReviewColors.green,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.productId == null
                                      ? 'Pengalaman para pembeli'
                                      : 'Ulasan pembeli untuk produk ini',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF66756C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _summary(data),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Ulasan pembeli',
                              style: const TextStyle(
                                fontFamily: 'ReviewPrompt',
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            key: const Key('review-sort'),
                            tooltip: 'Urutkan ulasan',
                            initialValue: _order,
                            onSelected: (value) {
                              _order = value;
                              _load();
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'terbaru',
                                child: Text('Terbaru'),
                              ),
                              PopupMenuItem(
                                value: 'tertinggi',
                                child: Text('Rating tertinggi'),
                              ),
                              PopupMenuItem(
                                value: 'terendah',
                                child: Text('Rating terendah'),
                              ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.sort_rounded,
                                    size: 18,
                                    color: ReviewColors.green,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _order == 'terbaru'
                                        ? 'Terbaru'
                                        : _order == 'tertinggi'
                                        ? 'Tertinggi'
                                        : 'Terendah',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: ReviewColors.green,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.expand_more_rounded,
                                    size: 18,
                                    color: ReviewColors.green,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const ClampingScrollPhysics(),
                        child: Row(
                          children: [
                            _ratingChip(null),
                            for (var rating = 5; rating >= 1; rating--)
                              _ratingChip(rating),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '${data.count} ulasan${widget.productId == null ? '' : ' produk ini'} sesuai filter',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF66756C),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_reviews.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 36),
                          child: Column(
                            children: [
                              Icon(
                                Icons.rate_review_outlined,
                                size: 36,
                                color: ReviewColors.green,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Belum ada ulasan sesuai filter.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      for (final review in _reviews)
                        ReviewCard(
                          key: ValueKey('review-${review.id}'),
                          review: review,
                          compact: true,
                          busy: _mutating,
                          onEdit: () => _edit(review),
                          onDelete: () => _delete(review),
                          onReport:
                              _canManage(review) &&
                                  !_reported.contains(review.id)
                              ? () => _textAction(review, report: true)
                              : null,
                          onReply:
                              _canManage(review) &&
                                  (review.reply == null || review.replyEditable)
                              ? () => _textAction(review, report: false)
                              : null,
                          onDeleteReply:
                              _canManage(review) && review.reply != null
                              ? () => _deleteReply(review)
                              : null,
                        ),
                      if (_moreError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _moreError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      if (_loadingMore)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      else if (data.hasNext)
                        Center(
                          child: OutlinedButton.icon(
                            key: const Key('load-more-reviews'),
                            onPressed: () => _load(append: true),
                            icon: const Icon(
                              Icons.expand_more_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _moreError == null
                                  ? 'Muat ulasan lainnya'
                                  : 'Coba muat lagi',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: ReviewColors.green,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              side: const BorderSide(color: Color(0xFFCFD9C7)),
                            ),
                          ),
                        )
                      else if (_reviews.isNotEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Semua ulasan sudah ditampilkan',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF66756C),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _ratingChip(int? rating) {
    final selected = _rating == rating;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: ValueKey('review-rating-${rating ?? 'all'}'),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (rating != null) ...[
              Image.asset(
                'assets/images/review_tree.png',
                width: 14,
                height: 14,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 4),
            ],
            Text(rating == null ? 'Semua' : '$rating'),
          ],
        ),
        selected: selected,
        showCheckmark: false,
        backgroundColor: ReviewColors.surface,
        surfaceTintColor: Colors.transparent,
        selectedColor: ReviewColors.green,
        labelStyle: TextStyle(
          color: selected ? Colors.white : ReviewColors.green,
          fontSize: 13,
        ),
        side: BorderSide(
          color: selected ? ReviewColors.green : const Color(0xFFCFD9C7),
        ),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        onSelected: (_) {
          _rating = rating;
          _load();
        },
      ),
    );
  }

  Widget _summary(StoreReviewPageData data) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF2E3),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Rating seluruh toko',
          style: TextStyle(fontSize: 12, color: ReviewColors.green),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: data.average.toStringAsFixed(1)),
                        const TextSpan(
                          text: ' / 5',
                          style: TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontFamily: 'ReviewPrompt',
                      fontSize: 40,
                      height: 1.15,
                      fontWeight: FontWeight.w500,
                      color: ReviewColors.green,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${data.total} ulasan toko',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF66756C),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 6,
              child: Column(
                children: [
                  for (var rating = 5; rating >= 1; rating--)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Text(
                            '$rating',
                            style: const TextStyle(
                              fontSize: 11,
                              color: ReviewColors.green,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Image.asset(
                            'assets/images/review_tree.png',
                            width: 12,
                            height: 12,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: LinearProgressIndicator(
                              minHeight: 5,
                              borderRadius: BorderRadius.circular(4),
                              color: ReviewColors.green,
                              backgroundColor: const Color(0xFFD8E2C7),
                              value: data.total == 0
                                  ? 0
                                  : ((data.distribution[rating] ?? 0) /
                                            data.total)
                                        .clamp(0.0, 1.0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 22,
                            child: Text(
                              '${data.distribution[rating] ?? 0}',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 11,
                                color: ReviewColors.green,
                              ),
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
      ],
    ),
  );
}
