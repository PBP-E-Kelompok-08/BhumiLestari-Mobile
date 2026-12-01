import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

import 'product_review_snippet.dart';

class ReviewTextActionDialog extends StatefulWidget {
  const ReviewTextActionDialog({
    super.key,
    required this.title,
    required this.label,
    required this.submitLabel,
    required this.onSubmit,
    this.minLength = 1,
    this.initialText = '',
  });
  final String title, label, submitLabel, initialText;
  final int minLength;
  final Future<void> Function(String text) onSubmit;
  @override
  State<ReviewTextActionDialog> createState() => _ReviewTextActionDialogState();
}

class _ReviewTextActionDialogState extends State<ReviewTextActionDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _text;
  bool _sending = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_text.text.trim());
      if (!mounted) return;
      setState(() => _sending = false);
      Navigator.pop(context, true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
    child: AlertDialog(
      backgroundColor: ProductReviewSnippet.cream,
      title: Text(
        widget.title,
        style: const TextStyle(
          fontFamily: 'ReviewPrompt',
          fontSize: 18,
          color: ProductReviewSnippet.green,
          fontWeight: FontWeight.w500,
        ),
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('review-action-text'),
                  controller: _text,
                  enabled: !_sending,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 300,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(
                    fontFamily: 'ReviewLatin',
                    fontSize: 13,
                    height: 1.5,
                  ),
                  decoration: InputDecoration(
                    labelText: widget.label,
                    alignLabelWithHint: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  validator: (text) {
                    final length = (text ?? '').trim().characters.length;
                    if (length < widget.minLength) {
                      return widget.minLength == 1
                          ? 'Pesan wajib diisi.'
                          : 'Alasan minimal ${widget.minLength} karakter.';
                    }
                    if (length > 300) return 'Maksimal 300 karakter.';
                    return null;
                  },
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      fontFamily: 'ReviewLatin',
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('submit-review-action'),
          onPressed: _sending ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: ProductReviewSnippet.green,
            foregroundColor: ProductReviewSnippet.cream,
          ),
          child: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.submitLabel),
        ),
      ],
    ),
  );
}
