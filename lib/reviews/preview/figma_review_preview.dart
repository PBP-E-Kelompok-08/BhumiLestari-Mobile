// Preview-only composition of the scrolled product page, Figma 778:202.
// Product/store/cart actions remain owned by their respective modules.
import 'package:flutter/material.dart';

import '../review.dart';
import '../review_service.dart';
import '../screens/store_reviews_page.dart';
import '../screens/review_form_page.dart';
import '../widgets/product_review_snippet.dart';

class FigmaReviewPreview extends StatefulWidget {
  const FigmaReviewPreview({
    super.key,
    required this.service,
    this.onPreviewRoleChanged,
    this.onPreviewModeration,
  });
  final ReviewService service;
  final ValueChanged<bool>? onPreviewRoleChanged;
  final Future<Set<int>> Function(BuildContext)? onPreviewModeration;
  @override
  State<FigmaReviewPreview> createState() => _FigmaReviewPreviewState();
}

class _FigmaReviewPreviewState extends State<FigmaReviewPreview> {
  StoreReview? _submitted;

  Future<void> _writeReview(BuildContext context) async {
    final review = await Navigator.of(context).push<StoreReview>(
      MaterialPageRoute(
        builder: (_) => ReviewFormPage(
          arguments: const ReviewFormArguments(
            storeId: 1,
            productId: 'd56e48f7-dc3d-449a-ad02-233c4c7ae15f',
            storeName: 'Toko Eucalpytus',
            productName: 'Tote Bag Plain Series',
          ),
          service: widget.service,
          demo: true,
        ),
      ),
    );
    if (review == null || !mounted) return;
    setState(() => _submitted = review);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ulasan contoh ditampilkan. Tidak dikirim ke PWS.'),
        ),
      );
    }
  }

  static const canvas = Color(0xFFE9F3CF);
  static const green = ProductReviewSnippet.green;
  static const cream = ProductReviewSnippet.cream;

  void _notice(BuildContext context, String text) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pratinjau lokal'),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF202020),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 412, maxHeight: 915),
        child: Theme(
          data: Theme.of(context).copyWith(
            textTheme: Theme.of(context).textTheme.apply(
              fontFamily: 'ReviewLatin',
              bodyColor: ProductReviewSnippet.ink,
              displayColor: ProductReviewSnippet.ink,
            ),
          ),
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: canvas,
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 7),
                    ProductReviewSnippet(
                      average: _submitted == null
                          ? 4.8
                          : (4.8 * 149 + _submitted!.rating) / 150,
                      total: _submitted == null ? 149 : 150,
                      avatar: _submitted == null
                          ? const AssetImage('assets/images/review_avatar.png')
                          : null,
                      review:
                          _submitted ??
                          StoreReview(
                            id: 1,
                            buyer: 'Grace Carey',
                            rating: 4,
                            comment: 'Kualitas bahannya sangat bagus! Anak perempuan saya senang menggunakannya untuk membawa barang-barang yang ringan setiap kali dia menggunakan Tote Bag ini',
                            productName: 'Tote Bag Plain Series',
                            createdAt: DateTime(2026, 1, 24, 21, 54),
                            edited: false,
                            photosLocked: false,
                            photoCount: 0,
                            photos: const [],
                          ),
                      onWriteReview: () => _writeReview(context),
                      onViewAll: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StoreReviewsPage(
                            storeId: 1,
                            service: widget.service,
                            onPreviewRoleChanged: widget.onPreviewRoleChanged,
                            onPreviewModeration: widget.onPreviewModeration,
                            onReviewChanged: (id, review) {
                              if (mounted && _submitted?.id == id) {
                                setState(() => _submitted = review);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      color: cream,
                      padding: const EdgeInsets.fromLTRB(27, 9, 20, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            radius: 12.5,
                            backgroundColor: Color(0xFFD4D4DA),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Toko Eucalpytus',
                                  style: TextStyle(
                                    fontFamily: 'ReviewBakbak',
                                    fontSize: 12,
                                    color: green,
                                  ),
                                ),
                                const Text(
                                  'Kota Depok',
                                  style: TextStyle(
                                    fontFamily: 'ReviewPrompt',
                                    fontSize: 7,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Row(
                                  children: [
                                    for (final item in [
                                      ('4.8', 'Penilaian'),
                                      ('42', 'Produk'),
                                      ('2 tahun', 'Bergabung'),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 19,
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              item.$1,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              item.$2,
                                              style: const TextStyle(
                                                fontSize: 7,
                                                color:
                                                    ProductReviewSnippet.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () => _notice(
                              context,
                              'Lihat Toko akan dihubungkan ke modul Produk.',
                            ),
                            child: Container(
                              margin: const EdgeInsets.only(top: 3),
                              width: 89,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: green,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Lihat Toko',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: cream,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(15, 7, 10, 0),
                      child: Row(
                        children: [
                          Expanded(child: Divider(color: Color(0xFF9CA88E))),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 7),
                            child: Text(
                              'Produk terkait',
                              style: TextStyle(
                                fontFamily: 'ReviewPrompt',
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: Color(0xFF9CA88E))),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 6, 24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var index = 0; index < 2; index++) ...[
                            if (index > 0) const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () => _notice(
                                  context,
                                  'Produk terkait akan dihubungkan ke detail produk Regina.',
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: cream,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        height: 138,
                                        width: double.infinity,
                                        color: const Color(0xFFEEEEF0),
                                        child: Center(
                                          child: Image.asset(
                                            'assets/images/review_related_product.jpeg',
                                            width: 80,
                                            height: 115,
                                            fit: BoxFit.contain,
                                            color: const Color(0xFFEEEEF0),
                                            colorBlendMode: BlendMode.multiply,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          9,
                                          4,
                                          4,
                                          5,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Toples Kaca Bamboo Series',
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontFamily: 'ReviewPrompt',
                                                fontSize: 12,
                                              ),
                                            ),
                                            const Text(
                                              'Rp27.000',
                                              style: TextStyle(
                                                fontFamily: 'ReviewPrompt',
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: green,
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                Image.asset(
                                                  'assets/images/review_tree.png',
                                                  width: 10,
                                                  height: 10,
                                                ),
                                                const SizedBox(width: 3),
                                                const Text(
                                                  '4.8',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: SizedBox(
                height: 50,
                child: ColoredBox(
                  color: green,
                  child: Row(
                    children: [
                      _action(
                        context,
                        'Chat Penjual',
                        Image.asset(
                          'assets/images/review_chat.png',
                          width: 25,
                          height: 25,
                        ),
                      ),
                      const VerticalDivider(width: 1, color: Color(0xFFA9B7AB)),
                      _action(
                        context,
                        'Tambah ke keranjang',
                        const Icon(
                          Icons.shopping_cart_outlined,
                          size: 25,
                          color: Color(0xFFF2EAC0),
                        ),
                      ),
                      const VerticalDivider(width: 1, color: Color(0xFFA9B7AB)),
                      Expanded(
                        child: InkWell(
                          onTap: () => _notice(
                            context,
                            'Beli sekarang akan dihubungkan ke Checkout.',
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Beli sekarang',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFF2EAC0),
                                ),
                              ),
                              Text(
                                'Rp27.000',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFFF2EAC0),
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
        ),
      ),
    ),
  );

  Widget _action(BuildContext context, String label, Widget icon) => Expanded(
    child: InkWell(
      onTap: () =>
          _notice(context, '$label akan dihubungkan ke modul terkait.'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Color(0xFFF2EAC0)),
          ),
        ],
      ),
    ),
  );
}
