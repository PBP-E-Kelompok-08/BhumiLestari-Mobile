import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bhumilestari_mobile/chat/screens/buyer_chat_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_chat_list_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

/// Mengubah payload profil `UserSession` menjadi enum [AppUserRole].
AppUserRole resolveChatUserRole(Map<String, dynamic>? user) {
  if (user == null || user.isEmpty) return AppUserRole.guest;
  final rawRole = user['role']?.toString().trim().toLowerCase() ?? '';
  if (rawRole == 'seller') return AppUserRole.seller;
  if (rawRole == 'admin' ||
      user['is_staff'] == true ||
      user['is_superuser'] == true) {
    return AppUserRole.admin;
  }
  if (rawRole == 'buyer') return AppUserRole.buyer;
  return AppUserRole.guest;
}

/// Titik masuk `/chat` yang menyesuaikan tampilan berdasarkan role pengguna.
class ChatEntryPage extends StatefulWidget {
  const ChatEntryPage({
    super.key,
    this.chatService,
    this.pollingInterval = const Duration(seconds: 5),
    this.userLoader,
  });

  final ChatService? chatService;
  final Duration? pollingInterval;
  final Future<Map<String, dynamic>?> Function()? userLoader;

  @override
  State<ChatEntryPage> createState() => _ChatEntryPageState();
}

class _ChatEntryPageState extends State<ChatEntryPage> {
  bool _isLoading = true;
  Map<String, dynamic>? _user;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    if (widget.userLoader == null && UserSession.user != null) {
      if (!mounted) return;
      setState(() {
        _user = UserSession.user;
        _isLoading = false;
      });
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    Map<String, dynamic>? loadedUser;
    try {
      loadedUser = await (widget.userLoader?.call() ?? UserSession.currentUser());
    } catch (_) {
      loadedUser = null;
    }

    if (!mounted) return;
    setState(() {
      _user = loadedUser;
      _isLoading = false;
    });
  }

  String? _readText(List<String> keys) {
    final user = _user;
    if (user == null) return null;
    for (final key in keys) {
      final value = user[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: ChatPalette.canvas,
        body: const SafeArea(
          child: Center(
            child: CircularProgressIndicator(color: ChatPalette.darkSage),
          ),
        ),
        bottomNavigationBar: const AppBottomNavigationBar(
          role: AppUserRole.guest,
          currentRoute: AppRouteNames.chat,
        ),
      );
    }

    switch (resolveChatUserRole(_user)) {
      case AppUserRole.guest:
        return ChatGuestView(onOpenedLogin: _loadUser);
      case AppUserRole.buyer:
        return BuyerChatListPage(
          buyerName: _readText(const [
            'current_name',
            'full_name',
            'username',
            'email',
          ]),
          chatService: widget.chatService,
          pollingInterval: widget.pollingInterval,
        );
      case AppUserRole.seller:
        return SellerChatListPage(
          storeName: _readText(const [
            'store_name',
            'current_name',
            'full_name',
            'username',
            'email',
          ]),
          profileLabel: _readText(const [
            'current_name',
            'full_name',
            'username',
            'store_name',
          ]),
          chatService: widget.chatService,
          pollingInterval: widget.pollingInterval,
        );
      case AppUserRole.admin:
        return ChatAdminRestrictedView(
          profileLabel: _readText(const [
            'current_name',
            'full_name',
            'username',
            'email',
          ]),
        );
    }
  }
}

/// Tampilan prompt login ketika pengguna guest mengakses fitur Chat.
class ChatGuestView extends StatelessWidget {
  const ChatGuestView({super.key, this.onOpenedLogin});

  final Future<void> Function()? onOpenedLogin;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatPalette.canvas,
      body: Column(
        children: [
          const _ChatEntryHeader(
            title: 'Chat BhumiLestari',
            subtitle: 'Masuk untuk mulai mengobrol',
          ),
          Expanded(
            child: ChatStateMessage(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Masuk untuk Menggunakan Chat',
              description:
                  'Silakan login sebagai Pembeli atau Penjual untuk mengirim pesan, berinteraksi dengan Bot AI, dan mengikuti Channel Toko.',
              actionLabel: 'Masuk ke Akun',
              onAction: () async {
                await Navigator.of(context).pushNamed(AppRouteNames.login);
                await onOpenedLogin?.call();
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNavigationBar(
        role: AppUserRole.guest,
        currentRoute: AppRouteNames.chat,
      ),
    );
  }
}

/// Tampilan akses terbatas ketika akun Admin membuka route `/chat`.
class ChatAdminRestrictedView extends StatelessWidget {
  const ChatAdminRestrictedView({super.key, this.profileLabel});

  final String? profileLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatPalette.canvas,
      body: Column(
        children: [
          const _ChatEntryHeader(
            title: 'Akses Chat',
            subtitle: 'Khusus akun Pembeli & Penjual',
          ),
          Expanded(
            child: ChatStateMessage(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Fitur Chat Khusus Pembeli & Penjual',
              description:
                  'Akun Admin tidak memiliki kotak masuk percakapan langsung. Gunakan menu Verifikasi atau Moderasi melalui navigasi di bawah.',
              actionLabel: 'Kembali ke Beranda',
              onAction: () {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRouteNames.home,
                  (route) => false,
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        role: AppUserRole.admin,
        currentRoute: AppRouteNames.chat,
        profileLabel: profileLabel,
      ),
    );
  }
}

class _ChatEntryHeader extends StatelessWidget {
  const _ChatEntryHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 18,
        left: 20,
        right: 20,
        bottom: 14,
      ),
      decoration: BoxDecoration(
        color: ChatPalette.canvas,
        border: Border(
          bottom: BorderSide(
            color: ChatPalette.darkSage.withValues(alpha: 0.14),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.changa(
              fontSize: 21,
              fontWeight: FontWeight.w600,
              color: ChatPalette.forestText,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.prompt(
              fontSize: 13,
              color: ChatPalette.darkSage,
            ),
          ),
        ],
      ),
    );
  }
}
