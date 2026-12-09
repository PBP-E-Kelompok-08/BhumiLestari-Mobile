import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/chat/models/seller_bot_settings.dart';
import 'package:bhumilestari_mobile/chat/models/seller_knowledge.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_chat_list_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/chat/theme/chat_palette.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_conversation_hub.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_dialogs.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_mode_dialog.dart';
import 'package:bhumilestari_mobile/chat/widgets/chat_toast.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/produk/services/product_api.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

enum _ManagementTab { welcome, keywords }

/// Halaman Managemen Chat Penjual (`Atur Sambutan` dan `Balasan Kata Kunci`) sesuai desain Figma.
class SellerChatManagementPage extends StatefulWidget {
  const SellerChatManagementPage({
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
  State<SellerChatManagementPage> createState() =>
      _SellerChatManagementPageState();
}

class _SellerChatManagementPageState extends State<SellerChatManagementPage> {
  late final ChatService _chatService;
  final TextEditingController _botNameController = TextEditingController();
  final TextEditingController _welcomeController = TextEditingController();
  final TextEditingController _closedController = TextEditingController();
  final TextEditingController _newQuestionController = TextEditingController();
  final TextEditingController _newAnswerController = TextEditingController();

  _ManagementTab _activeTab = _ManagementTab.welcome;
  bool _isLoading = true;
  bool _isSavingSettings = false;
  bool _isCreatingKnowledge = false;
  String? _errorMessage;

  SellerBotSettings _settings = const SellerBotSettings();
  List<SellerKnowledgeItem> _knowledges = const [];
  List<Produk> _sellerProducts = const [];
  String? _selectedNewProductId;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _loadAll();
  }

  @override
  void dispose() {
    _botNameController.dispose();
    _welcomeController.dispose();
    _closedController.dispose();
    _newQuestionController.dispose();
    _newAnswerController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final settingsFuture = _chatService.getSellerSettings();
      final knowledgeFuture = _chatService.getSellerKnowledge();
      final productsFuture = _loadSellerProducts();

      final settings = await settingsFuture;
      final knowledges = await knowledgeFuture;
      final products = await productsFuture;
      if (!mounted) return;

      _botNameController.text = settings.botName;
      _welcomeController.text = settings.welcomeMessage;
      _closedController.text = settings.closedMessage;

      setState(() {
        _settings = settings;
        _knowledges = knowledges;
        _sellerProducts = products;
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

  Future<List<Produk>> _loadSellerProducts() async {
    try {
      final loader =
          widget.sellerProductsLoader ??
          (() => ProductApi().getProducts(role: 'seller'));
      return await loader();
    } catch (_) {
      return const [];
    }
  }

  TimeOfDay _parseTime(String hhmm, TimeOfDay fallback) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return fallback;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _pickOperatingHour({required bool isStart}) async {
    final initial = _parseTime(
      isStart ? _settings.operatingHoursStart : _settings.operatingHoursEnd,
      isStart
          ? const TimeOfDay(hour: 8, minute: 0)
          : const TimeOfDay(hour: 19, minute: 0),
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !mounted) return;
    final formatted = _formatTimeOfDay(picked);
    setState(() {
      _settings = isStart
          ? _settings.copyWith(operatingHoursStart: formatted)
          : _settings.copyWith(operatingHoursEnd: formatted);
    });
  }

  Future<void> _toggleAutoReply(
    bool newValue, {
    bool persistImmediately = false,
  }) async {
    final previous = _settings;
    setState(() {
      _settings = _settings.copyWith(isAutoReplyEnabled: newValue);
    });

    if (!persistImmediately) return;

    try {
      final saved = await _chatService.updateSellerSettings(_settings);
      if (!mounted) return;
      setState(() => _settings = saved);
      showChatToast(
        context,
        message: saved.isAutoReplyEnabled
            ? 'Bot Auto Reply diaktifkan.'
            : 'Bot Auto Reply dinonaktifkan.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _settings = previous);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _saveSettings() async {
    if (_isSavingSettings) return;
    final payload = _settings.copyWith(
      botName: _botNameController.text.trim(),
      welcomeMessage: _welcomeController.text.trim(),
      closedMessage: _closedController.text.trim(),
    );

    setState(() => _isSavingSettings = true);
    try {
      final saved = await _chatService.updateSellerSettings(payload);
      if (!mounted) return;
      _botNameController.text = saved.botName;
      _welcomeController.text = saved.welcomeMessage;
      _closedController.text = saved.closedMessage;
      setState(() {
        _settings = saved;
        _isSavingSettings = false;
      });
      showChatToast(context, message: 'Pengaturan bot berhasil disimpan.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSavingSettings = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _createKnowledge() async {
    final question = _newQuestionController.text.trim();
    final answer = _newAnswerController.text.trim();
    if (question.isEmpty || answer.isEmpty) {
      showChatToast(
        context,
        message: 'Kata kunci dan balasan wajib diisi.',
        isError: true,
      );
      return;
    }

    String productName = '';
    if (_selectedNewProductId != null) {
      for (final product in _sellerProducts) {
        if (product.id == _selectedNewProductId) {
          productName = product.name;
          break;
        }
      }
    }

    setState(() => _isCreatingKnowledge = true);
    try {
      final created = await _chatService.createSellerKnowledge(
        question: question,
        answer: answer,
        productId: _selectedNewProductId,
        productName: productName,
      );
      if (!mounted) return;
      _newQuestionController.clear();
      _newAnswerController.clear();
      setState(() {
        _selectedNewProductId = null;
        _knowledges = [created, ..._knowledges];
        _isCreatingKnowledge = false;
      });
      showChatToast(context, message: 'Knowledge Q&A berhasil ditambahkan.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isCreatingKnowledge = false);
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _editKnowledge(SellerKnowledgeItem item) async {
    await showKnowledgeEditDialog(
      context,
      item: item,
      sellerProducts: _sellerProducts,
      onSave:
          ({
            required question,
            required answer,
            productId,
            required productName,
            required clearProduct,
          }) async {
            final updated = await _chatService.updateSellerKnowledge(
              item.id,
              question: question,
              answer: answer,
              productId: productId,
              productName: productName,
              clearProduct: clearProduct,
            );
            if (!mounted) return;
            setState(() {
              _knowledges = _knowledges
                  .map((k) => k.id == item.id ? updated : k)
                  .toList(growable: false);
            });
            showChatToast(
              context,
              message: 'Knowledge Q&A berhasil diperbarui.',
            );
          },
    );
  }

  Future<void> _deleteKnowledge(SellerKnowledgeItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ChatPalette.canvas,
        title: Text(
          'Hapus Kata Kunci?',
          style: GoogleFonts.changa(
            fontWeight: FontWeight.w600,
            color: ChatPalette.forestText,
          ),
        ),
        content: Text(
          'Kata kunci "${item.question}" akan dihapus permanen.',
          style: GoogleFonts.prompt(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Batal',
              style: GoogleFonts.prompt(color: ChatPalette.darkSage),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: ChatPalette.errorRed,
              foregroundColor: Colors.white,
            ),
            child: Text('Hapus', style: GoogleFonts.prompt()),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      final msg = await _chatService.deleteSellerKnowledge(item.id);
      if (!mounted) return;
      setState(() {
        _knowledges = _knowledges
            .where((k) => k.id != item.id)
            .toList(growable: false);
      });
      showChatToast(context, message: msg);
    } catch (error) {
      if (!mounted) return;
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  Future<void> _toggleKnowledge(SellerKnowledgeItem item) async {
    try {
      final result = await _chatService.toggleSellerKnowledge(item.id);
      if (!mounted) return;
      setState(() {
        _knowledges = _knowledges
            .map(
              (k) => k.id == item.id
                  ? SellerKnowledgeItem(
                      id: k.id,
                      productId: k.productId,
                      productName: k.productName,
                      question: k.question,
                      answer: k.answer,
                      isActive: result.isActive,
                      createdAt: k.createdAt,
                      updatedAt: k.updatedAt,
                    )
                  : k,
            )
            .toList(growable: false);
      });
      showChatToast(context, message: result.message);
    } catch (error) {
      if (!mounted) return;
      showChatToast(context, message: apiErrorMessage(error), isError: true);
    }
  }

  void _openModeSwitcher() {
    showSellerChatModeDialog(
      context,
      activeSection: ChatMenuSection.management,
      storeName: widget.storeName,
      profileLabel: widget.profileLabel,
      chatService: _chatService,
      pollingInterval: widget.pollingInterval,
      sellerProductsLoader: widget.sellerProductsLoader,
    );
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
                          'Managemen Chat',
                          style: GoogleFonts.changa(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                            color: ChatPalette.forestText,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openModeSwitcher,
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
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _ManagementTabChip(
                        label: 'Atur Sambutan',
                        isSelected: _activeTab == _ManagementTab.welcome,
                        onTap: () =>
                            setState(() => _activeTab = _ManagementTab.welcome),
                      ),
                      _ManagementTabChip(
                        label: 'Balasan Kata Kunci',
                        isSelected: _activeTab == _ManagementTab.keywords,
                        onTap: () => setState(
                          () => _activeTab = _ManagementTab.keywords,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        role: AppUserRole.seller,
        currentRoute: AppRouteNames.chat,
        profileLabel: widget.profileLabel ?? widget.storeName,
        onReselect: _openModeSwitcher,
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
      return ChatStateMessage(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat managemen chat',
        description: _errorMessage!,
        actionLabel: 'Coba Lagi',
        onAction: _loadAll,
      );
    }

    return RefreshIndicator(
      color: ChatPalette.darkSage,
      onRefresh: _loadAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BotAutoReplyRow(
              value: _settings.isAutoReplyEnabled,
              onChanged: (value) => _toggleAutoReply(
                value,
                persistImmediately: _activeTab == _ManagementTab.keywords,
              ),
            ),
            const SizedBox(height: 16),
            if (_activeTab == _ManagementTab.welcome)
              _buildWelcomeTab()
            else
              _buildKeywordsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel('Beri Nama Botmu'),
        const SizedBox(height: 8),
        TextField(
          controller: _botNameController,
          style: GoogleFonts.prompt(
            fontSize: 14,
            color: ChatPalette.forestText,
          ),
          decoration: _squareWhiteDecoration('Beri nama botmu!'),
        ),
        const SizedBox(height: 16),
        _SectionLabel('Isi Pesan Sambutan'),
        const SizedBox(height: 8),
        TextField(
          controller: _welcomeController,
          minLines: 4,
          maxLines: 6,
          style: GoogleFonts.prompt(
            fontSize: 13.5,
            color: ChatPalette.forestText,
          ),
          decoration: _squareWhiteDecoration(
            'Isi pesan sambutan saat pembeli mengechat tokomu',
          ),
        ),
        const SizedBox(height: 16),
        _SectionLabel('Jam Operasional Toko'),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _OperatingHourButton(
              label: SellerBotSettings.formatDisplayTime(
                _settings.operatingHoursStart,
              ),
              tooltip: 'Ubah jam buka',
              onTap: () => _pickOperatingHour(isStart: true),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'sampai',
                style: GoogleFonts.prompt(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ChatPalette.forestText,
                ),
              ),
            ),
            _OperatingHourButton(
              label: SellerBotSettings.formatDisplayTime(
                _settings.operatingHoursEnd,
              ),
              tooltip: 'Ubah jam tutup',
              onTap: () => _pickOperatingHour(isStart: false),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionLabel('Pesan Saat Toko Tutup'),
        const SizedBox(height: 8),
        TextField(
          controller: _closedController,
          minLines: 4,
          maxLines: 6,
          style: GoogleFonts.prompt(
            fontSize: 13.5,
            color: ChatPalette.forestText,
          ),
          decoration: _squareWhiteDecoration(
            'Isi pesan sambutan saat pembeli mengechat tokomu di luar jam operasional',
          ),
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _isSavingSettings ? null : _saveSettings,
          style: FilledButton.styleFrom(
            backgroundColor: ChatPalette.oliveAccent,
            foregroundColor: ChatPalette.forestText,
            minimumSize: const Size.fromHeight(44),
            shape: const StadiumBorder(),
          ),
          child: _isSavingSettings
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: ChatPalette.forestText,
                  ),
                )
              : Text(
                  'Simpan',
                  style: GoogleFonts.prompt(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildKeywordsTab() {
    final validProductIds = _sellerProducts
        .map((p) => p.id)
        .whereType<String>()
        .toSet();
    final dropdownValue =
        (_selectedNewProductId != null &&
            validProductIds.contains(_selectedNewProductId))
        ? _selectedNewProductId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_knowledges.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Belum ada kata kunci. Tambahkan balasan kata kunci baru di bawah.',
              textAlign: TextAlign.center,
              style: GoogleFonts.prompt(
                fontSize: 13,
                color: ChatPalette.darkSage,
              ),
            ),
          )
        else
          ..._knowledges.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _KnowledgeCard(
                item: item,
                onEdit: () => _editKnowledge(item),
                onDelete: () => _deleteKnowledge(item),
                onToggle: () => _toggleKnowledge(item),
              ),
            ),
          ),
        const SizedBox(height: 6),
        if (_sellerProducts.isNotEmpty) ...[
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                isExpanded: true,
                value: dropdownValue,
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Target: Umum Toko (Semua Produk)',
                      style: GoogleFonts.prompt(fontSize: 12.5),
                    ),
                  ),
                  ..._sellerProducts
                      .where((p) => (p.id ?? '').isNotEmpty)
                      .map(
                        (p) => DropdownMenuItem<String?>(
                          value: p.id,
                          child: Text(
                            'Produk: ${p.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.prompt(fontSize: 12.5),
                          ),
                        ),
                      ),
                ],
                onChanged: _isCreatingKnowledge
                    ? null
                    : (val) => setState(() => _selectedNewProductId = val),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _newQuestionController,
          enabled: !_isCreatingKnowledge,
          style: GoogleFonts.prompt(
            fontSize: 13,
            color: ChatPalette.forestText,
          ),
          decoration: _pillWhiteDecoration(
            'Kata Kunci Baru misal: stok, ongkir',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _newAnswerController,
          enabled: !_isCreatingKnowledge,
          style: GoogleFonts.prompt(
            fontSize: 13,
            color: ChatPalette.forestText,
          ),
          decoration: _pillWhiteDecoration('Balasannya'),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: _isCreatingKnowledge ? null : _createKnowledge,
            style: FilledButton.styleFrom(
              backgroundColor: ChatPalette.oliveAccent,
              foregroundColor: ChatPalette.forestText,
              minimumSize: const Size(140, 42),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: _isCreatingKnowledge
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ChatPalette.forestText,
                    ),
                  )
                : Text(
                    'Tambah balasan',
                    style: GoogleFonts.prompt(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  InputDecoration _squareWhiteDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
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
      contentPadding: const EdgeInsets.all(14),
    );
  }

  InputDecoration _pillWhiteDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.prompt(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: ChatPalette.forestText.withValues(alpha: 0.7),
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    );
  }
}

class _ManagementTabChip extends StatelessWidget {
  const _ManagementTabChip({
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
      color: isSelected ? ChatPalette.oliveAccent : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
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
    );
  }
}

class _BotAutoReplyRow extends StatelessWidget {
  const _BotAutoReplyRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Bot Auto Reply',
          style: GoogleFonts.changa(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: ChatPalette.forestText,
          ),
        ),
        const SizedBox(width: 14),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: ChatPalette.oliveAccent,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: ChatPalette.oliveSwitchInactive,
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.changa(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: ChatPalette.forestText,
      ),
    );
  }
}

class _OperatingHourButton extends StatelessWidget {
  const _OperatingHourButton({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 94, minHeight: 36),
          color: ChatPalette.oliveAccent,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.prompt(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: ChatPalette.forestText,
            ),
          ),
        ),
      ),
    );
  }
}

class _KnowledgeCard extends StatelessWidget {
  const _KnowledgeCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  final SellerKnowledgeItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.question,
                      style: GoogleFonts.changa(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: ChatPalette.forestText,
                      ),
                    ),
                    InkWell(
                      onTap: onEdit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 2,
                        ),
                        child: Text(
                          'Edit',
                          style: GoogleFonts.prompt(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ChatPalette.darkSage,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onDelete,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 2,
                        ),
                        child: Text(
                          'Hapus',
                          style: GoogleFonts.prompt(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ChatPalette.deleteRed,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.answer,
                  style: GoogleFonts.prompt(
                    fontSize: 12,
                    color: ChatPalette.bubbleBodyText,
                  ),
                ),
                if (item.productId != null &&
                    item.productId!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Produk: ${item.targetLabel}',
                    style: GoogleFonts.prompt(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ChatPalette.darkSage,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: item.isActive,
            onChanged: (_) => onToggle(),
            activeThumbColor: Colors.white,
            activeTrackColor: ChatPalette.oliveAccent,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: ChatPalette.oliveSwitchInactive,
            trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
          ),
        ],
      ),
    );
  }
}
