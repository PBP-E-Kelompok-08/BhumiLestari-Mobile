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
      await _load(page: _page);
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
      await _load(page: _page);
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

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.list(
        storeId: widget.storeId,
        productId: widget.productId,
        page: page,
        rating: _rating,
        order: _order,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _page = page;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Ulasan belum dapat dimuat. Coba lagi.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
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
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: ReviewColors.surface,
          foregroundColor: ReviewColors.green,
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
                        onPressed: () => _load(page: _page),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : data == null
            ? const SizedBox.shrink()
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    Text(
                      data.storeName,
                      style: const TextStyle(
                        fontFamily: 'ReviewPrompt',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.forestGreen,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      color: ReviewColors.surface,
                      elevation: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Rating seluruh toko'),
                            Text(
                              '${data.average.toStringAsFixed(1)} / 5',
                              style: const TextStyle(
                                fontFamily: 'ReviewPrompt',
                                fontSize: 24,
                                fontWeight: FontWeight.w500,
                                color: AppColors.forestGreen,
                              ),
                            ),
                            Text('${data.total} ulasan toko'),
                            const SizedBox(height: 12),
                            for (var rating = 5; rating >= 1; rating--)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                ),
                                child: Row(
                                  children: [
                                    Text('$rating'),
                                    Image.asset(
                                      'assets/images/review_tree.png',
                                      width: 14,
                                      height: 14,
                                      excludeFromSemantics: true,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: LinearProgressIndicator(
                                        color: ReviewColors.green,
                                        backgroundColor: ReviewColors.canvas,
                                        value: data.total == 0
                                            ? 0
                                            : (data.distribution[rating] ?? 0) /
                                                  data.total,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text('${data.distribution[rating] ?? 0}'),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _order,
                      decoration: const InputDecoration(
                        labelText: 'Urutan ulasan',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'terbaru',
                          child: Text('Terbaru'),
                        ),
                        DropdownMenuItem(
                          value: 'tertinggi',
                          child: Text('Rating tertinggi'),
                        ),
                        DropdownMenuItem(
                          value: 'terendah',
                          child: Text('Rating terendah'),
                        ),
                      ],
                      onChanged: (value) {
                        _order = value ?? 'terbaru';
                        _load();
                      },
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Semua'),
                          selected: _rating == null,
                          onSelected: (_) {
                            _rating = null;
                            _load();
                          },
                        ),
                        for (var rating = 5; rating >= 1; rating--)
                          ChoiceChip(
                            label: Text('$rating / 5'),
                            selected: _rating == rating,
                            onSelected: (_) {
                              _rating = rating;
                              _load();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${data.count} ulasan${widget.productId == null ? '' : ' produk ini'} sesuai filter',
                    ),
                    const SizedBox(height: 12),
                    if (data.reviews.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text(
                          'Belum ada ulasan sesuai filter.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final review in data.reviews)
                      ReviewCard(
                        review: review,
                        compact: true,
                        busy: _mutating,
                        onEdit: () => _edit(review),
                        onDelete: () => _delete(review),
                        onReport:
                            _canManage(review) && !_reported.contains(review.id)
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
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: _page > 1
                              ? () => _load(page: _page - 1)
                              : null,
                          child: const Text('Sebelumnya'),
                        ),
                        Text('Halaman $_page'),
                        TextButton(
                          onPressed: data.hasNext
                              ? () => _load(page: _page + 1)
                              : null,
                          child: const Text('Berikutnya'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
