import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

import '../review_service.dart';
import '../review.dart';
import '../review_photo.dart';
import '../widgets/review_photo_picker.dart';
import '../widgets/product_review_snippet.dart';

class ReviewFormArguments {
  const ReviewFormArguments({
    required this.storeId,
    required this.productId,
    required this.storeName,
    required this.productName,
  });
  final int storeId;
  final String productId;
  final String storeName;
  final String productName;
}

class ReviewFormPage extends StatefulWidget {
  const ReviewFormPage({
    super.key,
    required this.arguments,
    this.service,
    this.demo = false,
    this.photoPicker,
    this.initialReview,
  });
  final ReviewFormArguments arguments;
  final ReviewService? service;
  final bool demo;
  final ReviewPhotoPicker? photoPicker;
  final StoreReview? initialReview;

  @override
  State<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends State<ReviewFormPage> {
  final _form = GlobalKey<FormState>();
  final _comment = TextEditingController();
  int _rating = 0;
  bool _sending = false;
  bool _pickingPhotos = false;
  List<ReviewPhoto> _photos = [];
  String? _ratingError;
  String? _error;
  static const _green = ProductReviewSnippet.green;
  static const _cream = ProductReviewSnippet.cream;

  @override
  void initState() {
    super.initState();
    final review = widget.initialReview;
    if (review != null) {
      _rating = review.rating;
      _comment.text = review.comment;
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || _pickingPhotos) return;
    final valid = _form.currentState!.validate();
    setState(() {
      _ratingError = _rating == 0
          ? 'Pilih rating 1–5 pohon terlebih dahulu.'
          : null;
    });
    if (!valid || _rating == 0) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final service = widget.service ?? ReviewService(UserSession.apiClient);
      final existing = widget.initialReview;
      final review = existing != null
          ? await service.update(
              reviewId: existing.id,
              rating: _rating,
              comment: _comment.text,
            )
          : await service.create(
              storeId: widget.arguments.storeId,
              productId: widget.arguments.productId,
              rating: _rating,
              comment: _comment.text,
              photos: _photos,
            );
      if (!mounted) return;
      // Allow the successful pop after the request has completed.
      setState(() => _sending = false);
      Navigator.of(context).pop(review);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme.apply(fontFamily: 'ReviewLatin'),
    ),
    child: PopScope(
      canPop: !_sending,
      child: Scaffold(
        backgroundColor: const Color(0xFFE9F3CF),
        appBar: AppBar(
          centerTitle: false,
          titleSpacing: 8,
          title: Text(
            widget.initialReview == null ? 'Tulis Ulasan' : 'Edit Ulasan',
            style: const TextStyle(
              fontFamily: 'ReviewPrompt',
              fontSize: 18,
              height: 1,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: _cream,
          foregroundColor: _green,
          leading: BackButton(
            onPressed: _sending ? null : () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _panel(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9F3CF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: _green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.arguments.productName,
                              style: const TextStyle(
                                fontFamily: 'ReviewPrompt',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.arguments.storeName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _panel(
                  child: Column(
                    children: [
                      const Text(
                        'Bagaimana pengalaman belanjamu?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'ReviewPrompt',
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ketuk pohon untuk memberi penilaian',
                        style: TextStyle(
                          fontSize: 12,
                          color: ProductReviewSnippet.muted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var value = 1; value <= 5; value++)
                            Semantics(
                              label: '$value dari 5 pohon',
                              button: true,
                              selected: value == _rating,
                              child: InkWell(
                                key: Key('rating-$value'),
                                onTap: _sending
                                    ? null
                                    : () => setState(() {
                                        _rating = value;
                                        _ratingError = null;
                                      }),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.all(7),
                                  child: Image.asset(
                                    value <= _rating
                                        ? 'assets/images/review_tree.png'
                                        : 'assets/images/review_tree_empty.png',
                                    width: 34,
                                    height: 40,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _rating == 0
                            ? 'Belum ada rating'
                            : [
                                'Sangat kurang',
                                'Kurang',
                                'Cukup',
                                'Baik',
                                'Sangat baik',
                              ][_rating - 1],
                        style: const TextStyle(color: _green, fontSize: 12),
                      ),
                      if (_ratingError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _ratingError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ceritakan pengalamanmu',
                        style: TextStyle(
                          fontFamily: 'ReviewPrompt',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Komentar opsional. Bagikan pendapat jujur tentang produk dan pelayanan toko.',
                        style: TextStyle(
                          fontSize: 12,
                          color: ProductReviewSnippet.muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('review-comment'),
                        controller: _comment,
                        enabled: !_sending,
                        minLines: 5,
                        maxLines: 8,
                        maxLength: 1000,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(
                          fontFamily: 'ReviewLatin',
                          fontSize: 13,
                          height: 1.5,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Bagaimana kualitas, bahan, atau kenyamanan produk?',
                          hintStyle: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF8A948F),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: Color(0xFFCBD5B8),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: _green),
                          ),
                        ),
                        validator: (value) =>
                            (value?.characters.length ?? 0) > 1000
                            ? 'Maksimal 1.000 karakter.'
                            : null,
                      ),
                    ],
                  ),
                ),
                if (widget.initialReview == null) ...[
                  const SizedBox(height: 16),
                  _panel(
                    child: ReviewPhotoPickerField(
                      disabled: _sending,
                      picker: widget.photoPicker,
                      onChanged: (photos) => setState(() => _photos = photos),
                      onBusyChanged: (busy) =>
                          setState(() => _pickingPhotos = busy),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Edit hanya mengubah rating dan komentar. Foto yang sudah diunggah tetap tersimpan.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: ProductReviewSnippet.muted,
                    ),
                  ),
                ],
                if (!widget.demo) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Ulasan hanya dapat dikirim untuk produk yang dibeli pada pesanan selesai.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: ProductReviewSnippet.muted,
                    ),
                  ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      key: const Key('review-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('submit-review'),
                  onPressed: _sending || _pickingPhotos ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: _cream,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _cream,
                          ),
                        )
                      : Text(
                          widget.initialReview == null
                              ? 'Kirim Ulasan'
                              : 'Simpan Perubahan',
                          style: const TextStyle(
                            fontFamily: 'ReviewPrompt',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _panel({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _cream,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}
