import 'package:bhumilestari_mobile/chat/widgets/channel_logo.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_room_widgets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Halaman ruang siaran channel pembeli (read-only, tanpa auto-polling demi akurasi viewed_count).
class BuyerChannelRoomPage extends StatefulWidget {
  const BuyerChannelRoomPage({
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
  State<BuyerChannelRoomPage> createState() => _BuyerChannelRoomPageState();
}

class _BuyerChannelRoomPageState extends State<BuyerChannelRoomPage> {
  late final ChatService _chatService;
  BroadcastMessagesResult? _result;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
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
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = apiErrorMessage(error);
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleFollow() async {
    final current = _result?.channel;
    if (current == null || current.isOwner || _isMutating) return;
    setState(() => _isMutating = true);
    try {
      final followRes = await _chatService.toggleFollowBroadcastChannel(
        widget.channelId,
      );
      if (!mounted) return;
      setState(() {
        _isMutating = false;
        _result = BroadcastMessagesResult(
          channel: current.copyWith(
            isFollowing: followRes.isFollowing,
            followersCount: followRes.followersCount,
          ),
          messages: _result!.messages,
        );
      });
      showChatToast(context, message: followRes.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _toggleArchive() async {
    final current = _result?.channel;
    if (current == null || _isMutating) return;
    setState(() => _isMutating = true);
    try {
      final isArchived = await _chatService.toggleArchiveBroadcastChannel(
        widget.channelId,
      );
      if (!mounted) return;
      setState(() {
        _isMutating = false;
        _result = BroadcastMessagesResult(
          channel: current.copyWith(isArchived: isArchived),
          messages: _result!.messages,
        );
      });
      showChatToast(
        context,
        message: isArchived
            ? 'Channel diarsipkan.'
            : 'Channel dikeluarkan dari arsip.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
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
          if (channel != null && !channel.isOwner)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: FilledButton(
                onPressed: _isMutating ? null : _toggleFollow,
                style: FilledButton.styleFrom(
                  backgroundColor: channel.isFollowing
                      ? ChatPalette.darkSage
                      : ChatPalette.oliveAccent,
                  foregroundColor: channel.isFollowing
                      ? Colors.white
                      : ChatPalette.forestText,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  channel.isFollowing ? 'Mengikuti' : 'Ikuti',
                  style: GoogleFonts.prompt(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          PopupMenuButton<String>(
            tooltip: 'Opsi channel',
            icon: const Icon(
              Icons.more_vert,
              color: ChatPalette.appBarIconDark,
            ),
            onSelected: (value) {
              if (value == 'archive') {
                _toggleArchive();
              } else if (value == 'refresh') {
                _loadMessages();
              }
            },
            itemBuilder: (context) => [
              if (channel != null)
                PopupMenuItem(
                  value: 'archive',
                  child: Text(
                    channel.isArchived ? 'Batalkan Arsip' : 'Arsipkan Channel',
                  ),
                ),
              const PopupMenuItem(value: 'refresh', child: Text('Muat Ulang')),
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
                child: _buildBody(title),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: ChatPalette.appBarSage,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: SafeArea(
              top: false,
              child: Text(
                'Anda tidak punya akses untuk mengirim pesan pada channel ini',
                textAlign: TextAlign.center,
                style: GoogleFonts.prompt(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(String channelTitle) {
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
                title: 'Belum ada pengumuman',
                description: 'Pesan atau pengumuman dari pemilik channel akan tampil di sini.',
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
              BroadcastMessageBubble(
                message: msg,
                isOwner: false,
                channelName: channelTitle,
              ),
            ],
          );
        },
      ),
    );
  }
}
