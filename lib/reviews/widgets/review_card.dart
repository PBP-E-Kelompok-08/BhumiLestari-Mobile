import 'package:flutter/material.dart';

import '../review.dart';

abstract final class ReviewColors {
  static const canvas = Color(0xFFE9F3D2);
  static const surface = Color(0xFFFAF6E9);
  static const green = Color(0xFF4E6B5F);
}

class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.review,
    this.onEdit,
    this.onDelete,
    this.busy = false,
    this.onReport,
    this.onReply,
    this.onDeleteReply,
  });

  final StoreReview review;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool busy;
  final VoidCallback? onReport;
  final VoidCallback? onReply;
  final VoidCallback? onDeleteReply;

  @override
  Widget build(BuildContext context) {
    final date = review.createdAt.toLocal();
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Card(
      color: ReviewColors.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: ReviewColors.canvas,
                  foregroundColor: ReviewColors.green,
                  child: Icon(Icons.person_outline),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    review.buyer,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if ((review.canEdit && onEdit != null) ||
                    (review.canDelete && onDelete != null) ||
                    onReport != null)
                  PopupMenuButton<String>(
                    key: Key('review-actions-${review.id}'),
                    tooltip: 'Kelola ulasan',
                    enabled: !busy,
                    onSelected: (action) {
                      if (action == 'edit') {
                        onEdit?.call();
                      } else if (action == 'report') {
                        onReport?.call();
                      } else {
                        onDelete?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      if (review.canEdit && onEdit != null)
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit ulasan'),
                        ),
                      if (review.canDelete && onDelete != null)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus ulasan'),
                        ),
                      if (onReport != null)
                        const PopupMenuItem(
                          value: 'report',
                          child: Text('Laporkan ulasan'),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                ReviewRating(rating: review.rating),
                Text(
                  '$dateLabel${review.edited ? ' · Diedit' : ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              review.productName,
              style: const TextStyle(color: ReviewColors.green),
            ),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(review.comment),
            ],
            if (review.photosLocked) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.lock_outline, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Login untuk melihat ${review.photoCount} foto ulasan.',
                    ),
                  ),
                ],
              ),
            ] else if (review.photos.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: review.photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      review.photos[index],
                      width: 90,
                      height: 90,
                      fit: BoxFit.cover,
                      semanticLabel: 'Foto ulasan ${index + 1}',
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: 90,
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (review.reply != null) ...[
              const Divider(height: 24),
              const Text(
                'Balasan penjual',
                style: TextStyle(
                  color: ReviewColors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(review.reply!),
              if (onReply != null || onDeleteReply != null)
                Wrap(
                  spacing: 8,
                  children: [
                    if (onReply != null)
                      TextButton(
                        onPressed: busy ? null : onReply,
                        child: const Text('Edit balasan'),
                      ),
                    if (onDeleteReply != null)
                      TextButton(
                        onPressed: busy ? null : onDeleteReply,
                        child: const Text('Hapus balasan'),
                      ),
                  ],
                ),
            ],
            if (review.reply == null && onReply != null)
              TextButton.icon(
                onPressed: busy ? null : onReply,
                icon: const Icon(Icons.reply_outlined),
                label: const Text('Balas ulasan'),
              ),
          ],
        ),
      ),
    );
  }
}

class ReviewRating extends StatelessWidget {
  const ReviewRating({super.key, required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Rating $rating dari 5',
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (index) => Icon(
            index < rating ? Icons.park : Icons.park_outlined,
            color: ReviewColors.green,
            size: 18,
          ),
        ),
      ),
    ),
  );
}
