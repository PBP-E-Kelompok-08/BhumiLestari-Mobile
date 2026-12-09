import 'package:bhumilestari_mobile/chat/widgets/channel_logo.dart';
import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_channel_room_page.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_chat_list_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_list_tile.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_mode_dialog.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_sheets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Halaman daftar saluran siaran toko favorit pembeli (`Semua` dan `Diarsipkan`).
class BuyerChannelListPage extends StatefulWidget {
  const BuyerChannelListPage({
    super.key,
    this.buyerName,
    this.chatService,
    this.pollingInterval = const Duration(seconds: 5),
  });

  final String? buyerName;
  final ChatService? chatService;
  final Duration? pollingInterval;

  @override
  State<BuyerChannelListPage> createState() => _BuyerChannelListPageState();
}

class _BuyerChannelListPageState extends State<BuyerChannelListPage> {
  static const _filterOptions = [
    ChatFilterOption(value: 'semua', label: 'Semua'),
    ChatFilterOption(value: 'diarsipkan', label: 'Diarsipkan'),
  ];

  late final ChatService _chatService;
  String? _resolvedBuyerName;
  String _selectedTab = 'semua';
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;
  List<BroadcastChannel> _channels = const [];

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _resolvedBuyerName = widget.buyerName?.trim();
    _resolveUserName();
    _loadChannels();
  }

  Future<void> _resolveUserName() async {
    if (_resolvedBuyerName != null && _resolvedBuyerName!.isNotEmpty) return;
    try {
      final user = UserSession.user ?? await UserSession.currentUser();
      if (!mounted || user == null) return;
      final name =
          (user['current_name'] ?? user['full_name'] ?? user['username'] ?? '')
              .toString()
              .trim();
      if (name.isNotEmpty) {
        setState(() => _resolvedBuyerName = name);
      }
    } catch (_) {
      // Abaikan jika profil belum tersedia; daftar channel tetap dimuat.
    }
  }

  Future<void> _loadChannels() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await _chatService.getBroadcastChannels(
        tab: _selectedTab,
        search: _searchQuery,
      );
      if (!mounted) return;
      setState(() {
        _channels = result.channels;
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

  Future<void> _openExplore() async {
    await showChannelExploreSheet(context, chatService: _chatService);
    if (mounted) _loadChannels();
  }

  Future<void> _openChannel(BroadcastChannel channel) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuyerChannelRoomPage(
          channelId: channel.id,
          initialChannelName: channel.name,
          initialFollowersCount: channel.followersCount,
          chatService: _chatService,
        ),
      ),
    );
    if (mounted) _loadChannels();
  }

  Future<void> _toggleArchive(BroadcastChannel channel) async {
    try {
      final isArchived = await _chatService.toggleArchiveBroadcastChannel(
        channel.id,
      );
      if (!mounted) return;
      showChatToast(
        context,
        message: isArchived
            ? 'Channel diarsipkan.'
            : 'Channel dikeluarkan dari arsip.',
      );
      await _loadChannels();
    } catch (error) {
      if (!mounted) return;
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFiltered =
        _selectedTab != 'semua' || _searchQuery.trim().isNotEmpty;

    return ChatConversationHubScaffold<String>(
      title: 'Channel Favoritmu',
      searchHint: 'Cari channel Anda di sini',
      filterOptions: _filterOptions,
      selectedFilter: _selectedTab,
      onFilterChanged: (tab) {
        setState(() => _selectedTab = tab);
        _loadChannels();
      },
      onSearchChanged: (query) {
        setState(() => _searchQuery = query);
        _loadChannels();
      },
      onRefresh: _loadChannels,
      role: AppUserRole.buyer,
      profileLabel: _resolvedBuyerName,
      onOpenModeSwitcher: () => showBuyerChatModeDialog(
        context,
        activeSection: ChatMenuSection.channel,
        buyerName: _resolvedBuyerName,
        chatService: _chatService,
        pollingInterval: widget.pollingInterval,
      ),
      headerActionLabel: 'Jelajahi',
      headerActionIcon: Icons.explore_outlined,
      onHeaderAction: _openExplore,
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      isEmpty: _channels.isEmpty,
      emptyIcon: Icons.campaign_outlined,
      emptyTitle: isFiltered
          ? 'Channel tidak ditemukan'
          : 'Belum ada channel favorit',
      emptyDescription: isFiltered
          ? 'Tidak ada channel yang cocok dengan filter atau pencarian Anda.'
          : 'Jelajahi channel toko untuk mendapatkan informasi promo dan pengumuman terbaru.',
      emptyActionLabel: isFiltered ? null : 'Jelajahi Channel',
      onEmptyAction: isFiltered ? null : _openExplore,
      bodyBuilder: (context) => ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _channels.length,
        itemBuilder: (context, index) {
          final channel = _channels[index];
          return ChatConversationListTile(
            title: channel.name,
            avatarUrl: channelLogo(channel),
            subtitle:
                channel.lastMessage?.content ??
                (channel.description.isNotEmpty
                    ? channel.description
                    : 'Belum ada pengumuman'),
            badgeText: channel.isFollowing ? 'Mengikuti' : null,
            isArchived: channel.isArchived,
            showTopBorder: index == 0,
            onTap: () => _openChannel(channel),
            onToggleArchive: () => _toggleArchive(channel),
          );
        },
      ),
    );
  }
}
