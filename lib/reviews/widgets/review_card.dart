import 'package:flutter/material.dart';

import '../review.dart';
import '../screens/review_photo_viewer.dart';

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
    this.compact = false,
  });

  final StoreReview review;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool busy;
  final VoidCallback? onReport;
  final VoidCallback? onReply;
  final VoidCallback? onDeleteReply;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final date = review.createdAt.toLocal();
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Card(
      color: compact ? Colors.white : ReviewColors.surface,
      elevation: 0,
      shape: compact
          ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))
          : null,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: compact ? 18 : 20,
                  backgroundColor: ReviewColors.canvas,
                  foregroundColor: ReviewColors.green,
                  child: Icon(Icons.person_outline, size: compact ? 22 : 24),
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
                ReviewRating(rating: review.rating, compact: compact),
                Text(
                  '$dateLabel${review.edited ? ' · Diedit' : ''}',
                  style: compact
                      ? const TextStyle(fontSize: 12, color: Color(0xFF5B6B63))
                      : Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              review.productName,
              style: TextStyle(
                color: ReviewColors.green,
                fontSize: compact ? 12 : null,
              ),
            ),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                review.comment,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Color(0xFF3C4A45),
                ),
              ),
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
                    child: Tooltip(
                      message: 'Perbesar foto ulasan ${index + 1}',
                      child: InkWell(
                        key: ValueKey('open-review-photo-${review.id}-$index'),
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => ReviewPhotoViewer(
                              photos: review.photos,
                              initialIndex: index,
                            ),
                          ),
                        ),
                        child: Stack(
                          children: [
                            Image.network(
                              review.photos[index],
                              width: 90,
                              height: 90,
                              fit: BoxFit.cover,
                              semanticLabel: 'Foto ulasan ${index + 1}',
                              errorBuilder: (_, _, _) => const SizedBox(
                                width: 90,
                                height: 90,
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                            const Positioned(
                              right: 4,
                              bottom: 4,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(6),
                                  ),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.all(3),
                                  child: Icon(
                                    Icons.zoom_in_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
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
  const ReviewRating({super.key, required this.rating, this.compact = false});
  final int rating;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Rating $rating dari 5',
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (index) => compact
              ? Image.asset(
                  index < rating
                      ? 'assets/images/review_tree.png'
                      : 'assets/images/review_tree_empty.png',
                  width: 17,
                  height: 17,
                )
              : Icon(
                  index < rating ? Icons.park : Icons.park_outlined,
                  color: ReviewColors.green,
                  size: 18,
                ),
        ),
      ),
    ),
  );
}
