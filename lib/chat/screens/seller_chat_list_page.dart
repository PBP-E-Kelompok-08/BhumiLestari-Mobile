import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/chat/models/chat_session.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_channel_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_chat_management_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_chat_room_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_list_tile.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_mode_dialog.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Menampilkan pop-up switcher mode Chat Penjual (`Chat Biasa` / `Channel` / `Managemen Chat`).
Future<void> showSellerChatModeDialog(
  BuildContext context, {
  ChatMenuSection activeSection = ChatMenuSection.regularChat,
  String? storeName,
  String? profileLabel,
  ChatService? chatService,
  Duration? pollingInterval = const Duration(seconds: 5),
  Future<List<Produk>> Function()? sellerProductsLoader,
}) {
  final navigator = Navigator.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => ChatModeDialog(
      role: AppUserRole.seller,
      activeSection: activeSection,
      onSelectRegularChat: () {
        Navigator.of(dialogContext).pop();
        if (activeSection == ChatMenuSection.regularChat) return;
        navigator.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => SellerChatListPage(
              storeName: storeName,
              profileLabel: profileLabel,
              chatService: chatService,
              pollingInterval: pollingInterval,
              sellerProductsLoader: sellerProductsLoader,
            ),
          ),
        );
      },
      onSelectChannel: () {
        Navigator.of(dialogContext).pop();
        if (activeSection == ChatMenuSection.channel) return;
        navigator.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => SellerChannelListPage(
              storeName: storeName,
              profileLabel: profileLabel,
              chatService: chatService,
              pollingInterval: pollingInterval,
              sellerProductsLoader: sellerProductsLoader,
            ),
          ),
        );
      },
      onSelectManagement: () {
        Navigator.of(dialogContext).pop();
        if (activeSection == ChatMenuSection.management) return;
        navigator.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => SellerChatManagementPage(
              storeName: storeName,
              profileLabel: profileLabel,
              chatService: chatService,
              pollingInterval: pollingInterval,
              sellerProductsLoader: sellerProductsLoader,
            ),
          ),
        );
      },
    ),
  );
}

/// Halaman daftar inbox percakapan langsung untuk penjual.
class SellerChatListPage extends StatefulWidget {
  const SellerChatListPage({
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
  State<SellerChatListPage> createState() => _SellerChatListPageState();
}

class _SellerChatListPageState extends State<SellerChatListPage> {
  static const _filterOptions = [
    ChatFilterOption(value: 'semua', label: 'Semua'),
    ChatFilterOption(value: 'belum_dibaca', label: 'Belum dibaca'),
    ChatFilterOption(value: 'belum_dibalas', label: 'Belum dibalas'),
    ChatFilterOption(value: 'diarsipkan', label: 'Diarsipkan'),
  ];

  late final ChatService _chatService;
  String? _resolvedStoreName;
  String? _resolvedProfileLabel;
  String _selectedTab = 'semua';
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;
  List<ChatSessionSummary> _sessions = const [];

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _resolvedStoreName = widget.storeName?.trim();
    _resolvedProfileLabel = widget.profileLabel?.trim();
    _resolveSellerIdentity();
    _loadSessions();
  }

  Future<void> _resolveSellerIdentity() async {
    if (_resolvedStoreName != null && _resolvedStoreName!.isNotEmpty) return;
    try {
      final user = UserSession.user ?? await UserSession.currentUser();
      if (!mounted || user == null) return;
      final store =
          (user['store_name'] ??
                  user['current_name'] ??
                  user['full_name'] ??
                  user['username'] ??
                  '')
              .toString()
              .trim();
      final label =
          (user['current_name'] ??
                  user['full_name'] ??
                  user['store_name'] ??
                  user['username'] ??
                  '')
              .toString()
              .trim();
      setState(() {
        if (store.isNotEmpty) _resolvedStoreName = store;
        if ((_resolvedProfileLabel == null || _resolvedProfileLabel!.isEmpty) &&
            label.isNotEmpty) {
          _resolvedProfileLabel = label;
        }
      });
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
      final results = await _chatService.getSellerSessions(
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

  Future<void> _openSession(ChatSessionSummary session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SellerChatRoomPage(
          sessionId: session.id,
          initialBuyerName: session.buyer?.displayName,
          chatService: _chatService,
          pollingInterval: widget.pollingInterval,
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
    final cleanStore = _resolvedStoreName;
    final greeting = (cleanStore != null && cleanStore.isNotEmpty)
        ? 'Selamat datang, $cleanStore!'
        : 'Selamat datang, Penjual!';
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
      role: AppUserRole.seller,
      profileLabel: _resolvedProfileLabel ?? cleanStore,
      onOpenModeSwitcher: () => showSellerChatModeDialog(
        context,
        activeSection: ChatMenuSection.regularChat,
        storeName: cleanStore,
        profileLabel: _resolvedProfileLabel,
        chatService: _chatService,
        pollingInterval: widget.pollingInterval,
        sellerProductsLoader: widget.sellerProductsLoader,
      ),
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      isEmpty: _sessions.isEmpty,
      emptyIcon: Icons.mark_chat_read_outlined,
      emptyTitle: isFiltered
          ? 'Percakapan tidak ditemukan'
          : 'Belum ada pesan dari pembeli',
      emptyDescription: isFiltered
          ? 'Tidak ada percakapan yang cocok dengan filter atau pencarian Anda.'
          : 'Pesan pembeli yang dialihkan dari asisten AI akan tampil di sini.',
      bodyBuilder: (context) => ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _sessions.length,
        itemBuilder: (context, index) {
          final session = _sessions[index];
          return ChatConversationListTile(
            title: session.buyer?.displayName ?? 'Pembeli',
            subtitle: session.lastMessage?.content ?? 'Belum ada pesan',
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
