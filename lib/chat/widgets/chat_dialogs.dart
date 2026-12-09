import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/seller_knowledge.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Menampilkan popover rating & feedback sesi percakapan pembeli.
Future<void> showChatRatingDialog(
  BuildContext context, {
  int initialRating = 0,
  String initialFeedback = '',
  required Future<void> Function(int rating, String feedback) onSubmit,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => ChatRatingDialog(
      initialRating: initialRating,
      initialFeedback: initialFeedback,
      onSubmit: onSubmit,
    ),
  );
}

/// Popover pemberian rating & feedback percakapan pembeli sesuai desain Figma.
class ChatRatingDialog extends StatefulWidget {
  const ChatRatingDialog({
    super.key,
    required this.onSubmit,
    this.initialRating = 0,
    this.initialFeedback = '',
  });

  final int initialRating;
  final String initialFeedback;
  final Future<void> Function(int rating, String feedback) onSubmit;

  @override
  State<ChatRatingDialog> createState() => _ChatRatingDialogState();
}

class _ChatRatingDialogState extends State<ChatRatingDialog> {
  late final TextEditingController _feedbackController;
  late int _selectedStars;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedStars = widget.initialRating.clamp(0, 5);
    _feedbackController = TextEditingController(text: widget.initialFeedback);
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_selectedStars == 0) {
      setState(() => _errorMessage = 'Pilih rating bintang terlebih dahulu.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(_selectedStars, _feedbackController.text.trim());
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FeedbackDialogShell(
      title: 'Ratingmu terhadap percakapan tadi',
      fieldLabel: 'Feedback :',
      fieldHint: 'Masukkan feedback Anda...',
      submitLabel: 'Beri Rating',
      controller: _feedbackController,
      isSubmitting: _isSubmitting,
      errorMessage: _errorMessage,
      onSubmit: _handleSubmit,
      topContent: Wrap(
        alignment: WrapAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: List.generate(5, (index) {
          final starValue = index + 1;
          final isFilled = starValue <= _selectedStars;
          return IconButton(
            tooltip: 'Bintang $starValue',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: EdgeInsets.zero,
            onPressed: _isSubmitting
                ? null
                : () => setState(() {
                    _selectedStars = starValue;
                    _errorMessage = null;
                  }),
            icon: Icon(
              Icons.star_rounded,
              size: 34,
              color: isFilled
                  ? ChatPalette.starActive
                  : ChatPalette.starInactive,
            ),
          );
        }),
      ),
    );
  }
}

/// Menampilkan popover laporan pengguna.
Future<void> showChatReportDialog(
  BuildContext context, {
  required Future<void> Function(String reason) onSubmit,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => ChatReportDialog(onSubmit: onSubmit),
  );
}

/// Popover pelaporan pengguna oleh pembeli atau penjual sesuai desain Figma.
class ChatReportDialog extends StatefulWidget {
  const ChatReportDialog({super.key, required this.onSubmit});

  final Future<void> Function(String reason) onSubmit;

  @override
  State<ChatReportDialog> createState() => _ChatReportDialogState();
}

class _ChatReportDialogState extends State<ChatReportDialog> {
  final TextEditingController _reasonController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _errorMessage = 'Alasan pelaporan wajib diisi.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(reason);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FeedbackDialogShell(
      title: 'Laporkan Pengguna ini?',
      centerTitle: true,
      fieldLabel: 'Alasan Pelaporan:',
      fieldHint: 'Masukkan alasan pelaporan Anda...',
      submitLabel: 'Laporkan',
      controller: _reasonController,
      isSubmitting: _isSubmitting,
      errorMessage: _errorMessage,
      onChanged: (_) {
        if (_errorMessage != null) setState(() => _errorMessage = null);
      },
      onSubmit: _handleSubmit,
    );
  }
}

class _FeedbackDialogShell extends StatelessWidget {
  const _FeedbackDialogShell({
    required this.title,
    required this.fieldLabel,
    required this.fieldHint,
    required this.submitLabel,
    required this.controller,
    required this.onSubmit,
    this.centerTitle = false,
    this.topContent,
    this.isSubmitting = false,
    this.errorMessage,
    this.onChanged,
  });

