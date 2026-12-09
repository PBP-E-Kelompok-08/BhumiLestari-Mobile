import 'package:bhumilestari_mobile/chat/widgets/channel_logo.dart';
import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_room_widgets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Halaman ruang siaran channel milik penjual untuk memposting pengumuman baru.
class SellerChannelRoomPage extends StatefulWidget {
  const SellerChannelRoomPage({
    super.key,
    required this.channelId,
    this.initialChannelName,
    this.initialFollowersCount,
    this.chatService,
  });

  final int channelId;
  final String? initialChannelName;
  final int? initialFollowersCount;
  final ChatService? chatService;

  @override
  State<SellerChannelRoomPage> createState() => _SellerChannelRoomPageState();
}

class _SellerChannelRoomPageState extends State<SellerChannelRoomPage> {
  late final ChatService _chatService;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  BroadcastMessagesResult? _result;
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _loadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool scrollToBottom = false}) async {
    if (!mounted) return;
    setState(() {
      _isLoading = _result == null;
      _errorMessage = null;
    });
    try {
      final result = await _chatService.getBroadcastChannelMessages(
        widget.channelId,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _isLoading = false;
      });
      if (scrollToBottom) _scrollToEnd();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = apiErrorMessage(error);
        _isLoading = false;
      });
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
        message: 'Isi pengumuman tidak boleh kosong.',
        isError: true,
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      await _chatService.sendBroadcastMessage(widget.channelId, text);
      if (!mounted) return;
      _messageController.clear();
      setState(() => _isSending = false);
      await _loadMessages(scrollToBottom: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSending = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final channel = _result?.channel;
    final title =
        channel?.name ??
        ((widget.initialChannelName?.trim().isNotEmpty ?? false)
            ? widget.initialChannelName!.trim()
            : 'Channel Toko');
    final followers =
        channel?.followersCount ?? widget.initialFollowersCount ?? 0;

    return Scaffold(
      backgroundColor: ChatPalette.canvas,
      appBar: ChatRoomAppBar(
        avatarUrl: channelLogo(channel),
        title: title,
        subtitle: '$followers followers',
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Opsi channel',
            icon: const Icon(
              Icons.more_vert,
              color: ChatPalette.appBarIconDark,
            ),
            onSelected: (value) {
              if (value == 'refresh') _loadMessages();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'refresh', child: Text('Muat Ulang')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _buildBody(),
              ),
            ),
          ),
          ChatComposerBar(
            controller: _messageController,
            isSending: _isSending,
            hintText: 'Tulis pengumuman untuk pengikut...',
            onSendTap: _handleSend,
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _result == null) {
      return const Center(
        child: CircularProgressIndicator(color: ChatPalette.darkSage),
      );
    }

    if (_errorMessage != null && _result == null) {
      return ChatStateMessage(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat channel',
        description: _errorMessage!,
        actionLabel: 'Coba Lagi',
        onAction: _loadMessages,
      );
    }

    final messages = _result?.messages ?? const [];
    if (messages.isEmpty) {
      return RefreshIndicator(
        color: ChatPalette.darkSage,
        onRefresh: _loadMessages,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: const ChatStateMessage(
                icon: Icons.campaign_outlined,
                title: 'Belum ada siaran',
                description: 'Kirim pengumuman atau promo toko pertama Anda ke para pengikut.',
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: ChatPalette.darkSage,
      onRefresh: _loadMessages,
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
              BroadcastMessageBubble(message: msg, isOwner: true),
            ],
          );
        },
      ),
    );
  }
}
