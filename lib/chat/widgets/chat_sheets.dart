import 'package:bhumilestari_mobile/chat/widgets/channel_logo.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/models/chat_product_context.dart';
import 'package:bhumilestari_mobile/chat/models/chat_seller_option.dart';
import 'package:bhumilestari_mobile/chat/models/chat_session.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_list_tile.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/produk/services/product_api.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Membuka bottom sheet pencarian penjual untuk memulai sesi chat AI baru.
Future<AiSessionInitResult?> showSellerSearchSheet(
  BuildContext context, {
  required ChatService chatService,
}) {
  return showModalBottomSheet<AiSessionInitResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ChatPalette.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _SellerSearchSheet(chatService: chatService),
  );
}

class _SellerSearchSheet extends StatefulWidget {
  const _SellerSearchSheet({required this.chatService});

  final ChatService chatService;

  @override
  State<_SellerSearchSheet> createState() => _SellerSearchSheetState();
}

class _SellerSearchSheetState extends State<_SellerSearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  List<ChatSellerOption> _sellers = const [];
  bool _isLoading = true;
  int? _startingSellerId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSellers();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSellers([String? query]) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await widget.chatService.searchSellers(query: query);
      if (!mounted) return;
      setState(() {
        _sellers = results;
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

  Future<void> _startChat(ChatSellerOption seller) async {
    setState(() => _startingSellerId = seller.id);
    try {
      final result = await widget.chatService.startOrGetAiSession(
        sellerId: seller.id,
      );
      if (mounted) Navigator.of(context).pop(result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _startingSellerId = null);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cari Penjual',
                      style: GoogleFonts.changa(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: ChatPalette.forestText,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: ChatPalette.darkSage),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 350),
                    () => _loadSellers(value),
                  );
                },
                style: GoogleFonts.prompt(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Cari nama toko atau email penjual...',
                  hintStyle: GoogleFonts.prompt(
                    fontSize: 13.5,
                    color: ChatPalette.avatarIcon,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: ChatPalette.darkSage,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: ChatPalette.darkSage),
      );
    }
    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.prompt(color: ChatPalette.errorRed),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => _loadSellers(_searchController.text),
              style: FilledButton.styleFrom(
                backgroundColor: ChatPalette.oliveAccent,
                foregroundColor: ChatPalette.forestText,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }
    if (_sellers.isEmpty) {
      return Center(
        child: Text(
          'Toko penjual tidak ditemukan.',
          style: GoogleFonts.prompt(color: ChatPalette.darkSage),
        ),
      );
    }

    return ListView.separated(
      itemCount: _sellers.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, color: ChatPalette.darkSage),
      itemBuilder: (context, index) {
        final seller = _sellers[index];
        final isStarting = _startingSellerId == seller.id;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 4,
          ),
          leading: ChatAvatarCircle(radius: 20, initial: seller.initial),
          title: Text(
            seller.storeName,
            style: GoogleFonts.prompt(
              fontWeight: FontWeight.w700,
              color: ChatPalette.darkSage,
            ),
          ),
          subtitle: Text(
            seller.email,
            style: GoogleFonts.prompt(
              fontSize: 12,
              color: ChatPalette.forestText,
            ),
          ),
          trailing: isStarting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: ChatPalette.darkSage,
                  ),
                )
              : FilledButton(
                  onPressed: _startingSellerId != null
                      ? null
                      : () => _startChat(seller),
                  style: FilledButton.styleFrom(
                    backgroundColor: ChatPalette.oliveAccent,
                    foregroundColor: ChatPalette.forestText,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Chat',
                    style: GoogleFonts.prompt(fontWeight: FontWeight.w600),
                  ),
                ),
          onTap: _startingSellerId != null ? null : () => _startChat(seller),
        );
      },
    );
  }
}

/// Membuka bottom sheet untuk melampirkan / menghapus konteks produk pada sesi.
Future<List<ChatProductContext>?> showProductContextSheet(
  BuildContext context, {
  required String sessionId,
  required List<ChatProductContext> initialContexts,
  required ChatService chatService,
  Future<List<Produk>> Function(String keyword)? loadCatalog,
}) {
  return showModalBottomSheet<List<ChatProductContext>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ChatPalette.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ProductContextSheet(
      sessionId: sessionId,
      initialContexts: initialContexts,
      chatService: chatService,
      loadCatalog: loadCatalog,
    ),
  );
}

class _ProductContextSheet extends StatefulWidget {
  const _ProductContextSheet({
    required this.sessionId,
    required this.initialContexts,
    required this.chatService,
    this.loadCatalog,
  });

