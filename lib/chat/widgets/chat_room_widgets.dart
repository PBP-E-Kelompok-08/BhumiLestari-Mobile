import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/models/chat_message.dart';
import 'package:bhumilestari_mobile/chat/models/chat_product_context.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_list_tile.dart';

/// Utilitas pemformatan tanggal dan waktu pesan ruang chat.
abstract final class ChatDateFormatter {
  static bool isSameLocalDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  static String formatDateLabel(DateTime? timestamp, {DateTime? now}) {
    if (timestamp == null) return 'Hari Ini';
    final local = timestamp.toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Hari Ini';
    if (diffDays == 1) return 'Kemarin';
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    return '$dd/$mm/${local.year}';
  }

  static String formatTime(DateTime? timestamp) {
    if (timestamp == null) return '';
    final local = timestamp.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

/// AppBar ruang chat / channel berwarna `#617970` sesuai desain Figma.
class ChatRoomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ChatRoomAppBar({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
    this.bottom,
    this.avatarUrl,
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;
  final String? avatarUrl;

  @override
  Size get preferredSize =>
      Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: ChatPalette.appBarSage,
      foregroundColor: Colors.white,
      elevation: 0,
      titleSpacing: 0,
      leading: IconButton(
        tooltip: 'Kembali',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: ChatPalette.creamText,
          size: 20,
        ),
      ),
      title: Row(
        children: [
          ChatAvatarCircle(radius: 19, imageUrl: avatarUrl),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.changa(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.prompt(
                    fontSize: 12,
                    color: ChatPalette.creamText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
      bottom: bottom,
    );
  }
}

/// Pil pemisah tanggal obrolan (`Hari Ini`, `Kemarin`, `dd/MM/yyyy`).
class ChatDatePill extends StatelessWidget {
  const ChatDatePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: ChatPalette.avatarBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: GoogleFonts.prompt(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: ChatPalette.forestText,
        ),
      ),
    );
  }
}

/// Strip konteks produk yang sedang dibahas di bawah header chat room.
class ProductContextStrip extends StatelessWidget {
  const ProductContextStrip({
    super.key,
    required this.contexts,
    this.onRemove,
    this.onManageTap,
  });

  final List<ChatProductContext> contexts;
  final ValueChanged<String>? onRemove;
  final VoidCallback? onManageTap;

