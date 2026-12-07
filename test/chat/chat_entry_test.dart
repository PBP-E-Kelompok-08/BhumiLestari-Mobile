import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bhumilestari_mobile/chat.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_router.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

class _MemoryTokenStore implements AuthTokenStore {
  String? token = 'test-token';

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

  void useMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 873);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('ChatEntryPage guest menampilkan prompt login dan mengarah ke /login', (
    tester,
  ) async {
    useMobileViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRouteNames.login: (_) => const Scaffold(
            body: Center(child: Text('Halaman Login Test')),
          ),
        },
        home: ChatEntryPage(
          userLoader: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ChatGuestView), findsOneWidget);
    expect(find.text('Masuk untuk Menggunakan Chat'), findsOneWidget);
    await tester.tap(find.text('Masuk ke Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman Login Test'), findsOneWidget);
  });

  testWidgets('ChatEntryPage buyer membuka BuyerChatListPage', (tester) async {
    useMobileViewport(tester);

    final service = ChatService(
      client: ApiClient(
        baseUrl: 'https://example.test',
        tokenStore: _MemoryTokenStore(),
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/chat/buyer/sessions/') {
            return http.Response(
              jsonEncode({'status': 'success', 'sessions': []}),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ChatEntryPage(
          chatService: service,
          pollingInterval: null,
          userLoader: () async => {
            'role': 'buyer',
            'current_name': 'Siti Pembeli',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BuyerChatListPage), findsOneWidget);
    expect(find.text('Siti Pembeli'), findsOneWidget);
  });

  testWidgets('ChatEntryPage seller membuka SellerChatListPage', (tester) async {
    useMobileViewport(tester);

    final service = ChatService(
      client: ApiClient(
        baseUrl: 'https://example.test',
        tokenStore: _MemoryTokenStore(),
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/chat/seller/sessions/') {
            return http.Response(
              jsonEncode({'status': 'success', 'sessions': []}),
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ChatEntryPage(
          chatService: service,
          pollingInterval: null,
          userLoader: () async => {
            'role': 'seller',
            'store_name': 'Toko Eucalpytus',
            'current_name': 'Budi Penjual',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SellerChatListPage), findsOneWidget);
    expect(find.text('Selamat datang, Toko Eucalpytus!'), findsOneWidget);
    expect(find.text('Budi Penjual'), findsOneWidget);
  });

  testWidgets('ChatEntryPage admin menampilkan akses terbatas dan tombol kembali ke beranda', (
    tester,
  ) async {
    useMobileViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: AppRouteNames.chat,
        routes: {
          AppRouteNames.home: (_) => const Scaffold(
            body: Center(child: Text('Beranda Utama Test')),
          ),
          AppRouteNames.chat: (_) => ChatEntryPage(
            userLoader: () async => {
              'role': 'admin',
              'username': 'admin_bhumi',
            },
          ),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ChatAdminRestrictedView), findsOneWidget);
    expect(find.text('Fitur Chat Khusus Pembeli & Penjual'), findsOneWidget);
    await tester.tap(find.text('Kembali ke Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Beranda Utama Test'), findsOneWidget);
  });

  testWidgets('AppRouter mendaftarkan ChatEntryPage untuk AppRouteNames.chat', (
    tester,
  ) async {
    Widget? resolvedWidget;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            resolvedWidget = AppRouter.routes[AppRouteNames.chat]?.call(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(resolvedWidget, isA<ChatEntryPage>());
  });
}
