import 'package:flutter/material.dart';

import 'product_review_snippet.dart';

class ReviewStoreHeader extends StatelessWidget {
  const ReviewStoreHeader({
    super.key,
    required this.storeName,
    required this.description,
    this.detail,
  });

  final String storeName;
  final String description;
  final String? detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFE9F3CF),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.storefront_outlined,
          size: 24,
          color: ProductReviewSnippet.green,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              storeName,
              style: const TextStyle(
                fontFamily: 'ReviewPrompt',
                fontSize: 15,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: ProductReviewSnippet.green,
              ),
            ),
            const SizedBox(height: 4),
            Text(description, style: _secondary),
            if (detail != null) ...[
              const SizedBox(height: 2),
              Text(detail!, style: _secondary),
            ],
          ],
        ),
      ),
    ],
  );

  static const _secondary = TextStyle(
    fontFamily: 'ReviewLatin',
    fontSize: 12,
    height: 1.45,
    color: ProductReviewSnippet.muted,
  );
}