  final String title;
  final bool centerTitle;
  final String fieldLabel;
  final String fieldHint;
  final String submitLabel;
  final TextEditingController controller;
  final VoidCallback onSubmit;
  final Widget? topContent;
  final bool isSubmitting;
  final String? errorMessage;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ChatPalette.canvas,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: centerTitle ? TextAlign.center : TextAlign.start,
                style: GoogleFonts.changa(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.darkSage,
                ),
              ),
              if (topContent != null) ...[
                const SizedBox(height: 12),
                topContent!,
              ],
              const SizedBox(height: 16),
              Text(
                fieldLabel,
                style: GoogleFonts.changa(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.darkSage,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                enabled: !isSubmitting,
                onChanged: onChanged,
                minLines: 4,
                maxLines: 5,
                style: GoogleFonts.prompt(
                  fontSize: 13.5,
                  color: ChatPalette.forestText,
                ),
                decoration: InputDecoration(
                  hintText: fieldHint,
                  hintStyle: GoogleFonts.prompt(
                    fontSize: 13.5,
                    color: ChatPalette.avatarIcon,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                ChatToastCard(message: errorMessage!, isError: true),
              ],
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: isSubmitting ? null : onSubmit,
                  style: FilledButton.styleFrom(
                    backgroundColor: ChatPalette.oliveAccent,
                    foregroundColor: ChatPalette.forestText,
                    minimumSize: const Size(120, 42),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 10,
                    ),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ChatPalette.forestText,
                          ),
                        )
                      : Text(
                          submitLabel,
                          style: GoogleFonts.prompt(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog edit kata kunci & jawaban basis pengetahuan bot penjual.
Future<void> showKnowledgeEditDialog(
  BuildContext context, {
  required SellerKnowledgeItem item,
  required List<Produk> sellerProducts,
  required Future<void> Function({
    required String question,
    required String answer,
    String? productId,
    required String productName,
    required bool clearProduct,
  })
  onSave,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _KnowledgeEditDialog(
      item: item,
      sellerProducts: sellerProducts,
      onSave: onSave,
    ),
  );
}

class _KnowledgeEditDialog extends StatefulWidget {
  const _KnowledgeEditDialog({
    required this.item,
    required this.sellerProducts,
    required this.onSave,
  });

  final SellerKnowledgeItem item;
  final List<Produk> sellerProducts;
  final Future<void> Function({
    required String question,
    required String answer,
    String? productId,
    required String productName,
    required bool clearProduct,
  })
  onSave;

  @override
  State<_KnowledgeEditDialog> createState() => _KnowledgeEditDialogState();
}

class _KnowledgeEditDialogState extends State<_KnowledgeEditDialog> {
  late final TextEditingController _questionController;
  late final TextEditingController _answerController;
  String? _selectedProductId;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController(text: widget.item.question);
    _answerController = TextEditingController(text: widget.item.answer);
    _selectedProductId = widget.item.productId;
  }

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final question = _questionController.text.trim();
    final answer = _answerController.text.trim();
    if (question.isEmpty || answer.isEmpty) {
      setState(() => _errorMessage = 'Kata kunci dan balasan wajib diisi.');
      return;
    }

    String productName = '';
    if (_selectedProductId != null) {
      for (final product in widget.sellerProducts) {
        if (product.id == _selectedProductId) {
          productName = product.name;
          break;
        }
      }
      if (productName.isEmpty && _selectedProductId == widget.item.productId) {
        productName = widget.item.productName;
      }
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(
        question: question,
        answer: answer,
        productId: _selectedProductId,
        productName: productName,
        clearProduct: _selectedProductId == null,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final validProductIds = widget.sellerProducts
        .map((p) => p.id)
        .whereType<String>()
        .toSet();
    final dropdownValue =
        (_selectedProductId != null &&
            validProductIds.contains(_selectedProductId))
        ? _selectedProductId
        : null;

    return Dialog(
      backgroundColor: ChatPalette.canvas,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit Kata Kunci',
                style: GoogleFonts.changa(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.forestText,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Produk Terkait',
                style: GoogleFonts.prompt(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.darkSage,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    isExpanded: true,
                    value: dropdownValue,
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          'Umum Toko (Semua Produk)',
                          style: GoogleFonts.prompt(fontSize: 13),
                        ),
                      ),
                      ...widget.sellerProducts
                          .where((p) => (p.id ?? '').isNotEmpty)
                          .map(
                            (p) => DropdownMenuItem<String?>(
                              value: p.id,
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.prompt(fontSize: 13),
                              ),
                            ),
                          ),
                    ],
                    onChanged: _isSaving
                        ? null
                        : (val) => setState(() => _selectedProductId = val),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Kata Kunci / Pertanyaan',
                style: GoogleFonts.prompt(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.darkSage,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _questionController,
                enabled: !_isSaving,
                style: GoogleFonts.prompt(fontSize: 13.5),
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Balasan Resmi',
                style: GoogleFonts.prompt(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.darkSage,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _answerController,
                enabled: !_isSaving,
                minLines: 3,
                maxLines: 5,
                style: GoogleFonts.prompt(fontSize: 13.5),
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                ChatToastCard(message: _errorMessage!, isError: true),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(
                      'Batal',
                      style: GoogleFonts.prompt(color: ChatPalette.darkSage),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _isSaving ? null : _handleSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: ChatPalette.oliveAccent,
                      foregroundColor: ChatPalette.forestText,
                      shape: const StadiumBorder(),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ChatPalette.forestText,
                            ),
                          )
                        : Text(
                            'Simpan',
                            style: GoogleFonts.prompt(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