  @override
  Widget build(BuildContext context) {
    if (contexts.isEmpty && onManageTap == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      color: ChatPalette.darkSage.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 16,
              color: ChatPalette.darkSage,
            ),
            const SizedBox(width: 8),
            if (contexts.isEmpty)
              Text(
                'Belum ada konteks produk',
                style: GoogleFonts.prompt(
                  fontSize: 12,
                  color: ChatPalette.darkSage,
                ),
              )
            else
              ...contexts.map(
                (ctx) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: ChatPalette.darkSage.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ctx.displayLabel,
                          style: GoogleFonts.prompt(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: ChatPalette.forestText,
                          ),
                        ),
                        if (onRemove != null) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => onRemove!(ctx.productId),
                            borderRadius: BorderRadius.circular(10),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: ChatPalette.darkSage,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (onManageTap != null)
              InkWell(
                onTap: onManageTap,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: ChatPalette.oliveAccent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.add,
                        size: 14,
                        color: ChatPalette.forestText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Produk',
                        style: GoogleFonts.prompt(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ChatPalette.forestText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gelembung pesan obrolan (mendukung Buyer, AI, Seller, System, & CTA handover/report).
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isOwnMessage,
    this.senderDisplayName,
    this.showContactSellerButton = false,
    this.onContactSellerTap,
    this.showReportBuyerButton = false,
    this.onReportBuyerTap,
  });

  final ChatMessage message;
  final bool isOwnMessage;
  final String? senderDisplayName;
  final bool showContactSellerButton;
  final VoidCallback? onContactSellerTap;
  final bool showReportBuyerButton;
  final VoidCallback? onReportBuyerTap;

  @override
  Widget build(BuildContext context) {
    if (message.isSystem) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: ChatPalette.avatarBackground.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            message.content,
            textAlign: TextAlign.center,
            style: GoogleFonts.prompt(
              fontSize: 11.5,
              color: ChatPalette.forestText,
            ),
          ),
        ),
      );
    }

    final maxBubbleWidth = MediaQuery.sizeOf(context).width * 0.75;
    final headerLabel = (senderDisplayName?.trim().isNotEmpty ?? false)
        ? senderDisplayName!.trim()
        : message.senderName.trim();
    final timeStr = ChatDateFormatter.formatTime(message.createdAt);

    return Align(
      alignment: isOwnMessage ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth.clamp(220, 440)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: isOwnMessage
                ? ChatPalette.darkSage
                : ChatPalette.bubbleSurface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isOwnMessage && headerLabel.isNotEmpty) ...[
                Text(
                  headerLabel,
                  style: GoogleFonts.prompt(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ChatPalette.bubbleBodyText,
                  ),
                ),
                const SizedBox(height: 5),
              ],
              if (message.isInheritedFromAi) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isOwnMessage
                        ? Colors.white.withValues(alpha: 0.16)
                        : ChatPalette.oliveAccent.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Riwayat AI',
                    style: GoogleFonts.prompt(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isOwnMessage
                          ? ChatPalette.creamText
                          : ChatPalette.darkSage,
                    ),
                  ),
                ),
              ],
              Text(
                message.content,
                style: GoogleFonts.prompt(
                  fontSize: 13,
                  height: 1.45,
                  color: isOwnMessage ? Colors.white : ChatPalette.forestText,
                ),
              ),
              if (timeStr.isNotEmpty) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    timeStr,
                    style: GoogleFonts.prompt(
                      fontSize: 10,
                      color: isOwnMessage
                          ? ChatPalette.creamText.withValues(alpha: 0.85)
                          : ChatPalette.avatarIcon,
                    ),
                  ),
                ),
              ],
              if (!isOwnMessage && showContactSellerButton) ...[
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: onContactSellerTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: ChatPalette.oliveAccent,
                    foregroundColor: ChatPalette.forestText,
                    minimumSize: const Size(44, 36),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    'Hubungi Penjual',
                    style: GoogleFonts.prompt(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              if (!isOwnMessage && showReportBuyerButton) ...[
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: onReportBuyerTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: ChatPalette.reportBuyerOrange,
                    foregroundColor: ChatPalette.forestText,
                    minimumSize: const Size(44, 36),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    'Laporkan Pembeli',
                    style: GoogleFonts.prompt(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Gelembung pengumuman saluran siaran (read-only bagi pembeli, kanan untuk pemilik toko).
class BroadcastMessageBubble extends StatelessWidget {
  const BroadcastMessageBubble({
    super.key,
    required this.message,
    required this.isOwner,
    this.channelName,
  });

  final BroadcastMessage message;
  final bool isOwner;
  final String? channelName;

  @override
  Widget build(BuildContext context) {
    final maxBubbleWidth = MediaQuery.sizeOf(context).width * 0.75;
    final timeStr = ChatDateFormatter.formatTime(message.createdAt);

    return Align(
      alignment: isOwner ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth.clamp(220, 440)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: isOwner ? ChatPalette.darkSage : ChatPalette.bubbleSurface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isOwner && (channelName?.trim().isNotEmpty ?? false)) ...[
                Text(
                  channelName!.trim(),
                  style: GoogleFonts.prompt(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ChatPalette.bubbleBodyText,
                  ),
                ),
                const SizedBox(height: 5),
              ],
              Text(
                message.content,
                style: GoogleFonts.prompt(
                  fontSize: 13,
                  height: 1.45,
                  color: isOwner ? Colors.white : ChatPalette.forestText,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isOwner) ...[
                    Icon(
                      Icons.visibility_outlined,
                      size: 13,
                      color: ChatPalette.creamText.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${message.viewedCount} dilihat',
                      style: GoogleFonts.prompt(
                        fontSize: 10.5,
                        color: ChatPalette.creamText.withValues(alpha: 0.9),
                      ),
                    ),
                    if (timeStr.isNotEmpty) const SizedBox(width: 10),
                  ],
                  if (timeStr.isNotEmpty)
                    Text(
                      timeStr,
                      style: GoogleFonts.prompt(
                        fontSize: 10.5,
                        color: isOwner
                            ? ChatPalette.creamText.withValues(alpha: 0.9)
                            : ChatPalette.avatarIcon,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bar input pesan di bagian bawah ruang chat.
class ChatComposerBar extends StatelessWidget {
  const ChatComposerBar({
    super.key,
    required this.controller,
    required this.onSendTap,
    this.onAttachmentTap,
    this.isSending = false,
    this.hintText = 'Ketik pesan Anda...',
  });

  final TextEditingController controller;
  final VoidCallback onSendTap;
  final VoidCallback? onAttachmentTap;
  final bool isSending;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: ChatPalette.appBarSage,
      padding: EdgeInsets.fromLTRB(
        onAttachmentTap != null ? 8 : 14,
        10,
        14,
        10,
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Row(
              children: [
                if (onAttachmentTap != null)
                  IconButton(
                    tooltip: 'Kelola konteks produk',
                    onPressed: isSending ? null : onAttachmentTap,
                    icon: const Icon(
                      Icons.add,
                      color: ChatPalette.oliveAccent,
                      size: 28,
                    ),
                  ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: ChatPalette.bubbleSurface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.only(left: 16, right: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controller,
                            enabled: !isSending,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) {
                              if (!isSending) onSendTap();
                            },
                            style: GoogleFonts.prompt(
                              fontSize: 13.5,
                              color: ChatPalette.forestText,
                            ),
                            decoration: InputDecoration(
                              hintText: hintText,
                              hintStyle: GoogleFonts.prompt(
                                fontSize: 13.5,
                                color: ChatPalette.avatarIcon,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Kirim pesan',
                          onPressed: isSending ? null : onSendTap,
                          constraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 40,
                          ),
                          padding: EdgeInsets.zero,
                          icon: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: ChatPalette.oliveAccent,
                              shape: BoxShape.circle,
                            ),
                            child: isSending
                                ? const Padding(
                                    padding: EdgeInsets.all(7),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.send_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
