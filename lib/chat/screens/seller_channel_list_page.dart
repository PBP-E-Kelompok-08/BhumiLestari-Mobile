import 'package:bhumilestari_mobile/chat/widgets/channel_logo.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_channel_room_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_channel_room_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_chat_list_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_list_tile.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_mode_dialog.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_sheets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Halaman daftar saluran siaran milik penjual & channel toko lain yang diikuti.
class SellerChannelListPage extends StatefulWidget {
  const SellerChannelListPage({
    super.key,
    this.storeName,
    this.profileLabel,
    this.chatService,
    this.pollingInterval = const Duration(seconds: 5),
    this.sellerProductsLoader,
  });

  final String? storeName;
  final String? profileLabel;
  final ChatService? chatService;
  final Duration? pollingInterval;
  final Future<List<Produk>> Function()? sellerProductsLoader;

  @override
  State<SellerChannelListPage> createState() => _SellerChannelListPageState();
}

class _SellerChannelListPageState extends State<SellerChannelListPage> {
  static const _filterOptions = [
    ChatFilterOption(value: 'semua', label: 'Semua'),
    ChatFilterOption(value: 'diarsipkan', label: 'Diarsipkan'),
  ];

  late final ChatService _chatService;
  String? _resolvedProfileLabel;
  String _selectedTab = 'semua';
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;
  BroadcastChannelListResult? _channelResult;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _resolvedProfileLabel = widget.profileLabel?.trim();
    _resolveProfileLabel();
    _loadChannels();
  }

  Future<void> _resolveProfileLabel() async {
    if (_resolvedProfileLabel != null && _resolvedProfileLabel!.isNotEmpty) {
      return;
    }
    try {
      final user = UserSession.user ?? await UserSession.currentUser();
      if (!mounted || user == null) return;
      final label =
          (user['current_name'] ??
                  user['full_name'] ??
                  user['store_name'] ??
                  user['username'] ??
                  '')
              .toString()
              .trim();
      if (label.isNotEmpty) setState(() => _resolvedProfileLabel = label);
    } catch (_) {
      // Abaikan jika profil belum tersedia.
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
        _channelResult = result;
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
        builder: (_) => channel.isOwner
            ? SellerChannelRoomPage(
                channelId: channel.id,
                initialChannelName: channel.name,
                initialFollowersCount: channel.followersCount,
                chatService: _chatService,
              )
            : BuyerChannelRoomPage(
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
    final result = _channelResult;
    final myChannel = result?.myChannel;
    final otherChannels = result?.otherChannels ?? const [];
    final hasAny = myChannel != null || otherChannels.isNotEmpty;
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
      role: AppUserRole.seller,
      profileLabel: _resolvedProfileLabel ?? widget.storeName,
      onOpenModeSwitcher: () => showSellerChatModeDialog(
        context,
        activeSection: ChatMenuSection.channel,
        storeName: widget.storeName,
        profileLabel: _resolvedProfileLabel,
        chatService: _chatService,
        pollingInterval: widget.pollingInterval,
        sellerProductsLoader: widget.sellerProductsLoader,
      ),
      headerActionLabel: 'Jelajahi',
      headerActionIcon: Icons.explore_outlined,
      onHeaderAction: _openExplore,
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      isEmpty: !hasAny,
      emptyIcon: Icons.campaign_outlined,
      emptyTitle: isFiltered
          ? 'Channel tidak ditemukan'
          : 'Belum ada channel tersedia',
      emptyDescription: isFiltered
          ? 'Tidak ada channel yang cocok dengan filter atau pencarian Anda.'
          : 'Saluran siaran toko Anda akan tampil di sini.',
      bodyBuilder: (context) {
        final rows = <Widget>[];
        if (myChannel != null) {
          rows.add(
            ChatConversationListTile(
              title: myChannel.name,
              avatarUrl: channelLogo(myChannel),
              subtitle:
                  myChannel.lastMessage?.content ??
                  (myChannel.description.isNotEmpty
                      ? myChannel.description
                      : 'Belum ada siaran terkirim'),
              badgeText: 'Channel Toko',
              isArchived: myChannel.isArchived,
              showTopBorder: true,
              onTap: () => _openChannel(myChannel),
              onToggleArchive: () => _toggleArchive(myChannel),
            ),
          );
        }
        if (otherChannels.isNotEmpty) {
          rows.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Text(
                'Channel yang Diikuti',
                style: GoogleFonts.changa(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.darkSage,
                ),
              ),
            ),
          );
          for (var i = 0; i < otherChannels.length; i++) {
            final channel = otherChannels[i];
            rows.add(
              ChatConversationListTile(
                title: channel.name,
                avatarUrl: channelLogo(channel),
                subtitle:
                    channel.lastMessage?.content ??
                    (channel.description.isNotEmpty
                        ? channel.description
                        : 'Belum ada pengumuman'),
                badgeText: channel.isFollowing ? 'Mengikuti' : null,
                isArchived: channel.isArchived,
                showTopBorder: i == 0,
                onTap: () => _openChannel(channel),
                onToggleArchive: () => _toggleArchive(channel),
              ),
            );
          }
        }
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: rows,
        );
      },
    );
  }
}
