import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bhumilestari_mobile/chat/models/chat_product_context.dart';
import 'package:bhumilestari_mobile/chat/models/seller_bot_settings.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _MemoryTokenStore implements AuthTokenStore {
  String? token = 'test-token';

  @override
  Future<void> delete() async => token = null;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;
}

ChatService _serviceWithMock(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ChatService(
    client: ApiClient(
      baseUrl: 'https://api.example.test',
      tokenStore: _MemoryTokenStore(),
      client: MockClient(handler),
    ),
  );
}

void main() {
  test('searchSellers dan startOrGetAiSession memanggil endpoint yang tepat', () async {
    final requests = <http.Request>[];
    final service = _serviceWithMock((request) async {
      requests.add(request);
      if (request.url.path == '/api/v1/chat/sellers/search/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'total': 1,
            'sellers': [
              {
                'id': 2,
                'store_name': 'Toko Hijau',
                'email': 'seller@example.com',
                'initial': 'H',
              },
            ],
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'success',
          'session_id': 'sess-ai-1',
          'session_type': 'ai',
          'seller': {
            'id': 2,
            'email': 'seller@example.com',
            'store_name': 'Toko Hijau',
            'bot_name': 'BhumiBot',
            'is_auto_reply_enabled': true,
          },
          'product_contexts': [
            {'product_id': 'p-1', 'product_name': 'Sabun Bambu'},
          ],
        }),
        200,
      );
    });

    final sellers = await service.searchSellers(query: 'Hijau');
    expect(sellers, hasLength(1));
    expect(sellers.first.id, 2);
    expect(sellers.first.initial, 'H');
    expect(requests[0].method, 'GET');
    expect(requests[0].url.queryParameters, {'q': 'Hijau'});
    expect(requests[0].headers['authorization'], 'Token test-token');

    final initResult = await service.startOrGetAiSession(
      sellerId: 2,
      products: const [
        ChatProductContext(productId: 'p-1', productName: 'Sabun Bambu'),
      ],
    );
    expect(initResult.sessionId, 'sess-ai-1');
    expect(initResult.seller.botName, 'BhumiBot');
    expect(initResult.productContexts.first.productId, 'p-1');
    expect(requests[1].method, 'POST');
    expect(jsonDecode(requests[1].body), {
      'seller_id': 2,
      'products': [
        {'product_id': 'p-1', 'product_name': 'Sabun Bambu'},
      ],
    });
  });

  test('product contexts add/delete/delete-alias memanggil endpoint sesuai kontrak', () async {
    final requests = <http.Request>[];
    final service = _serviceWithMock((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'status': 'success',
          'all_product_contexts': [
            {'product_id': 'p-2', 'product_name': 'Sikat Kayu'},
          ],
        }),
        200,
      );
    });

    final added = await service.addProductContexts('s-1', const [
      ChatProductContext(productId: 'p-2', productName: 'Sikat Kayu'),
    ]);
    expect(added.single.productName, 'Sikat Kayu');
    expect(requests[0].method, 'POST');
    expect(requests[0].url.path, '/api/v1/chat/sessions/s-1/products/');

    await service.deleteProductContext('s-1', productId: 'p-1');
    expect(requests[1].method, 'DELETE');
    expect(requests[1].url.path, '/api/v1/chat/sessions/s-1/products/');
    expect(requests[1].url.queryParameters, {'product_id': 'p-1'});

    await service.deleteProductContextViaPost('s-1');
    expect(requests[2].method, 'POST');
    expect(requests[2].url.path, '/api/v1/chat/sessions/s-1/products/delete/');
    expect(jsonDecode(requests[2].body), {'product_id': 'all'});
  });

  test('sendAiMessage menangani balasan normal, is_closed, dan handover', () async {
    var callCount = 0;
    final service = _serviceWithMock((request) async {
      callCount++;
      if (callCount == 1) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'handover': false,
            'reply': 'Ya, bebas paraben.',
            'message_id': 'm-1',
            'session_id': 's-ai',
          }),
          200,
        );
      }
      if (callCount == 2) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'handover': false,
            'reply': 'Toko sedang tutup.',
            'is_closed': true,
            'message_id': 'm-2',
            'session_id': 's-ai',
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'success',
          'handover': true,
          'direct_session_id': 's-direct',
          'reply': 'Dialihkan ke penjual.',
          'message': 'Jawaban tidak ada di daftar penjual.',
        }),
        200,
      );
    });

    final normal = await service.sendAiMessage('s-ai', 'Bebas paraben?');
    expect(normal.handover, isFalse);
    expect(normal.isClosed, isFalse);
    expect(normal.reply, 'Ya, bebas paraben.');

    final closed = await service.sendAiMessage('s-ai', 'Halo?');
    expect(closed.isClosed, isTrue);

    final handover = await service.sendAiMessage('s-ai', 'Custom order?');
    expect(handover.handover, isTrue);
    expect(handover.directSessionId, 's-direct');
    expect(handover.noticeMessage, 'Jawaban tidak ada di daftar penjual.');
  });

  test('escalate, switchToAi, messages, directSend, archive, rating, report bekerja tepat', () async {
    final requests = <http.Request>[];
    final service = _serviceWithMock((request) async {
      requests.add(request);
      final path = request.url.path;
      if (path.endsWith('/escalate-to-seller/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'handover': true,
            'direct_session_id': 's-direct',
            'message': 'Dialihkan.',
          }),
          200,
        );
      }
      if (path.endsWith('/switch-to-ai/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Beralih ke AI.',
            'ai_session_id': 's-ai',
            'session_type': 'ai',
          }),
          200,
        );
      }
      if (path.endsWith('/messages/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'session': {
              'id': 's-direct',
              'session_type': 'direct',
              'status': 'active',
              'handover_reason': 'manual_user',
              'origin_session_id': 's-ai',
              'is_archived_by_buyer': false,
              'is_archived_by_seller': false,
              'buyer': {'id': 1, 'email': 'b@e.com', 'name': 'Pembeli'},
              'seller': {'id': 2, 'email': 's@e.com', 'store_name': 'Toko A'},
              'product_contexts': [],
              'rating': null,
            },
            'messages': [
              {
                'id': 'msg-1',
                'sender_type': 'buyer',
                'sender_email': 'b@e.com',
                'sender_name': 'Pembeli',
                'content': 'Halo',
                'is_inherited_from_ai': true,
                'is_read': true,
                'created_at': '2026-11-19T09:55:00+00:00',
              },
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/direct-send/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': {
              'id': 'msg-2',
              'sender_type': 'seller',
              'sender_email': 's@e.com',
              'sender_name': 'Penjual',
              'content': 'Ready!',
              'is_inherited_from_ai': false,
              'is_read': false,
              'created_at': '2026-11-19T09:56:00+00:00',
            },
          }),
          200,
        );
      }
      if (path.endsWith('/archive/')) {
        return http.Response(
          jsonEncode({'status': 'success', 'is_archived': true}),
          200,
        );
      }
      if (path.endsWith('/rating/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'rating': {
              'session_id': 's-direct',
              'rating': 5,
              'feedback': 'Ramah',
              'created_at': '2026-11-19T10:00:00+00:00',
            },
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'success',
          'message': 'Laporan terkirim.',
          'report_id': 4,
        }),
        201,
      );
    });

    final escalated = await service.escalateToSeller('s-ai');
    expect(escalated.directSessionId, 's-direct');

    final switched = await service.switchToAi('s-direct');
    expect(switched.aiSessionId, 's-ai');

    final detail = await service.getSessionMessages('s-direct');
    expect(detail.isDirectSession, isTrue);
    expect(detail.messages.single.isInheritedFromAi, isTrue);

    final sent = await service.sendDirectMessage('s-direct', 'Ready!');
    expect(sent.content, 'Ready!');

    final archived = await service.toggleArchiveSession('s-direct');
    expect(archived, isTrue);

    final rating = await service.submitSessionRating(
      's-direct',
      rating: 5,
      feedback: 'Ramah',
    );
    expect(rating.rating, 5);

    final report = await service.reportUser(
      reportedUserId: 2,
      reason: 'Spam',
      sessionId: 's-direct',
    );
    expect(report.reportId, 4);
  });

  test('inbox buyer & seller serta seller settings & knowledge CRUD bekerja', () async {
    final requests = <http.Request>[];
    final service = _serviceWithMock((request) async {
      requests.add(request);
      final path = request.url.path;
      if (path == '/api/v1/chat/buyer/sessions/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'sessions': [
              {
                'id': 's-1',
                'session_type': 'ai',
                'status': 'active',
                'seller': {'id': 2, 'email': 's@e.com', 'store_name': 'Toko A'},
                'unread_count': 1,
                'is_archived': false,
                'product_contexts': [],
                'last_message': null,
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/seller/sessions/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'sessions': [
              {
                'id': 's-2',
                'status': 'active',
                'buyer': {'id': 1, 'email': 'b@e.com', 'name': 'Pembeli'},
                'unread_count': 2,
                'is_archived': false,
                'product_contexts': [],
                'last_message': {
                  'content': 'Stok ada?',
                  'sender_type': 'buyer',
                  'created_at': '2026-11-19T09:55:00+00:00',
                },
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/seller/settings/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'settings': {
              'is_auto_reply_enabled': true,
              'bot_name': 'LestariBot',
              'welcome_message': 'Halo!',
              'operating_hours_start': '09:00',
              'operating_hours_end': '18:00',
              'closed_message': 'Tutup.',
            },
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/seller/knowledge/' && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'knowledges': [
              {
                'id': 10,
                'product_id': null,
                'product_name': '',
                'question': 'Ongkir',
                'answer': 'Dihitung saat checkout.',
                'is_active': true,
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/seller/knowledge/' && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'knowledge': {
              'id': 11,
              'product_id': 'p-1',
              'product_name': 'Sabun Bambu',
              'question': 'Stok',
              'answer': 'Selalu ready.',
              'is_active': true,
            },
          }),
          201,
        );
      }
      if (path == '/api/v1/chat/seller/knowledge/10/' &&
          request.method == 'DELETE') {
        return http.Response(
          jsonEncode({'status': 'success', 'message': 'Knowledge Q&A berhasil dihapus.'}),
          200,
        );
      }
      if (path == '/api/v1/chat/seller/knowledge/10/toggle/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'id': 10,
            'is_active': false,
            'message': 'Nonaktif.',
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'success',
          'knowledge': {
            'id': 10,
            'product_id': null,
            'product_name': '',
            'question': 'Ongkir Baru',
            'answer': 'Gratis ongkir.',
            'is_active': true,
          },
        }),
        200,
      );
    });

    final buyerInbox = await service.getBuyerSessions(tab: 'belum_dibaca', search: 'Toko');
    expect(buyerInbox.single.lastMessage, isNull);
    expect(buyerInbox.single.seller?.storeName, 'Toko A');

    final sellerInbox = await service.getSellerSessions(tab: 'belum_dibalas');
    expect(sellerInbox.single.sessionType, 'direct');
    expect(sellerInbox.single.buyer?.name, 'Pembeli');

    final settings = await service.getSellerSettings();
    expect(settings.operatingHoursStart, '09:00');
    final updatedSettings = await service.updateSellerSettings(
      const SellerBotSettings(botName: 'LestariBot'),
      usePut: true,
    );
    expect(updatedSettings.botName, 'LestariBot');

    final knowledges = await service.getSellerKnowledge(productId: 'p-1');
    expect(knowledges.single.targetLabel, 'Umum Toko');

    final created = await service.createSellerKnowledge(
      question: 'Stok',
      answer: 'Selalu ready.',
      productId: 'p-1',
      productName: 'Sabun Bambu',
    );
    expect(created.id, 11);

    final detail = await service.getSellerKnowledgeDetail(10);
    expect(detail.id, 10);

    final edited = await service.updateSellerKnowledge(
      10,
      question: 'Ongkir Baru',
      clearProduct: true,
    );
    expect(edited.question, 'Ongkir Baru');

    final toggled = await service.toggleSellerKnowledge(10);
    expect(toggled.isActive, isFalse);

    final deletedMsg = await service.deleteSellerKnowledge(10);
    expect(deletedMsg, contains('dihapus'));
  });

  test('broadcast channels & messages mengurutkan pesan secara kronologis dan parse null last_message', () async {
    final service = _serviceWithMock((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/broadcast/channels/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'tab': 'semua',
            'total': 1,
            'my_channel': null,
            'other_channels': [
              {
                'id': 3,
                'name': 'Toko Ramah Lingkungan',
                'description': 'Info resmi',
                'followers_count': 12,
                'is_archived': false,
                'is_owner': false,
                'is_following': true,
                'is_added': true,
                'last_message': {'content': null, 'created_at': null},
              },
            ],
            'channels': [
              {
                'id': 3,
                'name': 'Toko Ramah Lingkungan',
                'description': 'Info resmi',
                'followers_count': 12,
                'is_archived': false,
                'is_owner': false,
                'is_following': true,
                'is_added': true,
                'last_message': {'content': null, 'created_at': null},
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/broadcast/channels/explore/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'channels': [
              {'id': 4, 'name': 'Toko B', 'followers_count': 5},
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/add/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'channel': {'id': 4, 'name': 'Toko B', 'followers_count': 5},
          }),
          200,
        );
      }
      if (path.endsWith('/follow/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'channel_id': 4,
            'is_following': true,
            'followers_count': 6,
            'message': 'Berhasil mengikuti Toko B.',
          }),
          200,
        );
      }
      if (path.endsWith('/archive/')) {
        return http.Response(
          jsonEncode({'status': 'success', 'channel_id': 4, 'is_archived': true}),
          200,
        );
      }
      if (path.endsWith('/messages/') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'channel': {'id': 3, 'name': 'Toko Ramah Lingkungan', 'followers_count': 12},
            'messages': [
              {
                'id': 2,
                'content': 'Pesan kedua (lebih baru)',
                'viewed_count': 4,
                'created_at': '2026-11-19T10:05:00+00:00',
              },
              {
                'id': 1,
                'content': 'Pesan pertama (lebih lama)',
                'viewed_count': 9,
                'created_at': '2026-11-19T09:00:00+00:00',
              },
            ],
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'success',
          'message': {
            'id': 3,
            'content': 'Promo baru',
            'viewed_count': 0,
            'created_at': '2026-11-19T11:00:00+00:00',
          },
        }),
        201,
      );
    });

    final channels = await service.getBroadcastChannels();
    expect(channels.channels.single.lastMessage, isNull);

    final explored = await service.exploreBroadcastChannels(query: 'Toko');
    expect(explored.single.id, 4);

    final added = await service.addBroadcastChannel(4);
    expect(added.id, 4);

    final followed = await service.toggleFollowBroadcastChannel(4);
    expect(followed.isFollowing, isTrue);
    expect(followed.followersCount, 6);

    final archived = await service.toggleArchiveBroadcastChannel(4);
    expect(archived, isTrue);

    final msgResult = await service.getBroadcastChannelMessages(3);
    expect(msgResult.messages.map((m) => m.id).toList(), [1, 2]);

    final createdMsg = await service.sendBroadcastMessage(3, 'Promo baru', useAlias: true);
    expect(createdMsg.id, 3);
  });

  test('error HTTP 400 dari server diteruskan sebagai ApiException', () async {
    final service = _serviceWithMock(
      (_) async => http.Response(
        jsonEncode({'status': 'error', 'message': 'Penjual tidak ditemukan.'}),
        404,
      ),
    );

    await expectLater(
      service.startOrGetAiSession(sellerId: 999),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 404)
            .having((e) => e.message, 'message', 'Penjual tidak ditemukan.'),
      ),
    );
  });
}
