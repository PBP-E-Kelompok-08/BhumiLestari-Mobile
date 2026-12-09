import 'package:flutter/material.dart';

import '../review.dart';

/// Compact review section from Figma 778:202. Data and actions are injected by
/// the product page; no sample customer data is included in this widget.
class ProductReviewSnippet extends StatelessWidget {
  const ProductReviewSnippet({
    super.key,
    required this.average,
    required this.total,
    required this.onWriteReview,
    required this.onViewAll,
    this.review,
    this.avatar,
  });

  final double average;
  final int total;
  final StoreReview? review;
  final ImageProvider? avatar;
  final VoidCallback onWriteReview;
  final VoidCallback onViewAll;

  static const cream = Color(0xFFFAF6E9);
  static const green = Color(0xFF4F6B5E);
  static const ink = Color(0xFF1F2D2A);
  static const muted = Color(0xFF5B6B63);

  @override
  Widget build(BuildContext context) {
    final item = review;
    return Container(
      decoration: BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(5),
      ),
      padding: const EdgeInsets.fromLTRB(20, 7, 17, 6),
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: 'ReviewNoto',
          fontFamilyFallback: ['ReviewLatin'],
          fontSize: 12,
          color: ink,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/review_tree.png',
                    width: 14.44,
                    height: 14.44,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${average.toStringAsFixed(1)} / 5.0',
                    style: const TextStyle(
                      fontFamily: 'ReviewPrompt',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text('Ulasan ($total)', style: const TextStyle(color: muted)),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Semantics(
              button: true,
              label: 'Tulis ulasan',
              child: InkWell(
                key: const Key('write-review'),
                onTap: onWriteReview,
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFCBD5B8)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Tulis Ulasan...',
                    style: TextStyle(fontSize: 11, color: Color(0xFF8A948F)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (item == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Belum ada ulasan.'),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(left: 7),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12.5,
                      backgroundColor: const Color(0xFFD4D4DA),
                      backgroundImage: avatar,
                      child: avatar == null
                          ? const Icon(
                              Icons.person_outline,
                              size: 17,
                              color: muted,
                            )
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.buyer,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Wrap(
                  spacing: 7,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      label: 'Rating ${item.rating} dari 5',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          5,
                          (index) => Image.asset(
                            index < item.rating
                                ? 'assets/images/review_tree.png'
                                : 'assets/images/review_tree_empty.png',
                            width: 14,
                            height: 14,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      _date(item.createdAt),
                      style: const TextStyle(fontSize: 10, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.comment,
                  style: const TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: Color(0xFF3C4A45),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Center(
              child: Semantics(
                button: true,
                child: InkWell(
                  key: const Key('view-all-reviews'),
                  onTap: onViewAll,
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: green, width: 1.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lihat Ulasan Lain',
                          style: TextStyle(
                            fontFamily: 'ReviewPrompt',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: green,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_right, size: 14, color: green),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _date(DateTime value) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final date = value.toLocal();
    return '${date.day} ${months[date.month - 1]} ${date.year} '
        '${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')}';
  }
}
