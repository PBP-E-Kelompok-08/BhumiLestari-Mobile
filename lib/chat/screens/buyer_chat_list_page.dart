import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/chat/models/chat_session.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_channel_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_chat_room_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_list_tile.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_mode_dialog.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_sheets.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Menampilkan pop-up switcher mode Chat Pembeli (`Chat Biasa` / `Channel`).
Future<void> showBuyerChatModeDialog(
  BuildContext context, {
  ChatMenuSection activeSection = ChatMenuSection.regularChat,
  String? buyerName,
  ChatService? chatService,
  Duration? pollingInterval = const Duration(seconds: 5),
}) {
  final navigator = Navigator.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => ChatModeDialog(
      role: AppUserRole.buyer,
      activeSection: activeSection,
      onSelectRegularChat: () {
        Navigator.of(dialogContext).pop();
        if (activeSection == ChatMenuSection.regularChat) return;
        navigator.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => BuyerChatListPage(
              buyerName: buyerName,
              chatService: chatService,
              pollingInterval: pollingInterval,
            ),
          ),
        );
      },
      onSelectChannel: () {
        Navigator.of(dialogContext).pop();
        if (activeSection == ChatMenuSection.channel) return;
        navigator.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => BuyerChannelListPage(
              buyerName: buyerName,
              chatService: chatService,
              pollingInterval: pollingInterval,
            ),
          ),
        );
      },
    ),
  );
}

/// Halaman daftar percakapan pembeli terhubung ke `GET /api/v1/chat/buyer/sessions/`.
class BuyerChatListPage extends StatefulWidget {
  const BuyerChatListPage({
    super.key,
    this.buyerName,
    this.chatService,
    this.pollingInterval = const Duration(seconds: 5),
    this.productCatalogLoader,
  });

  final String? buyerName;
  final ChatService? chatService;
  final Duration? pollingInterval;
  final Future<List<Produk>> Function(String keyword)? productCatalogLoader;

  @override
  State<BuyerChatListPage> createState() => _BuyerChatListPageState();
}

class _BuyerChatListPageState extends State<BuyerChatListPage> {
  static const _filterOptions = [
    ChatFilterOption(value: 'semua', label: 'Semua'),
    ChatFilterOption(value: 'belum_dibaca', label: 'Belum dibaca'),
    ChatFilterOption(value: 'diarsipkan', label: 'Diarsipkan'),
  ];

  late final ChatService _chatService;
  String? _resolvedBuyerName;
  String _selectedTab = 'semua';
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;
  List<ChatSessionSummary> _sessions = const [];

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _resolvedBuyerName = widget.buyerName?.trim();
    _resolveUserName();
    _loadSessions();
  }

  Future<void> _resolveUserName() async {
    if (_resolvedBuyerName != null && _resolvedBuyerName!.isNotEmpty) return;
    try {
      final user = UserSession.user ?? await UserSession.currentUser();
      if (!mounted || user == null) return;
      final name = (user['current_name'] ??
              user['full_name'] ??
              user['username'] ??
              '')
          .toString()
          .trim();
      if (name.isNotEmpty) {
        setState(() => _resolvedBuyerName = name);
      }
    } catch (_) {
      // Abaikan jika profil belum tersedia; daftar sesi tetap dimuat.
    }
  }

  Future<void> _loadSessions() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await _chatService.getBuyerSessions(
        tab: _selectedTab,
        search: _searchQuery,
      );
      if (!mounted) return;
      setState(() {
        _sessions = results;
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

  Future<void> _openNewChat() async {
    final initResult = await showSellerSearchSheet(
      context,
      chatService: _chatService,
    );
    if (!mounted || initResult == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuyerChatRoomPage(
          sessionId: initResult.sessionId,
          initialStoreName: initResult.seller.displayName,
          initialBotName: initResult.seller.botName,
          chatService: _chatService,
          pollingInterval: widget.pollingInterval,
          productCatalogLoader: widget.productCatalogLoader,
        ),
      ),
    );
    if (mounted) _loadSessions();
  }

  Future<void> _openSession(ChatSessionSummary session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuyerChatRoomPage(
          sessionId: session.id,
          initialStoreName: session.seller?.displayName,
          initialBotName: session.seller?.botName,
          chatService: _chatService,
          pollingInterval: widget.pollingInterval,
          productCatalogLoader: widget.productCatalogLoader,
        ),
      ),
    );
    if (mounted) _loadSessions();
  }

  Future<void> _toggleArchive(ChatSessionSummary session) async {
    try {
      final isArchived = await _chatService.toggleArchiveSession(session.id);
      if (!mounted) return;
      showChatToast(
        context,
        message: isArchived
            ? 'Percakapan diarsipkan.'
            : 'Percakapan dikeluarkan dari arsip.',
      );
      await _loadSessions();
    } catch (error) {
      if (!mounted) return;
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleanName = _resolvedBuyerName;
    final greeting = (cleanName != null && cleanName.isNotEmpty)
        ? 'Selamat datang, $cleanName!'
        : 'Selamat datang!';
    final isFiltered =
        _selectedTab != 'semua' || _searchQuery.trim().isNotEmpty;

    return ChatConversationHubScaffold<String>(
      title: greeting,
      searchHint: 'Cari pesan Anda di sini',
      filterOptions: _filterOptions,
      selectedFilter: _selectedTab,
      onFilterChanged: (tab) {
        setState(() => _selectedTab = tab);
        _loadSessions();
      },
      onSearchChanged: (query) {
        setState(() => _searchQuery = query);
        _loadSessions();
      },
      onRefresh: _loadSessions,
      role: AppUserRole.buyer,
      profileLabel: cleanName,
      onOpenModeSwitcher: () => showBuyerChatModeDialog(
        context,
        activeSection: ChatMenuSection.regularChat,
        buyerName: cleanName,
        chatService: _chatService,
        pollingInterval: widget.pollingInterval,
      ),
      headerActionLabel: 'Chat Baru',
      headerActionIcon: Icons.add_comment_outlined,
      onHeaderAction: _openNewChat,
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      isEmpty: _sessions.isEmpty,
      emptyIcon: Icons.chat_bubble_outline_rounded,
      emptyTitle: isFiltered
          ? 'Percakapan tidak ditemukan'
          : 'Belum ada percakapan',
      emptyDescription: isFiltered
          ? 'Tidak ada percakapan yang cocok dengan filter atau pencarian Anda.'
          : 'Mulai obrolan dengan penjual untuk menanyakan ketersediaan produk.',
      emptyActionLabel: isFiltered ? null : 'Cari Penjual',
      onEmptyAction: isFiltered ? null : _openNewChat,
      bodyBuilder: (context) => ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _sessions.length,
        itemBuilder: (context, index) {
          final session = _sessions[index];
          return ChatConversationListTile(
            title: session.seller?.displayName ?? 'Toko Penjual',
            subtitle: session.lastMessage?.content ?? 'Belum ada pesan',
            badgeText: session.sessionType == 'ai' ? 'AI' : null,
            unreadCount: session.unreadCount,
            isArchived: session.isArchived,
            showTopBorder: index == 0,
            onTap: () => _openSession(session),
            onToggleArchive: () => _toggleArchive(session),
          );
        },
      ),
    );
  }
}
