import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bhumilestari_mobile/chat/screens/buyer_channel_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_channel_room_page.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_chat_list_page.dart';
import 'package:bhumilestari_mobile/chat/screens/buyer_chat_room_page.dart';
import 'package:bhumilestari_mobile/chat/services/chat_service.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

class _MemoryTokenStore implements AuthTokenStore {
  String? token = 'buyer-token';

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

  testWidgets('BuyerChatListPage memuat sesi, filter, arsip, pencarian penjual, dan ganti mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 722);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tabsRequested = <String>[];
    var archivedCalled = false;

    final service = _chatService((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/buyer/sessions/') {
        final tab = request.url.queryParameters['tab'] ?? 'semua';
        tabsRequested.add(tab);
        return http.Response(
          jsonEncode({
            'status': 'success',
            'sessions': tab == 'belum_dibaca'
                ? []
                : [
                    {
                      'id': 's-1',
                      'session_type': 'ai',
                      'status': 'active',
                      'seller': {
                        'id': 2,
                        'email': 'seller@example.com',
                        'store_name': 'Toko Eucalpytus',
                      },
                      'unread_count': 1,
                      'is_archived': false,
                      'product_contexts': [],
                      'last_message': {
                        'content': 'Stok masih ada?',
                        'sender_type': 'buyer',
                        'created_at': '2026-12-07T09:00:00+07:00',
                      },
                    },
                  ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/sessions/s-1/archive/') {
        archivedCalled = true;
        return http.Response(
          jsonEncode({'status': 'success', 'is_archived': true}),
          200,
        );
      }
      if (path == '/api/v1/chat/sellers/search/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'sellers': [
              {
                'id': 5,
                'store_name': 'Toko Organik',
                'email': 'organik@example.com',
                'initial': 'O',
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/sessions/ai/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'session_id': 's-new-ai',
            'session_type': 'ai',
            'seller': {
              'id': 5,
              'email': 'organik@example.com',
              'store_name': 'Toko Organik',
              'bot_name': 'OrganikBot',
            },
            'product_contexts': [],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/sessions/s-new-ai/messages/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'session': {
              'id': 's-new-ai',
              'session_type': 'ai',
              'status': 'active',
              'handover_reason': 'none',
              'is_archived_by_buyer': false,
              'is_archived_by_seller': false,
              'buyer': {'id': 1, 'email': 'b@e.com', 'name': 'Regina'},
              'seller': {'id': 5, 'email': 'o@e.com', 'store_name': 'Toko Organik'},
              'product_contexts': [],
            },
            'messages': [],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/broadcast/channels/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'tab': 'semua',
            'total': 0,
            'channels': [],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BuyerChatListPage(
          buyerName: 'Regina',
          chatService: service,
          pollingInterval: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang, Regina!'), findsOneWidget);
    expect(find.text('Toko Eucalpytus'), findsOneWidget);
    expect(find.text('Stok masih ada?'), findsOneWidget);

    // Uji arsip
    await tester.tap(find.byTooltip('Arsipkan'));
    await tester.pumpAndSettle();
    expect(archivedCalled, isTrue);

    // Uji filter Belum dibaca
    await tester.tap(find.text('Belum dibaca'));
    await tester.pumpAndSettle();
    expect(tabsRequested, contains('belum_dibaca'));
    expect(find.text('Percakapan tidak ditemukan'), findsOneWidget);

    // Uji Chat Baru -> SellerSearchSheet -> buka BuyerChatRoomPage
    await tester.tap(find.text('Chat Baru'));
    await tester.pumpAndSettle();
    expect(find.text('Cari Penjual'), findsOneWidget);
    expect(find.text('Toko Organik'), findsOneWidget);

    await tester.tap(find.text('Toko Organik'));
    await tester.pumpAndSettle();
    expect(find.text('Toko Organik'), findsOneWidget);
    expect(find.byIcon(Icons.call), findsNothing);

    // Kembali ke daftar lalu uji pop-up switcher ke Channel
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Menu Chat'), findsOneWidget);
    expect(find.text('Managemen Chat'), findsNothing);
    await tester.tap(find.text('Channel'));
    await tester.pumpAndSettle();
    expect(find.text('Channel Favoritmu'), findsOneWidget);
  });

  testWidgets('BuyerChatRoomPage mendukung kirim AI, auto-handover, konteks produk, rating, dan report', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 722);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var currentSessionType = 'ai';
    var contexts = <Map<String, dynamic>>[];
    var messages = <Map<String, dynamic>>[
      {
        'id': 'm-1',
        'sender_type': 'ai',
        'content': 'Halo, ada yang bisa saya bantu?',
        'is_read': true,
        'created_at': '2026-12-07T09:00:00+07:00',
      },
    ];
    Map<String, dynamic>? savedRating;

    final service = _chatService((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/sessions/s-ai/messages/' ||
          path == '/api/v1/chat/sessions/s-direct/messages/') {
        final activeId = path.contains('s-direct') ? 's-direct' : 's-ai';
        return http.Response(
          jsonEncode({
            'status': 'success',
            'session': {
              'id': activeId,
              'session_type': currentSessionType,
              'status': 'active',
              'handover_reason': 'none',
              'is_archived_by_buyer': false,
              'is_archived_by_seller': false,
              'buyer': {'id': 1, 'email': 'b@e.com', 'name': 'Regina'},
              'seller': {
                'id': 2,
                'email': 's@e.com',
                'store_name': 'Toko Hijau',
              },
              'product_contexts': contexts,
              'rating': savedRating,
            },
            'messages': messages,
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/sessions/s-ai/products/' &&
          request.method == 'POST') {
        contexts = [
          {'product_id': 'p-1', 'product_name': 'Sabun Bambu'},
        ];
        return http.Response(
          jsonEncode({'status': 'success', 'all_product_contexts': contexts}),
          200,
        );
      }
      if (path == '/api/v1/chat/sessions/s-ai/send/') {
        currentSessionType = 'direct';
        messages = [
          ...messages,
          {
            'id': 'm-2',
            'sender_type': 'buyer',
            'content': 'Bisa custom ukuran?',
            'is_read': true,
            'created_at': '2026-12-07T09:01:00+07:00',
          },
          {
            'id': 'm-3',
            'sender_type': 'system',
            'content': 'Pertanyaan diteruskan ke penjual.',
            'is_read': true,
            'created_at': '2026-12-07T09:01:01+07:00',
          },
        ];
        return http.Response(
          jsonEncode({
            'status': 'success',
            'handover': true,
            'direct_session_id': 's-direct',
            'reply': 'Dialihkan ke penjual.',
            'message': 'Sesi dialihkan ke penjual.',
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/sessions/s-direct/rating/') {
        savedRating = {
          'session_id': 's-direct',
          'rating': 5,
          'feedback': 'Mantap',
          'created_at': '2026-12-07T09:02:00+07:00',
        };
        return http.Response(
          jsonEncode({'status': 'success', 'rating': savedRating}),
          200,
        );
      }
      if (path == '/api/v1/chat/reports/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Laporan terkirim.',
            'report_id': 7,
          }),
          201,
        );
      }
      if (path == '/api/v1/chat/sessions/s-direct/switch-to-ai/') {
        currentSessionType = 'ai';
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Kembali ke AI.',
            'ai_session_id': 's-ai',
            'session_type': 'ai',
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BuyerChatRoomPage(
          sessionId: 's-ai',
          initialStoreName: 'Toko Hijau',
          chatService: service,
          pollingInterval: null,
          productCatalogLoader: (_) async => const [
            Produk(
              id: 'p-1',
              name: 'Sabun Bambu',
              description: 'Alami',
              seller: ProdukSeller(id: 2, storeName: 'Toko Hijau'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.call), findsNothing);
    expect(find.text('Hubungi Penjual'), findsOneWidget);

    // Tambah konteks produk via tombol +
    await tester.tap(find.byTooltip('Kelola konteks produk'));
    await tester.pumpAndSettle();
    expect(find.text('Konteks Produk'), findsOneWidget);
    await tester.tap(find.text('Lampirkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Sabun Bambu'), findsOneWidget);

    // Kirim pesan yang memicu auto-handover ke sesi direct
    await tester.enterText(find.byType(TextField).last, 'Bisa custom ukuran?');
    await tester.tap(find.byTooltip('Kirim pesan'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan diteruskan ke penjual.'), findsOneWidget);
    expect(find.text('Beri Rating'), findsOneWidget);
    expect(find.text('Beralih ke AI'), findsOneWidget);

    // Beri rating
    await tester.tap(find.text('Beri Rating'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bintang 5'));
    await tester.pump();
    await tester.tap(find.text('Beri Rating').last);
    await tester.pumpAndSettle();
    expect(find.text('Rating: ★5'), findsOneWidget);

    // Laporkan penjual
    await tester.tap(find.byTooltip('Laporkan penjual'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Tidak ramah');
    await tester.tap(find.text('Laporkan'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan terkirim.'), findsOneWidget);

    // Beralih kembali ke AI
    await tester.tap(find.text('Beralih ke AI'));
    await tester.pumpAndSettle();
    expect(find.text('Hubungi Penjual'), findsOneWidget);
  });

  testWidgets('BuyerChannelListPage & BuyerChannelRoomPage bebas chip Belum dibaca dan tanpa auto-polling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 722);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var channelMessagesGetCount = 0;
    final service = _chatService((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/broadcast/channels/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'tab': 'semua',
            'total': 1,
            'channels': [
              {
                'id': 3,
                'name': 'Channel Toko Hijau',
                'description': 'Info diskon',
                'followers_count': 12,
                'is_archived': false,
                'is_owner': false,
                'is_following': false,
                'is_added': true,
                'last_message': {'content': 'Diskon 30%', 'created_at': '2026-12-07T08:00:00+07:00'},
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/broadcast/channels/3/messages/') {
        channelMessagesGetCount++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'channel': {
              'id': 3,
              'name': 'Channel Toko Hijau',
              'followers_count': 12,
              'is_owner': false,
              'is_archived': false,
              'is_following': false,
            },
            'messages': [
              {
                'id': 2,
                'content': 'Pengumuman baru',
                'viewed_count': 1,
                'created_at': '2026-12-07T09:00:00+07:00',
              },
              {
                'id': 1,
                'content': 'Pengumuman lama',
                'viewed_count': 3,
                'created_at': '2026-12-07T08:00:00+07:00',
              },
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/chat/broadcast/channels/3/follow/') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'channel_id': 3,
            'is_following': true,
            'followers_count': 13,
            'message': 'Berhasil mengikuti Channel Toko Hijau.',
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BuyerChannelListPage(
          chatService: service,
          pollingInterval: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Diarsipkan'), findsOneWidget);
    expect(find.text('Belum dibaca'), findsNothing);
    expect(find.text('Channel Toko Hijau'), findsOneWidget);

    await tester.tap(find.text('Channel Toko Hijau'));
    await tester.pumpAndSettle();

    expect(find.byType(BuyerChannelRoomPage), findsOneWidget);
    expect(
      find.text('Anda tidak punya akses untuk mengirim pesan pada channel ini'),
      findsOneWidget,
    );
    expect(find.text('Pengumuman lama'), findsOneWidget);
    expect(find.text('Pengumuman baru'), findsOneWidget);

    // Tunggu 6 detik untuk memastikan tidak ada auto-polling yang menaikkan viewed_count.
    await tester.pump(const Duration(seconds: 6));
    expect(channelMessagesGetCount, 1);

    await tester.tap(find.text('Ikuti'));
    await tester.pumpAndSettle();
    expect(find.text('Mengikuti'), findsOneWidget);
    expect(find.text('13 followers'), findsOneWidget);
  });

  testWidgets('BuyerChatRoomPage menjalankan polling berkala, auto-prompt rating saat resolved, dan membatalkan timer saat dispose', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 722);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var pollCount = 0;
    final service = _chatService((request) async {
      final path = request.url.path;
      if (path == '/api/v1/chat/sessions/s-poll/messages/') {
        pollCount++;
        final messages = [
          {
            'id': 'm-1',
            'sender_type': 'buyer',
            'content': 'Halo',
            'is_read': true,
            'created_at': '2026-12-07T09:00:00+07:00',
          },
          if (pollCount >= 2)
            {
              'id': 'm-2',
              'sender_type': 'seller',
              'content': 'Halo kembali!',
              'is_read': true,
              'created_at': '2026-12-07T09:00:05+07:00',
            },
        ];
        return http.Response(
          jsonEncode({
            'status': 'success',
            'session': {
              'id': 's-poll',
              'session_type': 'direct',
              'status': pollCount >= 2 ? 'resolved' : 'active',
              'handover_reason': 'manual_user',
              'is_archived_by_buyer': false,
              'is_archived_by_seller': false,
              'buyer': {'id': 1, 'email': 'b@e.com', 'name': 'Regina'},
              'seller': {'id': 2, 'email': 's@e.com', 'store_name': 'Toko A'},
              'product_contexts': [],
              'rating': null,
            },
            'messages': messages,
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BuyerChatRoomPage(
          sessionId: 's-poll',
          initialStoreName: 'Toko A',
          chatService: service,
          pollingInterval: const Duration(milliseconds: 50),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();

    expect(pollCount, greaterThanOrEqualTo(2));
    expect(find.text('Halo kembali!'), findsOneWidget);
    expect(find.text('Ratingmu terhadap percakapan tadi'), findsOneWidget);

    // Ganti root widget untuk memicu dispose dan memastikan tidak ada timer tersisa.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pumpAndSettle();
  });
}
