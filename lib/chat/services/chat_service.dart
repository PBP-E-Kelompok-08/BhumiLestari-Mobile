import 'package:bhumilestari_mobile/chat/models/broadcast_channel.dart';
import 'package:bhumilestari_mobile/chat/models/chat_message.dart';
import 'package:bhumilestari_mobile/chat/models/chat_product_context.dart';
import 'package:bhumilestari_mobile/chat/models/chat_seller_option.dart';
import 'package:bhumilestari_mobile/chat/models/chat_session.dart';
import 'package:bhumilestari_mobile/chat/models/json_parse.dart';
import 'package:bhumilestari_mobile/chat/models/seller_bot_settings.dart';
import 'package:bhumilestari_mobile/chat/models/seller_knowledge.dart';
import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

/// Hasil pengiriman laporan pengguna via `POST /api/v1/chat/reports/`.
class ChatReportResult {
  const ChatReportResult({required this.reportId, required this.message});

  final int reportId;
  final String message;
}

/// Service penghubung Flutter dengan 25 endpoint DRF modul `apps.chat`.
class ChatService {
  ChatService({ApiClient? client}) : _client = client ?? UserSession.apiClient;

  final ApiClient _client;

  Map<String, dynamic> _expectMap(Object? raw, String fallbackError) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    throw ApiException(message: fallbackError);
  }

  /// Mencari toko penjual atau rekomendasi acak bila [query] kosong.
  Future<List<ChatSellerOption>> searchSellers({String? query}) async {
    final trimmed = query?.trim();
    final response = await _client.getJson(
      ApiEndpoints.chatSellersSearch,
      queryParameters: (trimmed != null && trimmed.isNotEmpty)
          ? {'q': trimmed}
          : null,
    );
    final body = _expectMap(response, 'Format daftar penjual tidak sesuai.');
    return ChatJson.asMapList(body['sellers'])
        .map(ChatSellerOption.fromJson)
        .toList(growable: false);
  }

  /// Membuat atau mengambil sesi AI aktif dengan penjual (`seller_id = User.id`).
  Future<AiSessionInitResult> startOrGetAiSession({
    required int sellerId,
    List<ChatProductContext> products = const [],
  }) async {
    final response = await _client.postJson(
      ApiEndpoints.chatAiSessions,
      body: {
        'seller_id': sellerId,
        if (products.isNotEmpty)
          'products': products.map((item) => item.toJson()).toList(),
      },
    );
    final body = _expectMap(response, 'Gagal membuka sesi chat AI.');
    return AiSessionInitResult.fromJson(body);
  }

  /// Menambahkan satu atau lebih konteks produk ke sesi percakapan.
  Future<List<ChatProductContext>> addProductContexts(
    String sessionId,
    List<ChatProductContext> products,
  ) async {
    final response = await _client.postJson(
      ApiEndpoints.chatSessionProducts(sessionId),
      body: {'products': products.map((item) => item.toJson()).toList()},
    );
    final body = _expectMap(response, 'Gagal menambah konteks produk.');
    return ChatProductContext.listFromJson(body['all_product_contexts']);
  }

  /// Menghapus satu atau seluruh konteks produk (`productId == null` / `'all'`).
  Future<List<ChatProductContext>> deleteProductContext(
    String sessionId, {
    String? productId,
  }) async {
    final targetId = (productId != null && productId.trim().isNotEmpty)
        ? productId.trim()
        : 'all';
    final response = await _client.deleteJson(
      ApiEndpoints.chatSessionProducts(sessionId),
      queryParameters: {'product_id': targetId},
    );
    final body = _expectMap(response, 'Gagal menghapus konteks produk.');
    return ChatProductContext.listFromJson(body['all_product_contexts']);
  }

  /// Alias POST untuk menghapus konteks produk sesi.
  Future<List<ChatProductContext>> deleteProductContextViaPost(
    String sessionId, {
    String? productId,
  }) async {
    final targetId = (productId != null && productId.trim().isNotEmpty)
        ? productId.trim()
        : 'all';
    final response = await _client.postJson(
      ApiEndpoints.chatSessionProductsDelete(sessionId),
      body: {'product_id': targetId},
    );
    final body = _expectMap(response, 'Gagal menghapus konteks produk.');
    return ChatProductContext.listFromJson(body['all_product_contexts']);
  }

  /// Mengirim pertanyaan ke asisten AI (mendukung balasan, jam tutup, atau auto-handover).
  Future<ChatAiSendResult> sendAiMessage(
    String sessionId,
    String content,
  ) async {
    final response = await _client.postJson(
      ApiEndpoints.chatSessionAiSend(sessionId),
      body: {'content': content},
    );
    final body = _expectMap(response, 'Respons asisten AI tidak sesuai.');
    return ChatAiSendResult.fromJson(body);
  }

  /// Mengalihkan sesi AI aktif secara manual ke sesi direct chat penjual.
  Future<ChatHandoverResult> escalateToSeller(String sessionId) async {
    final response = await _client.postJson(
      ApiEndpoints.chatSessionEscalateToSeller(sessionId),
    );
    final body = _expectMap(response, 'Gagal mengalihkan sesi ke penjual.');
    return ChatHandoverResult.fromJson(body);
  }

  /// Mengalihkan sesi direct aktif kembali ke asisten AI.
  Future<ChatSwitchToAiResult> switchToAi(String sessionId) async {
    final response = await _client.postJson(
      ApiEndpoints.chatSessionSwitchToAi(sessionId),
    );
    final body = _expectMap(response, 'Gagal beralih kembali ke asisten AI.');
    return ChatSwitchToAiResult.fromJson(body);
  }

  /// Mengambil detail sesi serta riwayat pesan dan menandai pesan masuk terbaca.
  Future<ChatSessionDetail> getSessionMessages(String sessionId) async {
    final response = await _client.getJson(
      ApiEndpoints.chatSessionMessages(sessionId),
    );
    final body = _expectMap(response, 'Format riwayat pesan tidak sesuai.');
    return ChatSessionDetail.fromJson(body);
  }

  /// Mengirim pesan pada sesi direct chat antara pembeli dan penjual.
  Future<ChatMessage> sendDirectMessage(
    String sessionId,
    String content,
  ) async {
    final response = await _client.postJson(
      ApiEndpoints.chatSessionDirectSend(sessionId),
      body: {'content': content},
    );
    final body = _expectMap(response, 'Gagal mengirim pesan.');
    return ChatMessage.fromJson(ChatJson.asMap(body['message']));
  }

  /// Toggle arsip sesi secara independen untuk pembeli atau penjual.
  Future<bool> toggleArchiveSession(String sessionId) async {
    final response = await _client.postJson(
      ApiEndpoints.chatSessionArchive(sessionId),
    );
    final body = _expectMap(response, 'Gagal memperbarui status arsip.');
    return ChatJson.asBool(body['is_archived']);
  }

  /// Mengambil daftar inbox sesi pembeli (`tab`: `semua`, `belum_dibaca`, `diarsipkan`).
  Future<List<ChatSessionSummary>> getBuyerSessions({
    String tab = 'semua',
    String? search,
  }) async {
    final trimmedSearch = search?.trim();
    final response = await _client.getJson(
      ApiEndpoints.buyerChatSessions,
      queryParameters: {
        'tab': tab,
        if (trimmedSearch != null && trimmedSearch.isNotEmpty)
          'search': trimmedSearch,
      },
    );
    final body = _expectMap(response, 'Format daftar chat tidak sesuai.');
    return ChatJson.asMapList(body['sessions'])
        .map(ChatSessionSummary.fromJson)
        .toList(growable: false);
  }

  /// Mengambil daftar inbox direct penjual (`tab`: `semua`, `belum_dibaca`, `belum_dibalas`, `diarsipkan`).
  Future<List<ChatSessionSummary>> getSellerSessions({
    String tab = 'semua',
    String? search,
  }) async {
    final trimmedSearch = search?.trim();
    final response = await _client.getJson(
      ApiEndpoints.sellerChatSessions,
      queryParameters: {
        'tab': tab,
        if (trimmedSearch != null && trimmedSearch.isNotEmpty)
          'search': trimmedSearch,
      },
    );
    final body = _expectMap(
      response,
      'Format daftar chat penjual tidak sesuai.',
    );
    return ChatJson.asMapList(body['sessions'])
        .map(ChatSessionSummary.fromJson)
        .toList(growable: false);
  }

  /// Mengambil konfigurasi bot penjual yang sedang login.
  Future<SellerBotSettings> getSellerSettings() async {
    final response = await _client.getJson(ApiEndpoints.sellerChatSettings);
    final body = _expectMap(response, 'Format pengaturan bot tidak sesuai.');
    return SellerBotSettings.fromJson(ChatJson.asMap(body['settings']));
  }

  /// Memperbarui pengaturan bot dan jam operasional penjual.
  Future<SellerBotSettings> updateSellerSettings(
    SellerBotSettings settings, {
    bool usePut = false,
  }) async {
    final payload = settings.toJson();
    final response = usePut
        ? await _client.putJson(ApiEndpoints.sellerChatSettings, body: payload)
        : await _client.patchJson(
            ApiEndpoints.sellerChatSettings,
            body: payload,
          );
    final body = _expectMap(response, 'Gagal menyimpan pengaturan bot.');
    return SellerBotSettings.fromJson(ChatJson.asMap(body['settings']));
  }

  /// Mengambil daftar entri Q&A basis pengetahuan bot penjual.
  Future<List<SellerKnowledgeItem>> getSellerKnowledge({
    String? productId,
  }) async {
    final trimmed = productId?.trim();
    final response = await _client.getJson(
      ApiEndpoints.sellerChatKnowledge,
      queryParameters: (trimmed != null && trimmed.isNotEmpty)
          ? {'product_id': trimmed}
          : null,
    );
    final body = _expectMap(response, 'Format basis pengetahuan tidak sesuai.');
    return ChatJson.asMapList(body['knowledges'])
        .map(SellerKnowledgeItem.fromJson)
        .toList(growable: false);
  }

  /// Menambahkan entri Q&A baru ke basis pengetahuan bot penjual.
  Future<SellerKnowledgeItem> createSellerKnowledge({
    required String question,
    required String answer,
    String? productId,
    String productName = '',
    bool isActive = true,
  }) async {
    final response = await _client.postJson(
      ApiEndpoints.sellerChatKnowledge,
      body: {
        'product_id': (productId != null && productId.trim().isNotEmpty)
            ? productId.trim()
            : null,
        'product_name': productName.trim(),
        'question': question.trim(),
        'answer': answer.trim(),
        'is_active': isActive,
      },
    );
    final body = _expectMap(response, 'Gagal menambahkan kata kunci.');
    return SellerKnowledgeItem.fromJson(ChatJson.asMap(body['knowledge']));
  }

  /// Mengambil detail satu entri Q&A basis pengetahuan penjual.
  Future<SellerKnowledgeItem> getSellerKnowledgeDetail(int knowledgeId) async {
    final response = await _client.getJson(
      ApiEndpoints.sellerChatKnowledgeDetail(knowledgeId),
    );
    final body = _expectMap(response, 'Format detail kata kunci tidak sesuai.');
    return SellerKnowledgeItem.fromJson(ChatJson.asMap(body['knowledge']));
  }

  /// Memperbarui entri Q&A basis pengetahuan penjual.
  Future<SellerKnowledgeItem> updateSellerKnowledge(
    int knowledgeId, {
    String? question,
    String? answer,
    String? productId,
    String? productName,
    bool clearProduct = false,
    bool? isActive,
    bool usePut = false,
  }) async {
    final payload = <String, dynamic>{
      if (question != null) 'question': question.trim(),
      if (answer != null) 'answer': answer.trim(),
      if (clearProduct) ...{
        'product_id': null,
        'product_name': '',
      } else ...{
        if (productId != null) 'product_id': productId.trim(),
        if (productName != null) 'product_name': productName.trim(),
      },
      'is_active': ?isActive,
    };

    final path = ApiEndpoints.sellerChatKnowledgeDetail(knowledgeId);
    final response = usePut
        ? await _client.putJson(path, body: payload)
        : await _client.patchJson(path, body: payload);
    final body = _expectMap(response, 'Gagal memperbarui kata kunci.');
    return SellerKnowledgeItem.fromJson(ChatJson.asMap(body['knowledge']));
  }

  /// Menghapus entri Q&A basis pengetahuan penjual.
  Future<String> deleteSellerKnowledge(int knowledgeId) async {
    final response = await _client.deleteJson(
      ApiEndpoints.sellerChatKnowledgeDetail(knowledgeId),
    );
    final body = _expectMap(response, 'Gagal menghapus kata kunci.');
    return ChatJson.asString(
      body['message'],
      fallback: 'Knowledge Q&A berhasil dihapus.',
    );
  }

  /// Toggle status aktif/nonaktif entri Q&A basis pengetahuan penjual.
  Future<SellerKnowledgeToggleResult> toggleSellerKnowledge(
    int knowledgeId,
  ) async {
    final response = await _client.postJson(
      ApiEndpoints.sellerChatKnowledgeToggle(knowledgeId),
    );
    final body = _expectMap(response, 'Gagal mengubah status kata kunci.');
    return SellerKnowledgeToggleResult.fromJson(body);
  }

  /// Mengirim atau memperbarui rating bintang (1-5) dan feedback sesi.
  Future<ChatRating> submitSessionRating(
    String sessionId, {
    required int rating,
    String feedback = '',
  }) async {
    final response = await _client.postJson(
      ApiEndpoints.chatSessionRating(sessionId),
      body: {'rating': rating, 'feedback': feedback.trim()},
    );
    final body = _expectMap(response, 'Gagal menyimpan rating.');
    return ChatRating.fromJson(ChatJson.asMap(body['rating']));
  }

  /// Melaporkan pelanggaran pengguna ke sistem moderasi.
  Future<ChatReportResult> reportUser({
    required int reportedUserId,
    required String reason,
    String? sessionId,
  }) async {
    final response = await _client.postJson(
      ApiEndpoints.chatReports,
      body: {
        'reported_user_id': reportedUserId,
        'reason': reason.trim(),
        if (sessionId != null && sessionId.trim().isNotEmpty)
          'session_id': sessionId.trim(),
      },
    );
    final body = _expectMap(response, 'Gagal mengirim laporan.');
    return ChatReportResult(
      reportId: ChatJson.asInt(body['report_id']),
      message: ChatJson.asString(
        body['message'],
        fallback: 'Laporan Anda telah berhasil dikirimkan.',
      ),
    );
  }

  /// Mengambil daftar saluran siaran milik/diikuti/ditambahkan pengguna.
  Future<BroadcastChannelListResult> getBroadcastChannels({
    String tab = 'semua',
    String? search,
  }) async {
    final trimmedSearch = search?.trim();
    final response = await _client.getJson(
      ApiEndpoints.broadcastChannels,
      queryParameters: {
        'tab': tab,
        if (trimmedSearch != null && trimmedSearch.isNotEmpty)
          'search': trimmedSearch,
      },
    );
    final body = _expectMap(response, 'Format daftar channel tidak sesuai.');
    return BroadcastChannelListResult.fromJson(body);
  }

  /// Mencari dan menjelajahi saluran siaran toko lain.
  Future<List<BroadcastChannel>> exploreBroadcastChannels({
    String? query,
  }) async {
    final trimmed = query?.trim();
    final response = await _client.getJson(
      ApiEndpoints.broadcastChannelsExplore,
      queryParameters: (trimmed != null && trimmed.isNotEmpty)
          ? {'q': trimmed}
          : null,
    );
    final body = _expectMap(response, 'Format daftar channel tidak sesuai.');
    return ChatJson.asMapList(body['channels'])
        .map(BroadcastChannel.fromJson)
        .toList(growable: false);
  }

  /// Menambahkan saluran toko ke daftar channel pengguna tanpa auto-follow.
  Future<BroadcastChannel> addBroadcastChannel(int channelId) async {
    final response = await _client.postJson(
      ApiEndpoints.broadcastChannelAdd(channelId),
    );
    final body = _expectMap(response, 'Gagal menambahkan channel.');
    return BroadcastChannel.fromJson(ChatJson.asMap(body['channel']));
  }

  /// Toggle follow/unfollow saluran siaran toko.
  Future<BroadcastFollowResult> toggleFollowBroadcastChannel(
    int channelId,
  ) async {
    final response = await _client.postJson(
      ApiEndpoints.broadcastChannelFollow(channelId),
    );
    final body = _expectMap(response, 'Gagal memperbarui status ikuti.');
    return BroadcastFollowResult.fromJson(body);
  }

  /// Toggle arsip/unarchive saluran siaran toko.
  Future<bool> toggleArchiveBroadcastChannel(int channelId) async {
    final response = await _client.postJson(
      ApiEndpoints.broadcastChannelArchive(channelId),
    );
    final body = _expectMap(response, 'Gagal memperbarui arsip channel.');
    return ChatJson.asBool(body['is_archived']);
  }

  /// Mengambil daftar pesan siaran pada channel (terurut kronologis ascending).
  Future<BroadcastMessagesResult> getBroadcastChannelMessages(
    int channelId,
  ) async {
    final response = await _client.getJson(
      ApiEndpoints.broadcastChannelMessages(channelId),
    );
    final body = _expectMap(response, 'Format pesan channel tidak sesuai.');
    return BroadcastMessagesResult.fromJson(body);
  }

  /// Mengirim pesan siaran baru pada channel milik penjual.
  Future<BroadcastMessage> sendBroadcastMessage(
    int channelId,
    String content, {
    bool useAlias = false,
  }) async {
    final path = useAlias
        ? ApiEndpoints.broadcastChannelSend(channelId)
        : ApiEndpoints.broadcastChannelMessages(channelId);
    final response = await _client.postJson(
      path,
      body: {'content': content.trim()},
    );
    final body = _expectMap(response, 'Gagal mengirim pengumuman channel.');
    return BroadcastMessage.fromJson(ChatJson.asMap(body['message']));
  }
}
