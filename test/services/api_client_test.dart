import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bhumilestari_mobile/config/api_config.dart';
import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/services/auth_service.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _MemoryTokenStore implements AuthTokenStore {
  String? token;

  @override
  Future<void> delete() async => token = null;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;
}

void main() {
  const baseUrl = 'https://api.example.test';

  test('public request tidak mengirim authorization header', () async {
    final store = _MemoryTokenStore();
    final client = ApiClient(
      baseUrl: baseUrl,
      tokenStore: store,
      client: MockClient((request) async {
        expect(request.url.path, ApiEndpoints.products);
        expect(request.headers.containsKey('authorization'), isFalse);
        return http.Response(jsonEncode({'count': 0}), 200);
      }),
    );

    final response = await client.getJson(
      ApiEndpoints.products,
      authenticated: false,
    );

    expect(response, {'count': 0});
  });

  test('authenticated request mengirim token DRF', () async {
    final store = _MemoryTokenStore()..token = 'secret-token';
    final client = ApiClient(
      baseUrl: baseUrl,
      tokenStore: store,
      client: MockClient((request) async {
        expect(request.headers['authorization'], 'Token secret-token');
        return http.Response(jsonEncode({'id': 1}), 200);
      }),
    );

    await client.getJson(ApiEndpoints.profile);
  });

  test('authenticated request tanpa token ditolak sebelum dikirim', () async {
    final client = ApiClient(
      baseUrl: baseUrl,
      tokenStore: _MemoryTokenStore(),
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    await expectLater(
      client.getJson(ApiEndpoints.profile),
      throwsA(
        isA<ApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );
  });

  test('error response diterjemahkan menjadi ApiException', () async {
    final client = ApiClient(
      baseUrl: baseUrl,
      tokenStore: _MemoryTokenStore(),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'Email atau password salah!'}),
          400,
        ),
      ),
    );

    await expectLater(
      client.postJson(
        ApiEndpoints.login,
        authenticated: false,
        body: {'email': 'user@example.com', 'password': 'wrong'},
      ),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 400)
            .having(
              (error) => error.message,
              'message',
              'Email atau password salah!',
            ),
      ),
    );
  });

  test('login menyimpan token dari backend', () async {
    final store = _MemoryTokenStore();
    final service = AuthService(
      ApiClient(
        baseUrl: baseUrl,
        tokenStore: store,
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'token': 'login-token',
              'user': {'email': 'buyer@example.com', 'role': 'buyer'},
            }),
            200,
          ),
        ),
      ),
    );

    final session = await service.login(
      email: 'buyer@example.com',
      password: 'password',
    );

    expect(session.token, 'login-token');
    expect(session.user['role'], 'buyer');
    expect(store.token, 'login-token');
  });

  test('putJson dan deleteJson mendukung queryParameters serta body', () async {
    final store = _MemoryTokenStore()..token = 'secret-token';
    final requests = <http.Request>[];
    final client = ApiClient(
      baseUrl: baseUrl,
      tokenStore: store,
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode({'status': 'success'}), 200);
      }),
    );

    await client.putJson(
      ApiEndpoints.sellerChatSettings,
      body: {'bot_name': 'LestariBot'},
    );
    await client.deleteJson(
      ApiEndpoints.chatSessionProducts('sess-1'),
      queryParameters: const {'product_id': 'p-1'},
      body: {'product_id': 'p-1'},
    );

    expect(requests, hasLength(2));
    expect(requests[0].method, 'PUT');
    expect(requests[0].headers['authorization'], 'Token secret-token');
    expect(jsonDecode(requests[0].body), {'bot_name': 'LestariBot'});

    expect(requests[1].method, 'DELETE');
    expect(requests[1].url.path, '/api/v1/chat/sessions/sess-1/products/');
    expect(requests[1].url.queryParameters, {'product_id': 'p-1'});
    expect(jsonDecode(requests[1].body), {'product_id': 'p-1'});
  });

  test('error response dengan field message diterjemahkan ke ApiException', () async {
    final client = ApiClient(
      baseUrl: baseUrl,
      tokenStore: _MemoryTokenStore(),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'status': 'error', 'message': 'Akses ditolak.'}),
          403,
        ),
      ),
    );

    await expectLater(
      client.getJson(ApiEndpoints.products, authenticated: false),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 403)
            .having((error) => error.message, 'message', 'Akses ditolak.'),
      ),
    );
  });

  test('endpoint DRF modul chat terdaftar sesuai spesifikasi', () {
    const sessionId = '550e8400-e29b-41d4-a716-446655440000';

    expect(ApiEndpoints.chatSellersSearch, '/api/v1/chat/sellers/search/');
    expect(ApiEndpoints.chatAiSessions, '/api/v1/chat/sessions/ai/');
    expect(ApiEndpoints.buyerChatSessions, '/api/v1/chat/buyer/sessions/');
    expect(ApiEndpoints.sellerChatSessions, '/api/v1/chat/seller/sessions/');
    expect(ApiEndpoints.sellerChatSettings, '/api/v1/chat/seller/settings/');
    expect(ApiEndpoints.sellerChatKnowledge, '/api/v1/chat/seller/knowledge/');
    expect(ApiEndpoints.chatReports, '/api/v1/chat/reports/');
    expect(ApiEndpoints.broadcastChannels, '/api/v1/chat/broadcast/channels/');
    expect(
      ApiEndpoints.broadcastChannelsExplore,
      '/api/v1/chat/broadcast/channels/explore/',
    );

    expect(
      ApiEndpoints.chatSessionProducts(sessionId),
      '/api/v1/chat/sessions/$sessionId/products/',
    );
    expect(
      ApiEndpoints.chatSessionProductsDelete(sessionId),
      '/api/v1/chat/sessions/$sessionId/products/delete/',
    );
    expect(
      ApiEndpoints.chatSessionAiSend(sessionId),
      '/api/v1/chat/sessions/$sessionId/send/',
    );
    expect(
      ApiEndpoints.chatSessionEscalateToSeller(sessionId),
      '/api/v1/chat/sessions/$sessionId/escalate-to-seller/',
    );
    expect(
      ApiEndpoints.chatSessionSwitchToAi(sessionId),
      '/api/v1/chat/sessions/$sessionId/switch-to-ai/',
    );
    expect(
      ApiEndpoints.chatSessionMessages(sessionId),
      '/api/v1/chat/sessions/$sessionId/messages/',
    );
    expect(
      ApiEndpoints.chatSessionDirectSend(sessionId),
      '/api/v1/chat/sessions/$sessionId/direct-send/',
    );
    expect(
      ApiEndpoints.chatSessionArchive(sessionId),
      '/api/v1/chat/sessions/$sessionId/archive/',
    );
    expect(
      ApiEndpoints.chatSessionRating(sessionId),
      '/api/v1/chat/sessions/$sessionId/rating/',
    );

    expect(
      ApiEndpoints.sellerChatKnowledgeDetail(10),
      '/api/v1/chat/seller/knowledge/10/',
    );
    expect(
      ApiEndpoints.sellerChatKnowledgeToggle(10),
      '/api/v1/chat/seller/knowledge/10/toggle/',
    );

    expect(
      ApiEndpoints.broadcastChannelAdd(3),
      '/api/v1/chat/broadcast/channels/3/add/',
    );
    expect(
      ApiEndpoints.broadcastChannelFollow(3),
      '/api/v1/chat/broadcast/channels/3/follow/',
    );
    expect(
      ApiEndpoints.broadcastChannelArchive(3),
      '/api/v1/chat/broadcast/channels/3/archive/',
    );
    expect(
      ApiEndpoints.broadcastChannelMessages(3),
      '/api/v1/chat/broadcast/channels/3/messages/',
    );
    expect(
      ApiEndpoints.broadcastChannelSend(3),
      '/api/v1/chat/broadcast/channels/3/send/',
    );

    final uri = ApiConfig.buildUri(
      ApiEndpoints.buyerChatSessions,
      queryParameters: const {'tab': 'belum_dibaca', 'search': 'bambu'},
      baseUrlOverride: baseUrl,
    );
    expect(
      uri.toString(),
      'https://api.example.test/api/v1/chat/buyer/sessions/?tab=belum_dibaca&search=bambu',
    );
  });
}
