import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/chat_session.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_dialogs.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_room_widgets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Halaman ruang obrolan langsung penjual dengan pembeli (dengan auto-polling 5 detik).
class SellerChatRoomPage extends StatefulWidget {
  const SellerChatRoomPage({
    super.key,
    required this.sessionId,
    this.initialBuyerName,
    this.chatService,
    this.pollingInterval = const Duration(seconds: 5),
  });

  final String sessionId;
  final String? initialBuyerName;
  final ChatService? chatService;
  final Duration? pollingInterval;

  @override
  State<SellerChatRoomPage> createState() => _SellerChatRoomPageState();
}

class _SellerChatRoomPageState extends State<SellerChatRoomPage>
    with WidgetsBindingObserver {
  late final ChatService _chatService;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ChatSessionDetail? _detail;
  bool _isLoading = true;
  bool _isPolling = false;
  bool _isSending = false;
  bool _isAppResumed = true;
  String? _errorMessage;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chatService = widget.chatService ?? ChatService();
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
      final detail = await _chatService.getSessionMessages(widget.sessionId);
      if (!mounted) return;

      setState(() {
        _detail = detail;
        _isLoading = false;
        _errorMessage = null;
      });

      if (scrollToBottom || detail.messages.length > previousCount) {
        _scrollToEnd();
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
    if (!mounted || !_isAppResumed || _isPolling || _isSending) return;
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
        message: 'Sesi obrolan sudah selesai.',
        isError: true,
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      await _chatService.sendDirectMessage(widget.sessionId, text);
      if (!mounted) return;
      _messageController.clear();
      setState(() => _isSending = false);
      await _loadSession(silent: true, scrollToBottom: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSending = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _openReportBuyerDialog() async {
    final buyerId = _detail?.buyer.id ?? 0;
    if (buyerId <= 0) {
      showChatToast(
        context,
        message: 'Data pembeli belum tersedia untuk dilaporkan.',
        isError: true,
      );
      return;
    }

    await showChatReportDialog(
      context,
      onSubmit: (reason) async {
        final result = await _chatService.reportUser(
          reportedUserId: buyerId,
          reason: reason,
          sessionId: widget.sessionId,
        );
        if (!mounted) return;
        showChatToast(context, message: result.message);
      },
    );
  }

  Future<void> _toggleArchive() async {
    try {
      final isArchived = await _chatService.toggleArchiveSession(
        widget.sessionId,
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
    final buyerTitle =
        detail?.buyer.displayName ??
        ((widget.initialBuyerName?.trim().isNotEmpty ?? false)
            ? widget.initialBuyerName!.trim()
            : 'Pembeli');
    final subtitle = detail == null
        ? 'Memuat sesi...'
        : (detail.isResolved ? 'Sesi Selesai' : 'Obrolan Langsung');

    return Scaffold(
      backgroundColor: ChatPalette.canvas,
      appBar: ChatRoomAppBar(
        title: buyerTitle,
        subtitle: subtitle,
        actions: [
          IconButton(
            tooltip: 'Laporkan pembeli',
            onPressed: _openReportBuyerDialog,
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
              if (value == 'report') {
                _openReportBuyerDialog();
              } else if (value == 'archive') {
                _toggleArchive();
              } else if (value == 'refresh') {
                _loadSession();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'report',
                child: Text('Laporkan Pembeli'),
              ),
              PopupMenuItem(
                value: 'archive',
                child: Text(
                  detail?.isArchivedBySeller == true
                      ? 'Batalkan Arsip'
                      : 'Arsipkan Percakapan',
                ),
              ),
              const PopupMenuItem(value: 'refresh', child: Text('Muat Ulang')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (detail != null && detail.productContexts.isNotEmpty)
            ProductContextStrip(contexts: detail.productContexts),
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
                description: 'Mulai balas pertanyaan pembeli di sini.',
              ),
            ),
          ),
        ),
      );
    }

    int lastBuyerIndex = -1;
    for (var i = messages.length - 1; i >= 0; i--) {
      if (messages[i].isBuyer) {
        lastBuyerIndex = i;
        break;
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
          final showDate =
              index == 0 ||
              !ChatDateFormatter.isSameLocalDay(
                messages[index - 1].createdAt,
                msg.createdAt,
              );
          final senderLabel = msg.isBuyer
              ? detail?.buyer.displayName
              : (msg.isAi
                    ? detail?.seller.botName
                    : detail?.seller.displayName);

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
                isOwnMessage: msg.isSeller,
                senderDisplayName: senderLabel,
                showReportBuyerButton: index == lastBuyerIndex,
                onReportBuyerTap: _openReportBuyerDialog,
              ),
            ],
          );
        },
      ),
    );
  }
}
