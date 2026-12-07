import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bhumilestari_mobile/chat/screens/seller_chat_management_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

class _MemoryTokenStore implements AuthTokenStore {
  String? token = 'seller-token';

  @override
  Future<void> delete() async => token = null;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    UserSession.user = null;
  });

  tearDown(() {
    UserSession.user = null;
  });

  testWidgets('SellerChatManagementPage mengelola sambutan, jam operasional, dan CRUD kata kunci', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 873);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var settings = {
      'is_auto_reply_enabled': true,
      'bot_name': 'EucalypBot',
      'welcome_message': 'Selamat datang!',
      'operating_hours_start': '08:00',
      'operating_hours_end': '19:00',
      'closed_message': 'Toko tutup.',
    };
    final knowledges = <Map<String, dynamic>>[
      {
        'id': 1,
        'product_id': null,
        'product_name': '',
        'question': 'Ongkir',
        'answer': 'Ongkir dihitung saat checkout.',
        'is_active': true,
      },
    ];

    final service = ChatService(
      client: ApiClient(
        baseUrl: 'https://api.example.test',
        tokenStore: _MemoryTokenStore(),
        client: MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/v1/chat/seller/settings/' &&
              request.method == 'GET') {
            return http.Response(
              jsonEncode({'status': 'success', 'settings': settings}),
              200,
            );
          }
          if (path == '/api/v1/chat/seller/settings/' &&
              request.method == 'PATCH') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            settings = {...settings, ...body};
            return http.Response(
              jsonEncode({'status': 'success', 'settings': settings}),
              200,
            );
          }
          if (path == '/api/v1/chat/seller/knowledge/' &&
              request.method == 'GET') {
            return http.Response(
              jsonEncode({'status': 'success', 'knowledges': knowledges}),
              200,
            );
          }
          if (path == '/api/v1/chat/seller/knowledge/' &&
              request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final created = {
              'id': 2,
              'product_id': body['product_id'],
              'product_name': body['product_name'] ?? '',
              'question': body['question'],
              'answer': body['answer'],
              'is_active': true,
            };
            knowledges.insert(0, created);
            return http.Response(
              jsonEncode({'status': 'success', 'knowledge': created}),
              201,
            );
          }
          if (path == '/api/v1/chat/seller/knowledge/2/' &&
              request.method == 'PATCH') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final updated = {...knowledges.first, ...body};
            knowledges[0] = updated;
            return http.Response(
              jsonEncode({'status': 'success', 'knowledge': updated}),
              200,
            );
          }
          if (path == '/api/v1/chat/seller/knowledge/2/toggle/') {
            knowledges[0]['is_active'] = !(knowledges[0]['is_active'] as bool);
            return http.Response(
              jsonEncode({
                'status': 'success',
                'id': 2,
                'is_active': knowledges[0]['is_active'],
                'message': 'Status diperbarui.',
              }),
              200,
            );
          }
          if (path == '/api/v1/chat/seller/knowledge/2/' &&
              request.method == 'DELETE') {
            knowledges.removeWhere((item) => item['id'] == 2);
            return http.Response(
              jsonEncode({'status': 'success', 'message': 'Kata kunci dihapus.'}),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SellerChatManagementPage(
          storeName: 'Toko Eucalpytus',
          chatService: service,
          pollingInterval: null,
          sellerProductsLoader: () async => const [
            Produk(id: 'p-1', name: 'Sabun Bambu', description: 'Alami'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Managemen Chat'), findsOneWidget);
    expect(find.text('08.00'), findsOneWidget);
    expect(find.text('19.00'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'LestariBot');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(settings['bot_name'], 'LestariBot');
    expect(find.text('Pengaturan bot berhasil disimpan.'), findsOneWidget);

    // Pindah ke tab Balasan Kata Kunci
    await tester.tap(find.text('Balasan Kata Kunci'));
    await tester.pumpAndSettle();
    expect(find.text('Ongkir'), findsOneWidget);

    // Tambah kata kunci baru
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Stok');
    await tester.enterText(fields.at(1), 'Stok selalu diperbarui.');
    await tester.tap(find.text('Tambah balasan'));
    await tester.pumpAndSettle();
    expect(find.text('Stok'), findsOneWidget);

    // Edit kata kunci pertama (Stok)
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    final dialogQuestionField = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogQuestionField.first, 'Stok Ready');
    await tester.tap(find.text('Simpan').last);
    await tester.pumpAndSettle();
    expect(knowledges.first['question'], 'Stok Ready');
    expect(find.text('Stok Ready'), findsOneWidget);

    // Toggle switch kartu kata kunci
    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    expect(knowledges.first['is_active'], isFalse);

    // Hapus kata kunci pertama
    await tester.tap(find.text('Hapus').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
    expect(find.text('Stok Ready'), findsNothing);
  });
}
