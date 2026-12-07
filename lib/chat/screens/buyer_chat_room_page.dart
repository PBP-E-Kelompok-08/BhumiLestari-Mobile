import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/chat_session.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_dialogs.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_room_widgets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_sheets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Halaman ruang obrolan pembeli (mendukung sesi AI, handover, direct, & polling 5 detik).
class BuyerChatRoomPage extends StatefulWidget {
  const BuyerChatRoomPage({
    super.key,
    required this.sessionId,
    this.initialStoreName,
    this.initialBotName,
    this.chatService,
    this.pollingInterval = const Duration(seconds: 5),
    this.productCatalogLoader,
  });

  final String sessionId;
  final String? initialStoreName;
  final String? initialBotName;
  final ChatService? chatService;
  final Duration? pollingInterval;
  final Future<List<Produk>> Function(String keyword)? productCatalogLoader;

  @override
  State<BuyerChatRoomPage> createState() => _BuyerChatRoomPageState();
}

class _BuyerChatRoomPageState extends State<BuyerChatRoomPage>
    with WidgetsBindingObserver {
  late final ChatService _chatService;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late String _activeSessionId;
  ChatSessionDetail? _detail;
  bool _isLoading = true;
  bool _isPolling = false;
  bool _isSending = false;
  bool _isMutatingSession = false;
  bool _isAppResumed = true;
  bool _hasAutoPromptedRating = false;
  String? _errorMessage;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chatService = widget.chatService ?? ChatService();
    _activeSessionId = widget.sessionId;
    _loadSession();
    final interval = widget.pollingInterval;
    if (interval != null) {
      _pollingTimer = Timer.periodic(interval, (_) => _pollSession());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppResumed = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSession({
    bool silent = false,
    bool scrollToBottom = false,
  }) async {
    if (!mounted) return;
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final previousCount = _detail?.messages.length ?? 0;
      final detail = await _chatService.getSessionMessages(_activeSessionId);
      if (!mounted) return;

      setState(() {
        _detail = detail;
        _isLoading = false;
        _errorMessage = null;
      });

      if (scrollToBottom || detail.messages.length > previousCount) {
        _scrollToEnd();
      }

      if (detail.isResolved &&
          detail.rating == null &&
          !_hasAutoPromptedRating) {
        _hasAutoPromptedRating = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openRatingDialog();
        });
      }
    } catch (error) {
      if (!mounted || silent) return;
      setState(() {
        _errorMessage = apiErrorMessage(error);
        _isLoading = false;
      });
    }
  }

  Future<void> _pollSession() async {
    if (!mounted ||
        !_isAppResumed ||
        _isPolling ||
        _isSending ||
        _isMutatingSession) {
      return;
    }
    _isPolling = true;
    try {
      await _loadSession(silent: true);
    } finally {
      _isPolling = false;
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _handleSend() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      showChatToast(
        context,
        message: 'Pesan tidak boleh kosong.',
        isError: true,
      );
      return;
    }

    if (_detail?.isResolved ?? false) {
      showChatToast(
        context,
        message: 'Sesi percakapan sudah selesai.',
        isError: true,
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      final isAi = _detail?.isAiSession ?? true;
      if (isAi) {
        final result = await _chatService.sendAiMessage(
          _activeSessionId,
          text,
        );
        if (!mounted) return;
        _messageController.clear();
        if (result.handover &&
            result.directSessionId != null &&
            result.directSessionId!.isNotEmpty) {
          _activeSessionId = result.directSessionId!;
          showChatToast(
            context,
            message: result.noticeMessage ?? result.reply,
          );
        }
      } else {
        await _chatService.sendDirectMessage(_activeSessionId, text);
        if (!mounted) return;
        _messageController.clear();
      }

      setState(() => _isSending = false);
      await _loadSession(silent: true, scrollToBottom: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSending = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _handleEscalateToSeller() async {
    if (_isMutatingSession) return;
    setState(() => _isMutatingSession = true);
    try {
      final result = await _chatService.escalateToSeller(_activeSessionId);
      if (!mounted) return;
      setState(() {
        _activeSessionId = result.directSessionId;
        _isMutatingSession = false;
      });
      showChatToast(context, message: result.message);
      await _loadSession(scrollToBottom: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutatingSession = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _handleSwitchToAi() async {
    if (_isMutatingSession) return;
    setState(() => _isMutatingSession = true);
    try {
      final result = await _chatService.switchToAi(_activeSessionId);
      if (!mounted) return;
      setState(() {
        _activeSessionId = result.aiSessionId;
        _isMutatingSession = false;
      });
      showChatToast(context, message: result.message);
      await _loadSession(scrollToBottom: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutatingSession = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _openProductContextManager() async {
    final detail = _detail;
    if (detail == null) return;
    final updated = await showProductContextSheet(
      context,
      sessionId: _activeSessionId,
      initialContexts: detail.productContexts,
      chatService: _chatService,
      loadCatalog: widget.productCatalogLoader,
    );
    if (!mounted || updated == null) return;
    await _loadSession(silent: true);
  }

  Future<void> _removeProductContext(String productId) async {
    try {
      await _chatService.deleteProductContext(
        _activeSessionId,
        productId: productId,
      );
      if (!mounted) return;
      showChatToast(context, message: 'Konteks produk dihapus.');
      await _loadSession(silent: true);
    } catch (error) {
      if (!mounted) return;
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _openRatingDialog() async {
    final existing = _detail?.rating;
    await showChatRatingDialog(
      context,
      initialRating: existing?.rating ?? 0,
      initialFeedback: existing?.feedback ?? '',
      onSubmit: (rating, feedback) async {
        await _chatService.submitSessionRating(
          _activeSessionId,
          rating: rating,
          feedback: feedback,
        );
        if (!mounted) return;
        showChatToast(
          context,
          message: 'Terima kasih atas rating dan feedback Anda!',
        );
        await _loadSession(silent: true);
      },
    );
  }

  Future<void> _openReportDialog() async {
    final sellerId = _detail?.seller.id ?? 0;
    if (sellerId <= 0) {
      showChatToast(
        context,
        message: 'Data penjual belum tersedia untuk dilaporkan.',
        isError: true,
      );
      return;
    }

    await showChatReportDialog(
      context,
      onSubmit: (reason) async {
        final res = await _chatService.reportUser(
          reportedUserId: sellerId,
          reason: reason,
          sessionId: _activeSessionId,
        );
        if (!mounted) return;
        showChatToast(context, message: res.message);
      },
    );
  }

  Future<void> _toggleArchive() async {
    try {
      final isArchived = await _chatService.toggleArchiveSession(
        _activeSessionId,
      );
      if (!mounted) return;
      showChatToast(
        context,
        message: isArchived
            ? 'Percakapan diarsipkan.'
            : 'Percakapan dikeluarkan dari arsip.',
      );
      await _loadSession(silent: true);
    } catch (error) {
      if (!mounted) return;
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final storeTitle =
        detail?.seller.displayName ??
        ((widget.initialStoreName?.trim().isNotEmpty ?? false)
            ? widget.initialStoreName!.trim()
            : 'Nama Toko');
    final subtitle = detail == null
        ? 'Memuat sesi...'
        : detail.isAiSession
        ? 'Asisten AI (${widget.initialBotName ?? detail.seller.botName})'
        : (detail.isResolved ? 'Sesi Selesai' : 'Obrolan Langsung Penjual');

    return Scaffold(
      backgroundColor: ChatPalette.canvas,
      appBar: ChatRoomAppBar(
        title: storeTitle,
        subtitle: subtitle,
        actions: [
          IconButton(
            tooltip: 'Laporkan penjual',
            onPressed: _openReportDialog,
            icon: const Icon(
              Icons.person_off,
              color: ChatPalette.appBarIconDark,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opsi obrolan',
            icon: const Icon(
              Icons.more_vert,
              color: ChatPalette.appBarIconDark,
            ),
            onSelected: (value) {
              switch (value) {
                case 'rating':
                  _openRatingDialog();
                case 'escalate':
                  _handleEscalateToSeller();
                case 'switch_ai':
                  _handleSwitchToAi();
                case 'products':
                  _openProductContextManager();
                case 'report':
                  _openReportDialog();
                case 'archive':
                  _toggleArchive();
                case 'refresh':
                  _loadSession();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'rating',
                child: Text('Beri Rating Percakapan'),
              ),
              if (detail?.isAiSession == true && !(detail?.isResolved ?? false))
                const PopupMenuItem(
                  value: 'escalate',
                  child: Text('Hubungi Penjual Langsung'),
                ),
              if (detail?.isDirectSession == true &&
                  !(detail?.isResolved ?? false))
                const PopupMenuItem(
                  value: 'switch_ai',
                  child: Text('Beralih ke Asisten AI'),
                ),
              const PopupMenuItem(
                value: 'products',
                child: Text('Kelola Konteks Produk'),
              ),
              const PopupMenuItem(
                value: 'report',
                child: Text('Laporkan Pengguna'),
              ),
              PopupMenuItem(
                value: 'archive',
                child: Text(
                  detail?.isArchivedByBuyer == true
                      ? 'Batalkan Arsip'
                      : 'Arsipkan Percakapan',
                ),
              ),
              const PopupMenuItem(
                value: 'refresh',
                child: Text('Muat Ulang'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (detail != null &&
              (detail.isDirectSession ||
                  detail.productContexts.isNotEmpty ||
                  !detail.isResolved))
            _BuyerSessionSubHeader(
              detail: detail,
              isMutating: _isMutatingSession,
              onRemoveProduct: _removeProductContext,
              onManageProducts:
                  detail.isResolved ? null : _openProductContextManager,
              onRatingTap: _openRatingDialog,
              onSwitchToAiTap: _handleSwitchToAi,
            ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _buildMessagesBody(detail),
              ),
            ),
          ),
          if (detail?.isResolved ?? false)
            Container(
              width: double.infinity,
              color: ChatPalette.appBarSage,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: SafeArea(
                top: false,
                child: Text(
                  'Percakapan ini telah selesai.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.prompt(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else
            ChatComposerBar(
              controller: _messageController,
              isSending: _isSending,
              onAttachmentTap:
                  detail == null ? null : _openProductContextManager,
              onSendTap: _handleSend,
            ),
        ],
      ),
    );
  }

  Widget _buildMessagesBody(ChatSessionDetail? detail) {
    if (_isLoading && detail == null) {
      return const Center(
        child: CircularProgressIndicator(color: ChatPalette.darkSage),
      );
    }

    if (_errorMessage != null && detail == null) {
      return ChatStateMessage(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat percakapan',
        description: _errorMessage!,
        actionLabel: 'Coba Lagi',
        onAction: () => _loadSession(),
      );
    }

    final messages = detail?.messages ?? const [];
    if (messages.isEmpty) {
      return RefreshIndicator(
        color: ChatPalette.darkSage,
        onRefresh: () => _loadSession(),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: const ChatStateMessage(
                icon: Icons.forum_outlined,
                title: 'Belum ada pesan',
                description:
                    'Kirim pertanyaan pertama Anda kepada asisten toko atau penjual.',
              ),
            ),
          ),
        ),
      );
    }

    int lastAiIndex = -1;
    if (detail?.isAiSession == true && !(detail?.isResolved ?? false)) {
      for (var i = messages.length - 1; i >= 0; i--) {
        if (messages[i].isAi) {
          lastAiIndex = i;
          break;
        }
      }
    }

    return RefreshIndicator(
      color: ChatPalette.darkSage,
      onRefresh: () => _loadSession(),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        itemCount: messages.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final msg = messages[index];
          final showDate = index == 0 ||
              !ChatDateFormatter.isSameLocalDay(
                messages[index - 1].createdAt,
                msg.createdAt,
              );
          final senderLabel = msg.isAi
              ? (widget.initialBotName ??
                    detail?.seller.botName ??
                    'Asisten AI')
              : detail?.seller.displayName;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showDate) ...[
                Center(
                  child: ChatDatePill(
                    label: ChatDateFormatter.formatDateLabel(msg.createdAt),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              ChatMessageBubble(
                message: msg,
                isOwnMessage: msg.isBuyer,
                senderDisplayName: senderLabel,
                showContactSellerButton: index == lastAiIndex,
                onContactSellerTap:
                    _isMutatingSession ? null : _handleEscalateToSeller,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BuyerSessionSubHeader extends StatelessWidget {
  const _BuyerSessionSubHeader({
    required this.detail,
    required this.isMutating,
    required this.onRemoveProduct,
    required this.onManageProducts,
    required this.onRatingTap,
    required this.onSwitchToAiTap,
  });

  final ChatSessionDetail detail;
  final bool isMutating;
  final ValueChanged<String> onRemoveProduct;
  final VoidCallback? onManageProducts;
  final VoidCallback onRatingTap;
  final VoidCallback onSwitchToAiTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (detail.productContexts.isNotEmpty || onManageProducts != null)
          ProductContextStrip(
            contexts: detail.productContexts,
            onRemove: detail.isResolved ? null : onRemoveProduct,
            onManageTap: onManageProducts,
          ),
        if (detail.isDirectSession)
          Container(
            width: double.infinity,
            color: ChatPalette.darkSage.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  avatar: const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: ChatPalette.forestText,
                  ),
                  backgroundColor: ChatPalette.oliveAccent,
                  label: Text(
                    detail.rating != null
                        ? 'Rating: ★${detail.rating!.rating}'
                        : 'Beri Rating',
                    style: GoogleFonts.prompt(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ChatPalette.forestText,
                    ),
                  ),
                  onPressed: onRatingTap,
                ),
                if (!detail.isResolved)
                  OutlinedButton.icon(
                    onPressed: isMutating ? null : onSwitchToAiTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ChatPalette.darkSage,
                      side: const BorderSide(color: ChatPalette.darkSage),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(40, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.smart_toy_outlined, size: 15),
                    label: Text(
                      'Beralih ke AI',
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
