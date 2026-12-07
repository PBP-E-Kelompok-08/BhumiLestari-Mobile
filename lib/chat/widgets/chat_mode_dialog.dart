import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';

/// Bagian halaman utama dalam modul Chat sesuai peran pengguna.
enum ChatMenuSection { regularChat, channel, management }

/// Dialog pilihan mode Chat sesuai peran:
/// - Buyer: Chat Biasa, Channel
/// - Seller: Chat Biasa, Channel, Managemen Chat
class ChatModeDialog extends StatelessWidget {
  const ChatModeDialog({
    super.key,
    required this.role,
    required this.onSelectRegularChat,
    required this.onSelectChannel,
    this.onSelectManagement,
    this.activeSection,
  });

  final AppUserRole role;
  final ChatMenuSection? activeSection;
  final VoidCallback onSelectRegularChat;
  final VoidCallback onSelectChannel;
  final VoidCallback? onSelectManagement;

  @override
  Widget build(BuildContext context) {
    final isSeller = role == AppUserRole.seller;

    return Dialog(
      backgroundColor: ChatPalette.canvas,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pilih Menu Chat',
                      style: GoogleFonts.changa(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: ChatPalette.forestText,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close,
                      color: ChatPalette.darkSage,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                isSeller
                    ? 'Kelola obrolan pembeli, saluran siaran toko, atau pengaturan asisten bot.'
                    : 'Buka percakapan dengan penjual atau lihat pengumuman dari channel toko.',
                style: GoogleFonts.prompt(
                  fontSize: 13,
                  color: ChatPalette.darkSage,
                ),
              ),
              const SizedBox(height: 16),
              _ModeChoiceCard(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Chat Biasa',
                subtitle: isSeller
                    ? 'Balas pesan langsung dari pembeli'
                    : 'Percakapan langsung atau bot dengan penjual',
                isActive: activeSection == ChatMenuSection.regularChat,
                onTap: onSelectRegularChat,
              ),
              const SizedBox(height: 12),
              _ModeChoiceCard(
                icon: Icons.campaign_outlined,
                title: 'Channel',
                subtitle: isSeller
                    ? 'Kelola dan kirim pengumuman toko Anda'
                    : 'Informasi dan pengumuman dari toko favorit',
                isActive: activeSection == ChatMenuSection.channel,
                onTap: onSelectChannel,
              ),
              if (isSeller && onSelectManagement != null) ...[
                const SizedBox(height: 12),
                _ModeChoiceCard(
                  icon: Icons.smart_toy_outlined,
                  title: 'Managemen Chat',
                  subtitle: 'Atur sambutan, jam operasional, dan kata kunci bot',
                  isActive: activeSection == ChatMenuSection.management,
                  onTap: onSelectManagement!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeChoiceCard extends StatelessWidget {
  const _ModeChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive ? ChatPalette.oliveAccent : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: ChatPalette.darkSage.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    isActive ? ChatPalette.darkSage : ChatPalette.canvas,
                child: Icon(
                  icon,
                  color: isActive ? Colors.white : ChatPalette.darkSage,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.changa(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: ChatPalette.forestText,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        color: isActive
                            ? ChatPalette.forestText
                            : ChatPalette.darkSage,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: ChatPalette.forestText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
