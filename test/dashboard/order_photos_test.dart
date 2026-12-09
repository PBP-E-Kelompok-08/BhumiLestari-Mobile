import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/orders/order_service.dart';
import 'package:bhumilestari_mobile/orders/order_product_row.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_product_thumbnail.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/user/widgets/user_avatar.dart';
import 'package:bhumilestari_mobile/user/widgets/user_menu_sheet.dart';

class _Tokens implements AuthTokenStore {
  @override
  Future<String?> read() async => 'photo-token';
  @override
  Future<void> write(String value) async {}
  @override
  Future<void> delete() async {}
}

OrderLine item(String? id) => OrderLine({
  'product_id': id,
  'product_name': 'Produk $id',
  'quantity': 2,
  'price': 10000,
  'line_total': 20000,
});
OrderService service(Future<http.Response> Function(http.Request) handler) {
  final client = ApiClient(
    tokenStore: _Tokens(),
    client: MockClient((request) {
      expect(request.headers['authorization'], 'Token photo-token');
      return handler(request);
    }),
  );
  addTearDown(client.close);
  return OrderService(client);
}

http.Response photo(String id, {bool seller = true}) => http.Response(
  jsonEncode({
    seller ? 'product' : 'data': {
      'id': id,
      'name': 'Produk $id',
      'image_url': '/media/$id.png',
    },
  }),
  200,
);

void main() {
  testWidgets(
    'changing product never shows the previous item photo while loading',
    (tester) async {
      final pending = Completer<http.Response>();
      final api = service((request) async {
        if (request.url.path.endsWith('/b/')) return pending.future;
        return photo('a');
      });
      Future<void> show(String id) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OrderProductRow(item: item(id), service: api, seller: true),
          ),
        ),
      );
      await show('a');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ReviewProductThumbnail>(find.byType(ReviewProductThumbnail))
            .imageUrl,
        '/media/a.png',
      );
      await show('b');
      await tester.pump();
      expect(
        tester
            .widget<ReviewProductThumbnail>(find.byType(ReviewProductThumbnail))
            .imageUrl,
        isNull,
      );
      pending.complete(photo('b'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ReviewProductThumbnail>(find.byType(ReviewProductThumbnail))
            .imageUrl,
        '/media/b.png',
      );
    },
  );
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() => UserSession.user = null);

  testWidgets('different ordered products keep separate catalogue photos', (
    tester,
  ) async {
    final calls = <String>[];
    final api = service((request) async {
      calls.add(request.url.path);
      final id = request.url.pathSegments.where((p) => p.isNotEmpty).last;
      return photo(id);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final id in ['a', 'b', 'a'])
                OrderProductRow(item: item(id), service: api, seller: true),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final images = tester.widgetList<ReviewProductThumbnail>(
      find.byType(ReviewProductThumbnail),
    );
    expect(images.map((image) => image.imageUrl).toList(), [
      '/media/a.png',
      '/media/b.png',
      '/media/a.png',
    ]);
    expect(calls, ['/api/v1/products/mine/a/', '/api/v1/products/mine/b/']);
    expect(tester.takeException(), isNull);
  });

  test(
    'buyer photo and review share lookup; refresh reloads catalogue image',
    () async {
      var calls = 0;
      final api = service((request) async {
        calls++;
        expect(request.url.path, '/api/v1/products/a/');
        return photo('a', seller: false);
      });
      await api.product('a');
      await api.reviewProduct('a');
      expect(calls, 1);
      api.refreshProductPhotos();
      await api.product('a');
      expect(calls, 2);
    },
  );

  testWidgets(
    'deleted or unavailable products keep order information without wrong photo',
    (tester) async {
      var calls = 0;
      final api = service((_) async {
        calls++;
        return http.Response('{"detail":"Tidak ditemukan"}', 404);
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                OrderProductRow(item: item(null), service: api, seller: true),
                OrderProductRow(
                  item: item('missing'),
                  service: api,
                  seller: true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Produk missing (2)'), findsOneWidget);
      expect(
        tester
            .widgetList<ReviewProductThumbnail>(
              find.byType(ReviewProductThumbnail),
            )
            .every((image) => image.imageUrl == null),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'response for another product cannot be used as this item photo',
    () async {
      final api = service((_) async => photo('different'));
      await expectLater(api.product('a', seller: true), throwsFormatException);
    },
  );

  testWidgets(
    'account menu uses saved logo and reads the latest cached profile when reopened',
    (tester) async {
      UserSession.user = {
        'role': 'seller',
        'current_name': 'Toko QA',
        'logo_url': 'https://images.test/old.png',
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showUserMenuSheet(context),
                child: const Text('Buka akun'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka akun'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<UserAvatar>(find.byType(UserAvatar)).url,
        'https://images.test/old.png',
      );
      Navigator.pop(tester.element(find.byType(UserAvatar)));
      await tester.pumpAndSettle();
      UserSession.user = {
        'role': 'seller',
        'current_name': 'Toko QA',
        'logo_url': '/media/new.png',
      };
      await tester.tap(find.text('Buka akun'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<UserAvatar>(find.byType(UserAvatar)).url,
        '/media/new.png',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'account avatar has a safe fallback for missing and failed images',
    (tester) async {
      for (final url in <String?>[
        null,
        '',
        'https://images.test/not-found.png',
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: UserAvatar(key: ValueKey(url), url: url),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.person), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
