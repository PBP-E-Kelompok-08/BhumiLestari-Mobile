import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

import '../review.dart';
import '../review_service.dart';
import '../widgets/review_card.dart';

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
  });

  final int storeId;
  final String? productId;
  final ReviewService? service;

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

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ReviewService(UserSession.apiClient);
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
    return Scaffold(
      backgroundColor: ReviewColors.canvas,
      appBar: AppBar(
        backgroundColor: ReviewColors.surface,
        foregroundColor: ReviewColors.green,
        title: Text(widget.productId == null ? 'Ulasan Toko' : 'Ulasan Produk'),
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
                    style: Theme.of(context).textTheme.titleLarge,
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
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: ReviewColors.green),
                          ),
                          Text('${data.total} ulasan toko'),
                          const SizedBox(height: 12),
                          for (var rating = 5; rating >= 1; rating--)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Text('$rating'),
                                  const Icon(
                                    Icons.park,
                                    size: 16,
                                    color: ReviewColors.green,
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
                  for (final review in data.reviews) ReviewCard(review: review),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
    );
  }
}
