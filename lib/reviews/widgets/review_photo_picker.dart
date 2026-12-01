import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

import '../review_photo.dart';
import 'product_review_snippet.dart';

class ReviewPhotoPickerField extends StatefulWidget {
  const ReviewPhotoPickerField({
    super.key,
    required this.onChanged,
    required this.onBusyChanged,
    this.disabled = false,
    this.picker,
    this.loadPhoto = ReviewPhoto.fromFile,
  });
  final ValueChanged<List<ReviewPhoto>> onChanged;
  final ValueChanged<bool> onBusyChanged;
  final bool disabled;
  final ReviewPhotoPicker? picker;
  final ReviewPhotoLoader loadPhoto;
  @override
  State<ReviewPhotoPickerField> createState() => _ReviewPhotoPickerFieldState();
}

class _ReviewPhotoPickerFieldState extends State<ReviewPhotoPickerField> {
  final List<ReviewPhoto> _photos = [];
  bool _picking = false;
  String? _error;

  Future<void> _pick() async {
    if (_picking || widget.disabled) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    widget.onBusyChanged(true);
    try {
      final files = await (widget.picker ?? pickReviewPhotos)();
      if (!mounted || files.isEmpty) return;
      if (files.length + _photos.length > ReviewPhoto.maxCount) {
        throw const ApiException(
          message: 'Maksimal 3 foto. Kurangi jumlah pilihanmu.',
        );
      }
      final additions = <ReviewPhoto>[];
      for (final file in files) {
        additions.add(await widget.loadPhoto(file));
      }
      if (!mounted) return;
      setState(() => _photos.addAll(additions));
      widget.onChanged(List.unmodifiable(_photos));
    } on Object catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Foto belum dapat dipilih. Coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() => _picking = false);
        widget.onBusyChanged(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Tambahkan foto',
        style: TextStyle(
          fontFamily: 'ReviewPrompt',
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Opsional · Maks. 3 foto · JPG, PNG, WEBP · 2 MB/foto',
        style: TextStyle(
          fontSize: 11,
          height: 1.5,
          color: ProductReviewSnippet.muted,
        ),
      ),
      const SizedBox(height: 12),
      if (_photos.isNotEmpty) ...[
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var index = 0; index < _photos.length; index++)
              SizedBox(
                width: 88,
                height: 88,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _photos[index].bytes,
                          fit: BoxFit.cover,
                          semanticLabel: 'Foto ulasan ${index + 1}',
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton(
                        key: Key('remove-photo-$index'),
                        tooltip: 'Hapus foto ${index + 1}',
                        style: IconButton.styleFrom(
                          backgroundColor: ProductReviewSnippet.cream,
                        ),
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: widget.disabled || _picking
                            ? null
                            : () {
                                setState(() {
                                  _photos.removeAt(index);
                                  _error = null;
                                });
                                widget.onChanged(List.unmodifiable(_photos));
                              },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      OutlinedButton.icon(
        key: const Key('pick-review-photos'),
        onPressed:
            widget.disabled ||
                _picking ||
                _photos.length == ReviewPhoto.maxCount
            ? null
            : _pick,
        style: OutlinedButton.styleFrom(
          foregroundColor: ProductReviewSnippet.green,
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: _picking
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add_photo_alternate_outlined),
        label: Text(
          _picking ? 'Memeriksa foto…' : 'Pilih Foto (${_photos.length}/3)',
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _error!,
            key: const Key('photo-error'),
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ),
    ],
  );
}
