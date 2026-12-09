import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import 'product_review_snippet.dart';

/// The catalogue product photo, kept uncropped inside a fixed square.
class ReviewProductThumbnail extends StatelessWidget {
  const ReviewProductThumbnail({
    super.key,
    this.imageUrl,
    this.baseUrl = ApiConfig.baseUrl,
    this.size = 56,
  });

  final String? imageUrl;
  final String baseUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final path = imageUrl?.trim() ?? '';
    final url = path.isEmpty
        ? null
        : Uri.parse(baseUrl).resolve(path).toString();
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: url == null ? const Color(0xFFE9F3CF) : Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: url == null
          ? const Icon(
              Icons.shopping_bag_outlined,
              color: ProductReviewSnippet.green,
            )
          : Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.image_not_supported_outlined,
                color: ProductReviewSnippet.green,
              ),
            ),
    );
  }
}
