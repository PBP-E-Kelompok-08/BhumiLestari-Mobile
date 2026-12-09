import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

import '../review.dart';
import '../review_service.dart';
import '../widgets/product_review_snippet.dart';
import '../widgets/review_product_thumbnail.dart';
import '../widgets/review_store_header.dart';
import 'review_form_page.dart';
import 'store_reviews_page.dart';

/// Live entry point for the Figma review section until Product Detail embeds it.
class ProductReviewsPage extends StatefulWidget {
  const ProductReviewsPage({super.key, required this.product, this.service});
  final Produk product;
  final ReviewService? service;

  @override
  State<ProductReviewsPage> createState() => _ProductReviewsPageState();
}

class _ProductReviewsPageState extends State<ProductReviewsPage> {
  late final ReviewService _service;
  StoreReviewPageData? _data;
  bool _loading = true;
  bool _opening = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ReviewService(UserSession.apiClient);
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final product = widget.product;
      if (product.seller == null ||
          product.seller!.id <= 0 ||
          (product.id?.trim().isEmpty ?? true)) {
        throw const ApiException(
          message: 'Data toko atau produk belum lengkap.',
        );
      }
      final data = await _service.list(
        storeId: product.seller!.id,
        productId: product.id!.trim(),
      );
      if (mounted) setState(() => _data = data);
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : 'Ulasan belum dapat dimuat. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _viewAll() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => StoreReviewsPage(
            storeId: widget.product.seller!.id,
            productId: widget.product.id!.trim(),
            productImageUrl: widget.product.imageUrl,
            service: widget.service,
          ),
        ),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _writeReview() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final signedIn = await _service.client.hasToken();
      if (!mounted) return;
      if (!signedIn) {
        final login = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: ProductReviewSnippet.cream,
            title: const Text('Masuk untuk menulis ulasan'),
            content: const Text(
              'Gunakan akun pembeli yang sudah menyelesaikan pembelian produk ini.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Nanti'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Masuk'),
              ),
            ],
          ),
        );
        if (login == true && mounted) {
          await Navigator.of(context).pushNamed(AppRouteNames.login);
          await _load();
        }
        return;
      }
      final product = widget.product;
      final created = await Navigator.of(context).push<StoreReview>(
        MaterialPageRoute(
          builder: (_) => ReviewFormPage(
            arguments: ReviewFormArguments(
              storeId: product.seller!.id,
              productId: product.id!.trim(),
              storeName: _data!.storeName,
              productName: product.name,
              productImageUrl: product.imageUrl,
            ),
            service: _service,
          ),
        ),
      );
      if (created != null) await _load();
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.message
                  : 'Halaman belum dapat dibuka. Coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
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
          backgroundColor: ProductReviewSnippet.cream,
          foregroundColor: AppColors.forestGreen,
          titleSpacing: 8,
          title: const Text(
            'Ulasan Produk',
            style: TextStyle(
              fontFamily: 'ReviewPrompt',
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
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
                      const Icon(
                        Icons.cloud_off_outlined,
                        color: AppColors.forestGreen,
                        size: 36,
                      ),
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
            : RefreshIndicator(
                onRefresh: _load,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(overscroll: false),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      _productHeader(),
                      const SizedBox(height: 6),
                      Container(
                        key: const Key('review-store-header'),
                        color: ProductReviewSnippet.cream,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: ReviewStoreHeader(
                          storeName: data.storeName,
                          description:
                              'Rating toko ${data.average.toStringAsFixed(1)} / 5.0 · ${data.total} ulasan',
                          detail: '${data.count} ulasan untuk produk ini',
                        ),
                      ),
                      const SizedBox(height: 8),
                      AbsorbPointer(
                        absorbing: _opening,
                        child: ProductReviewSnippet(
                          average: data.average,
                          total: data.total,
                          review: data.reviews.isEmpty
                              ? null
                              : data.reviews.first,
                          onWriteReview: _writeReview,
                          onViewAll: _viewAll,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _productHeader() {
    final product = widget.product;
    return Container(
      key: const Key('review-product-header'),
      color: ProductReviewSnippet.cream,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          ReviewProductThumbnail(
            imageUrl: product.imageUrl,
            baseUrl: _service.client.baseUrl,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontFamily: 'ReviewPrompt',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pengalaman pembeli tentang produk ini',
                  style: TextStyle(
                    fontSize: 11,
                    color: ProductReviewSnippet.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
