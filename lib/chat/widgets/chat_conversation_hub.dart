import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

/// Definisi satu chip filter pada halaman daftar chat/channel.
class ChatFilterOption<T> {
  const ChatFilterOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Kerangka bersama untuk daftar Chat & daftar Channel (Pembeli dan Penjual).
class ChatConversationHubScaffold<T> extends StatefulWidget {
  const ChatConversationHubScaffold({
    super.key,
    required this.title,
    required this.searchHint,
    required this.filterOptions,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onRefresh,
    required this.role,
    required this.onOpenModeSwitcher,
    required this.isLoading,
    required this.isEmpty,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyDescription,
    required this.bodyBuilder,
    this.errorMessage,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.headerActionLabel,
    this.headerActionIcon,
    this.onHeaderAction,
    this.profileLabel,
  });

  final String title;
  final String searchHint;
  final List<ChatFilterOption<T>> filterOptions;
  final T selectedFilter;
  final ValueChanged<T> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final Future<void> Function() onRefresh;
  final AppUserRole role;
  final VoidCallback onOpenModeSwitcher;
  final bool isLoading;
  final String? errorMessage;
  final bool isEmpty;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyDescription;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  final String? headerActionLabel;
  final IconData? headerActionIcon;
  final VoidCallback? onHeaderAction;
  final String? profileLabel;
  final Widget Function(BuildContext context) bodyBuilder;

  @override
  State<ChatConversationHubScaffold<T>> createState() =>
      _ChatConversationHubScaffoldState<T>();
}

class _ChatConversationHubScaffoldState<T>
    extends State<ChatConversationHubScaffold<T>> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchInput(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) widget.onSearchChanged(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    widget.onSearchChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatPalette.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.changa(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                            color: ChatPalette.forestText,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (widget.headerActionLabel != null &&
                          widget.onHeaderAction != null) ...[
                        FilledButton.icon(
                          onPressed: widget.onHeaderAction,
                          style: FilledButton.styleFrom(
                            backgroundColor: ChatPalette.darkSage,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(40, 36),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                          ),
                          icon: Icon(
                            widget.headerActionIcon ?? Icons.add,
                            size: 16,
                          ),
                          label: Text(
                            widget.headerActionLabel!,
                            style: GoogleFonts.prompt(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      OutlinedButton.icon(
                        onPressed: widget.onOpenModeSwitcher,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ChatPalette.darkSage,
                          side: const BorderSide(color: ChatPalette.darkSage),
                          minimumSize: const Size(40, 36),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                        label: Text(
                          'Menu',
                          style: GoogleFonts.prompt(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _handleSearchInput,
                    style: GoogleFonts.prompt(
                      fontSize: 14,
                      color: ChatPalette.forestText,
                    ),
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      hintStyle: GoogleFonts.prompt(
                        fontSize: 14,
                        color: ChatPalette.avatarIcon,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Hapus pencarian',
                              onPressed: _clearSearch,
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: ChatPalette.avatarIcon,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                if (widget.filterOptions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: widget.filterOptions
                          .map((option) {
                            final isSelected =
                                widget.selectedFilter == option.value;
                            return ChatFilterChip(
                              label: option.label,
                              isSelected: isSelected,
                              onTap: () => widget.onFilterChanged(option.value),
                            );
                          })
                          .toList(growable: false),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Expanded(child: _buildBody(context)),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        role: widget.role,
        currentRoute: AppRouteNames.chat,
        profileLabel: widget.profileLabel,
        onReselect: widget.onOpenModeSwitcher,
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (widget.isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: ChatPalette.darkSage),
            const SizedBox(height: 12),
            Text(
              'Memuat daftar...',
              style: GoogleFonts.prompt(
                fontSize: 13,
                color: ChatPalette.darkSage,
              ),
            ),
          ],
        ),
      );
    }

    if (widget.errorMessage != null && widget.errorMessage!.trim().isNotEmpty) {
      return RefreshIndicator(
        color: ChatPalette.darkSage,
        onRefresh: widget.onRefresh,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: ChatStateMessage(
                icon: Icons.error_outline_rounded,
                title: 'Gagal memuat data',
                description: widget.errorMessage!,
                actionLabel: 'Coba Lagi',
                onAction: () => widget.onRefresh(),
              ),
            ),
          ),
        ),
      );
    }

    if (widget.isEmpty) {
      return RefreshIndicator(
        color: ChatPalette.darkSage,
        onRefresh: widget.onRefresh,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: ChatStateMessage(
                icon: widget.emptyIcon,
                title: widget.emptyTitle,
                description: widget.emptyDescription,
                actionLabel: widget.emptyActionLabel,
                onAction: widget.onEmptyAction,
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: ChatPalette.darkSage,
      onRefresh: widget.onRefresh,
      child: widget.bodyBuilder(context),
    );
  }
}

/// Chip filter berbentuk pil sesuai desain Figma.
class ChatFilterChip extends StatelessWidget {
  const ChatFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? ChatPalette.oliveAccent : ChatPalette.chipUnselected,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Text(
              label,
              style: GoogleFonts.prompt(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: ChatPalette.forestText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tampilan state kosong atau error yang responsif dan konsisten.
class ChatStateMessage extends StatelessWidget {
  const ChatStateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondaryAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: ChatPalette.darkSage.withValues(alpha: 0.12),
              child: Icon(icon, size: 28, color: ChatPalette.darkSage),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.changa(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: ChatPalette.forestText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: GoogleFonts.prompt(
                fontSize: 13,
                color: ChatPalette.darkSage,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: ChatPalette.oliveAccent,
                      foregroundColor: ChatPalette.forestText,
                      minimumSize: const Size(44, 44),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                    ),
                    child: Text(
                      actionLabel!,
                      style: GoogleFonts.prompt(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (secondaryLabel != null && onSecondaryAction != null)
                    OutlinedButton(
                      onPressed: onSecondaryAction,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ChatPalette.darkSage,
                        side: const BorderSide(color: ChatPalette.darkSage),
                        minimumSize: const Size(44, 44),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        secondaryLabel!,
                        style: GoogleFonts.prompt(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
