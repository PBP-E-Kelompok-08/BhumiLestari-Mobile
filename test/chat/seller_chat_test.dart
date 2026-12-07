import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bhumilestari_mobile/chat/screens/seller_channel_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_channel_room_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_chat_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/seller_chat_room_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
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

ChatService _chatService(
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

  testWidgets('SellerChatListPage mendukung 4 tab, pop-up 3 mode, dan arsip', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 722);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tabsRequested = <String>[];
    final service = _chatService((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/seller/sessions/') {
        final tab = request.url.queryParameters['tab'] ?? 'semua';
        tabsRequested.add(tab);
        return http.Response(
          jsonEncode({
            'status': 'success',
            'sessions': [
              {
                'id': 's-seller-1',
                'status': 'active',
                'buyer': {
                  'id': 11,
                  'email': 'beni@example.com',
                  'name': 'Beni Hirota',
                },
                'unread_count': 1,
                'is_archived': false,
                'product_contexts': [],
                'last_message': {
                  'content': 'Apakah stok masih ada?',
                  'sender_type': 'buyer',
                  'created_at': '2026-12-07T09:00:00+07:00',
                },
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/broadcast/channels/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'tab': 'semua',
            'total': 1,
            'my_channel': {
              'id': 9,
              'name': 'Channel Toko Eucalpytus',
              'description': 'Resmi',
              'followers_count': 30,
              'is_archived': false,
              'is_owner': true,
              'is_following': false,
              'is_added': false,
              'last_message': {'content': null, 'created_at': null},
            },
            'other_channels': [],
            'channels': [],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: SellerChatListPage(
          storeName: 'Toko Eucalpytus',
          chatService: service,
          pollingInterval: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang, Toko Eucalpytus!'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Belum dibaca'), findsOneWidget);
    expect(find.text('Belum dibalas'), findsOneWidget);
    expect(find.text('Diarsipkan'), findsOneWidget);
    expect(find.text('Beni Hirota'), findsOneWidget);

    await tester.tap(find.text('Belum dibalas'));
    await tester.pumpAndSettle();
    expect(tabsRequested, contains('belum_dibalas'));

    // Pop-up mode penjual punya 3 opsi
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Chat Biasa'), findsOneWidget);
    expect(find.text('Channel'), findsOneWidget);
    expect(find.text('Managemen Chat'), findsOneWidget);

    await tester.tap(find.text('Channel'));
    await tester.pumpAndSettle();
    expect(find.byType(SellerChannelListPage), findsOneWidget);
    expect(find.text('Channel Toko Eucalpytus'), findsOneWidget);
  });

  testWidgets('SellerChatRoomPage mengirim balasan direct, menampilkan konteks produk, dan Laporkan Pembeli', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 722);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final messages = <Map<String, dynamic>>[
      {
        'id': 'm-1',
        'sender_type': 'buyer',
        'sender_name': 'Beni Hirota',
        'content': 'Halo kak, kapan dikirim?',
        'is_read': true,
        'created_at': '2026-12-07T09:00:00+07:00',
      },
    ];
    String? reportedReason;

    final service = _chatService((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/sessions/s-direct/messages/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'session': {
              'id': 's-direct',
              'session_type': 'direct',
              'status': 'active',
              'handover_reason': 'manual_user',
              'is_archived_by_buyer': false,
              'is_archived_by_seller': false,
              'buyer': {'id': 11, 'email': 'b@e.com', 'name': 'Beni Hirota'},
              'seller': {'id': 2, 'email': 's@e.com', 'store_name': 'Toko A'},
              'product_contexts': [
                {'product_id': 'p-1', 'product_name': 'Sikat Siwak'},
              ],
            },
            'messages': messages,
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/sessions/s-direct/direct-send/') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final msg = {
          'id': 'm-2',
          'sender_type': 'seller',
          'sender_name': 'Toko A',
          'content': body['content'],
          'is_read': false,
          'created_at': '2026-12-07T09:01:00+07:00',
        };
        messages.add(msg);
        return http.Response(
          jsonEncode({'status': 'success', 'message': msg}),
          200,
        );
      }
      if (path == '/api/v1/chat/reports/') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        reportedReason = body['reason'] as String?;
        expect(body['reported_user_id'], 11);
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Laporan terkirim.',
            'report_id': 9,
          }),
          201,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: SellerChatRoomPage(
          sessionId: 's-direct',
          initialBuyerName: 'Beni Hirota',
          chatService: service,
          pollingInterval: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.call), findsNothing);
    expect(find.text('Sikat Siwak'), findsOneWidget);
    expect(find.text('Halo kak, kapan dikirim?'), findsOneWidget);
    expect(find.text('Laporkan Pembeli'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Dikirim hari ini ya!');
    await tester.tap(find.byTooltip('Kirim pesan'));
    await tester.pumpAndSettle();
    expect(find.text('Dikirim hari ini ya!'), findsOneWidget);

    await tester.tap(find.text('Laporkan Pembeli'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Kata-kata kasar');
    await tester.tap(find.text('Laporkan'));
    await tester.pumpAndSettle();
    expect(reportedReason, 'Kata-kata kasar');
    expect(find.text('Laporan terkirim.'), findsOneWidget);
  });

  testWidgets('SellerChannelRoomPage mengirim siaran baru dan menampilkan viewed_count', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 722);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final announcements = <Map<String, dynamic>>[
      {
        'id': 1,
        'content': 'Promo lama',
        'viewed_count': 14,
        'created_at': '2026-12-07T08:00:00+07:00',
      },
    ];

    final service = _chatService((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/broadcast/channels/9/messages/' &&
          request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'channel': {
              'id': 9,
              'name': 'Channel Toko Eucalpytus',
              'followers_count': 30,
              'is_owner': true,
              'is_archived': false,
              'is_following': false,
            },
            'messages': announcements,
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/broadcast/channels/9/messages/' &&
          request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final msg = {
          'id': 2,
          'content': body['content'],
          'viewed_count': 0,
          'created_at': '2026-12-07T10:00:00+07:00',
        };
        announcements.insert(0, msg);
        return http.Response(
          jsonEncode({'status': 'success', 'message': msg}),
          201,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: SellerChannelRoomPage(
          channelId: 9,
          initialChannelName: 'Channel Toko Eucalpytus',
          chatService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('30 followers'), findsOneWidget);
    expect(find.text('Promo lama'), findsOneWidget);
    expect(find.text('14 dilihat'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Flash sale malam ini!');
    await tester.tap(find.byTooltip('Kirim pesan'));
    await tester.pumpAndSettle();

    expect(find.text('Flash sale malam ini!'), findsOneWidget);
    expect(find.text('0 dilihat'), findsOneWidget);
  });
}