  final String sessionId;
  final List<ChatProductContext> initialContexts;
  final ChatService chatService;
  final Future<List<Produk>> Function(String keyword)? loadCatalog;

  @override
  State<_ProductContextSheet> createState() => _ProductContextSheetState();
}

class _ProductContextSheetState extends State<_ProductContextSheet> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  late List<ChatProductContext> _attached;
  List<Produk> _catalog = const [];
  bool _isLoadingCatalog = true;
  bool _isMutating = false;
  String? _catalogError;

  @override
  void initState() {
    super.initState();
    _attached = List<ChatProductContext>.from(widget.initialContexts);
    _fetchCatalog('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCatalog(String keyword) async {
    setState(() {
      _isLoadingCatalog = true;
      _catalogError = null;
    });
    try {
      final loader =
          widget.loadCatalog ??
          ((q) => ProductApi().getProducts(role: 'buyer', keyword: q));
      final products = await loader(keyword.trim());
      if (!mounted) return;
      setState(() {
        _catalog = products;
        _isLoadingCatalog = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _catalogError = apiErrorMessage(error);
        _isLoadingCatalog = false;
      });
    }
  }

  Future<void> _attachProduct(Produk product) async {
    final id = product.id?.trim();
    if (id == null || id.isEmpty) return;

    setState(() => _isMutating = true);
    try {
      final updated = await widget.chatService.addProductContexts(
        widget.sessionId,
        [ChatProductContext(productId: id, productName: product.name)],
      );
      if (!mounted) return;
      setState(() {
        _attached = updated;
        _isMutating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _removeContext([String? productId]) async {
    setState(() => _isMutating = true);
    try {
      final updated = await widget.chatService.deleteProductContext(
        widget.sessionId,
        productId: productId,
      );
      if (!mounted) return;
      setState(() {
        _attached = updated;
        _isMutating = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isMutating = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final attachedIds = _attached.map((c) => c.productId).toSet();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_attached);
      },
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Konteks Produk',
                        style: GoogleFonts.changa(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: ChatPalette.forestText,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(_attached),
                      child: Text(
                        'Selesai',
                        style: GoogleFonts.prompt(
                          fontWeight: FontWeight.w600,
                          color: ChatPalette.darkSage,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_attached.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Terlampir (${_attached.length})',
                        style: GoogleFonts.prompt(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: ChatPalette.darkSage,
                        ),
                      ),
                      TextButton(
                        onPressed: _isMutating ? null : () => _removeContext(),
                        child: Text(
                          'Hapus Semua',
                          style: GoogleFonts.prompt(
                            fontSize: 12,
                            color: ChatPalette.errorRed,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _attached
                        .map(
                          (ctx) => Chip(
                            backgroundColor: Colors.white,
                            label: Text(
                              ctx.displayLabel,
                              style: GoogleFonts.prompt(fontSize: 12),
                            ),
                            onDeleted: _isMutating
                                ? null
                                : () => _removeContext(ctx.productId),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 350),
                      () => _fetchCatalog(value),
                    );
                  },
                  style: GoogleFonts.prompt(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: 'Cari produk untuk dilampirkan...',
                    hintStyle: GoogleFonts.prompt(
                      fontSize: 13.5,
                      color: ChatPalette.avatarIcon,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: ChatPalette.darkSage,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoadingCatalog
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: ChatPalette.darkSage,
                          ),
                        )
                      : _catalogError != null
                      ? Center(
                          child: Text(
                            _catalogError!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.prompt(
                              color: ChatPalette.errorRed,
                            ),
                          ),
                        )
                      : _catalog.isEmpty
                      ? Center(
                          child: Text(
                            'Produk tidak ditemukan.',
                            style: GoogleFonts.prompt(
                              color: ChatPalette.darkSage,
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _catalog.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            color: ChatPalette.darkSage,
                          ),
                          itemBuilder: (context, index) {
                            final product = _catalog[index];
                            final isAttached =
                                product.id != null &&
                                attachedIds.contains(product.id);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              title: Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.prompt(
                                  fontWeight: FontWeight.w600,
                                  color: ChatPalette.forestText,
                                ),
                              ),
                              subtitle:
                                  product.seller?.storeName.isNotEmpty == true
                                  ? Text(
                                      product.seller!.storeName,
                                      style: GoogleFonts.prompt(
                                        fontSize: 12,
                                        color: ChatPalette.darkSage,
                                      ),
                                    )
                                  : null,
                              trailing: FilledButton(
                                onPressed:
                                    (_isMutating ||
                                        isAttached ||
                                        (product.id?.isEmpty ?? true))
                                    ? null
                                    : () => _attachProduct(product),
                                style: FilledButton.styleFrom(
                                  backgroundColor: isAttached
                                      ? ChatPalette.chipUnselected
                                      : ChatPalette.oliveAccent,
                                  foregroundColor: ChatPalette.forestText,
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  isAttached ? 'Terlampir' : 'Lampirkan',
                                  style: GoogleFonts.prompt(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                          },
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

/// Membuka bottom sheet jelajahi & tambah/ikuti channel siaran toko.
Future<void> showChannelExploreSheet(
  BuildContext context, {
  required ChatService chatService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ChatPalette.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ChannelExploreSheet(chatService: chatService),
  );
}

class _ChannelExploreSheet extends StatefulWidget {
  const _ChannelExploreSheet({required this.chatService});

  final ChatService chatService;

  @override
  State<_ChannelExploreSheet> createState() => _ChannelExploreSheetState();
}

class _ChannelExploreSheetState extends State<_ChannelExploreSheet> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  List<BroadcastChannel> _channels = const [];
  bool _isLoading = true;
  int? _busyChannelId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadChannels();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadChannels([String? query]) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await widget.chatService.exploreBroadcastChannels(
        query: query,
      );
      if (!mounted) return;
      setState(() {
        _channels = list;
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

  Future<void> _addChannel(BroadcastChannel channel) async {
    setState(() => _busyChannelId = channel.id);
    try {
      await widget.chatService.addBroadcastChannel(channel.id);
      if (!mounted) return;
      setState(() {
        _busyChannelId = null;
        _channels = _channels
            .map((c) => c.id == channel.id ? c.copyWith(isAdded: true) : c)
            .toList(growable: false);
      });
      showChatToast(
        context,
        message: 'Channel ${channel.name} ditambahkan ke daftar.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyChannelId = null);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _toggleFollow(BroadcastChannel channel) async {
    setState(() => _busyChannelId = channel.id);
    try {
      final result = await widget.chatService.toggleFollowBroadcastChannel(
        channel.id,
      );
      if (!mounted) return;
      setState(() {
        _busyChannelId = null;
        _channels = _channels
            .map(
              (c) => c.id == channel.id
                  ? c.copyWith(
                      isFollowing: result.isFollowing,
                      followersCount: result.followersCount,
                    )
                  : c,
            )
            .toList(growable: false);
      });
      showChatToast(context, message: result.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyChannelId = null);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Jelajahi Channel Toko',
                      style: GoogleFonts.changa(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: ChatPalette.forestText,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: ChatPalette.darkSage),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 350),
                    () => _loadChannels(value),
                  );
                },
                style: GoogleFonts.prompt(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Cari nama channel atau toko...',
                  hintStyle: GoogleFonts.prompt(
                    fontSize: 13.5,
                    color: ChatPalette.avatarIcon,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: ChatPalette.darkSage,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: _buildList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: ChatPalette.darkSage),
      );
    }
    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          textAlign: TextAlign.center,
          style: GoogleFonts.prompt(color: ChatPalette.errorRed),
        ),
      );
    }
    if (_channels.isEmpty) {
      return Center(
        child: Text(
          'Channel toko tidak ditemukan.',
          style: GoogleFonts.prompt(color: ChatPalette.darkSage),
        ),
      );
    }

    return ListView.separated(
      itemCount: _channels.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final channel = _channels[index];
        final isBusy = _busyChannelId == channel.id;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChatAvatarCircle(radius: 18, imageUrl: channelLogo(channel)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          channel.name,
                          style: GoogleFonts.prompt(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: ChatPalette.darkSage,
                          ),
                        ),
                        Text(
                          '${channel.followersCount} followers',
                          style: GoogleFonts.prompt(
                            fontSize: 11.5,
                            color: ChatPalette.avatarIcon,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (channel.description.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  channel.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.prompt(
                    fontSize: 12.5,
                    color: ChatPalette.forestText,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: (isBusy || channel.isAdded)
                        ? null
                        : () => _addChannel(channel),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ChatPalette.darkSage,
                      side: const BorderSide(color: ChatPalette.darkSage),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      channel.isAdded ? 'Ditambahkan' : 'Tambah',
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: isBusy ? null : () => _toggleFollow(channel),
                    style: FilledButton.styleFrom(
                      backgroundColor: channel.isFollowing
                          ? ChatPalette.darkSage
                          : ChatPalette.oliveAccent,
                      foregroundColor: channel.isFollowing
                          ? Colors.white
                          : ChatPalette.forestText,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      channel.isFollowing ? 'Mengikuti' : 'Ikuti',
                      style: GoogleFonts.prompt(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
