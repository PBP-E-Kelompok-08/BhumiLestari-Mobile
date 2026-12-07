import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';

/// Avatar lingkaran abu-abu khas desain BhumiLestari.
class ChatAvatarCircle extends StatelessWidget {
  const ChatAvatarCircle({
    super.key,
    required this.radius,
    this.initial,
  });

  final double radius;
  final String? initial;

  @override
  Widget build(BuildContext context) {
    final cleanInitial = initial?.trim();
    return CircleAvatar(
      radius: radius,
      backgroundColor: ChatPalette.avatarBackground,
      child: (cleanInitial != null && cleanInitial.isNotEmpty)
          ? Text(
              cleanInitial[0].toUpperCase(),
              style: GoogleFonts.changa(
                fontSize: radius * 0.95,
                fontWeight: FontWeight.w700,
                color: ChatPalette.darkSage,
              ),
            )
          : Icon(
              Icons.person,
              color: ChatPalette.avatarIcon,
              size: radius * 1.25,
            ),
    );
  }
}

/// Baris daftar percakapan atau channel dengan garis pemisah `#4D665D` sesuai Figma.
class ChatConversationListTile extends StatelessWidget {
  const ChatConversationListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.showTopBorder,
    required this.onTap,
    this.unreadCount = 0,
    this.isArchived = false,
    this.badgeText,
    this.onToggleArchive,
  });

  final String title;
  final String subtitle;
  final bool showTopBorder;
  final VoidCallback onTap;
  final int unreadCount;
  final bool isArchived;
  final String? badgeText;
  final VoidCallback? onToggleArchive;

  @override
  Widget build(BuildContext context) {
    final isUnread = unreadCount > 0;

    return InkWell(
      onTap: onTap,
      onLongPress: onToggleArchive,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            top: showTopBorder
                ? const BorderSide(color: ChatPalette.darkSage, width: 1)
                : BorderSide.none,
            bottom: const BorderSide(color: ChatPalette.darkSage, width: 1),
          ),
        ),
        child: Row(
          children: [
            const ChatAvatarCircle(radius: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.prompt(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: ChatPalette.darkSage,
                          ),
                        ),
                      ),
                      if (badgeText != null && badgeText!.trim().isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: ChatPalette.oliveAccent.withValues(
                              alpha: 0.45,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badgeText!,
                            style: GoogleFonts.prompt(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: ChatPalette.forestText,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.prompt(
                      fontSize: 12.5,
                      fontWeight: isUnread ? FontWeight.w700 : FontWeight.w400,
                      color: ChatPalette.darkSage,
                    ),
                  ),
                ],
              ),
            ),
            if (isUnread) ...[
              const SizedBox(width: 10),
              CircleAvatar(
                radius: 12,
                backgroundColor: ChatPalette.oliveAccent,
                child: Text(
                  '$unreadCount',
                  style: GoogleFonts.prompt(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ChatPalette.forestText,
                  ),
                ),
              ),
            ] else if (isArchived) ...[
              const SizedBox(width: 10),
              const Icon(
                Icons.inventory_2_outlined,
                size: 20,
                color: ChatPalette.darkSage,
              ),
            ],
            if (onToggleArchive != null)
              IconButton(
                tooltip: isArchived ? 'Keluarkan dari arsip' : 'Arsipkan',
                onPressed: onToggleArchive,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                icon: Icon(
                  isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  size: 19,
                  color: ChatPalette.darkSage,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
