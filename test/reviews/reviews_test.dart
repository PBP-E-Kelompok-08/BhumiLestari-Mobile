import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class MemoryTokenStore implements AuthTokenStore {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async => token = value;
  @override
  Future<void> delete() async => token = null;
}

Map<String, dynamic> responseData({bool empty = false}) => {
  'toko': {'id': 1, 'nama': 'Toko Hijau'},
  'ringkasan': {
    'rata_rata': 5,
    'total': 1,
    'distribusi': {'5': 1, '4': 0, '3': 0, '2': 0, '1': 0},
  },
  'count': empty ? 0 : 1,
  'next': null,
  'previous': null,
  'ulasan': empty
      ? []
      : [
          {
            'id': 3,
            'pembeli': 'a****l',
            'rating': 5,
            'komentar': 'Bagus sekali',
            'created_at': '2026-11-20T10:00:00Z',
            'diedit': true,
            'produk': {
              'id': null,
              'nama': 'Tas lama',
              'status_display': 'Produk dihapus',
            },
            'foto': [],
            'jumlah_foto': 1,
            'foto_terkunci': true,
            'balasan': {'pesan': 'Terima kasih!'},
          },
        ],
};

void main() {
  test(
    'guest request preserves privacy and parses deleted product/reply',
    () async {
      final client = ApiClient(
        tokenStore: MemoryTokenStore(),
        client: MockClient((request) async {
          expect(request.headers['authorization'], isNull);
          expect(request.url.path, '/api/v1/reviews/toko/1/');
          return http.Response(jsonEncode(responseData()), 200);
        }),
      );
      addTearDown(client.close);
      final page = await ReviewService(client).list(storeId: 1);
      expect(page.average, 5.0);
      expect(page.reviews.single.photosLocked, isTrue);
      expect(page.reviews.single.productName, 'Tas lama');
      expect(page.reviews.single.reply, 'Terima kasih!');
    },
  );

  test(
    'signed-in request sends token plus pagination/product/rating filters',
    () async {
      final store = MemoryTokenStore()..token = 'test-token';
      final client = ApiClient(
        tokenStore: store,
        client: MockClient((request) async {
          expect(request.headers['authorization'], 'Token test-token');
          expect(request.url.queryParameters, {
            'page': '2',
            'urut': 'terendah',
            'produk': 'product-id',
            'rating': '2',
          });
          return http.Response(jsonEncode(responseData()), 200);
        }),
      );
      addTearDown(client.close);
      await ReviewService(client).list(
        storeId: 1,
        productId: 'product-id',
        page: 2,
        rating: 2,
        order: 'terendah',
      );
    },
  );

  testWidgets('renders store summary, masked review, locked photos and reply', (
    tester,
  ) async {
    final client = ApiClient(
      tokenStore: MemoryTokenStore(),
      client: MockClient(
        (_) async => http.Response(jsonEncode(responseData()), 200),
      ),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: StoreReviewsPage(storeId: 1, service: ReviewService(client)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Toko Hijau'), findsOneWidget);
    expect(find.text('Rating seluruh toko'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bagus sekali'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('a****l'), findsOneWidget);
    expect(find.text('Login untuk melihat 1 foto ulasan.'), findsOneWidget);
    expect(find.text('Terima kasih!'), findsOneWidget);
  });

  testWidgets('empty filtered result keeps the store-wide summary', (
    tester,
  ) async {
    final client = ApiClient(
      tokenStore: MemoryTokenStore(),
      client: MockClient(
        (_) async => http.Response(jsonEncode(responseData(empty: true)), 200),
      ),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: StoreReviewsPage(storeId: 1, service: ReviewService(client)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 ulasan toko'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Belum ada ulasan sesuai filter.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Belum ada ulasan sesuai filter.'), findsOneWidget);
  });

  testWidgets('server failure can be retried', (tester) async {
    var requests = 0;
    final client = ApiClient(
      tokenStore: MemoryTokenStore(),
      client: MockClient(
        (_) async => ++requests == 1
            ? http.Response('{"detail":"Toko tidak ditemukan."}', 404)
            : http.Response(jsonEncode(responseData(empty: true)), 200),
      ),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: StoreReviewsPage(storeId: 1, service: ReviewService(client)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Toko tidak ditemukan.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Toko Hijau'), findsOneWidget);
  });

  testWidgets(
    'load more appends, retains reviews on failure and resets on filter',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var failNext = true;
      final requests = <Uri>[];
      final client = ApiClient(
        tokenStore: MemoryTokenStore(),
        client: MockClient((request) async {
          requests.add(request.url);
          final second = request.url.queryParameters['page'] == '2';
          if (second && failNext) {
            failNext = false;
            return http.Response('{"detail":"Koneksi terputus"}', 503);
          }
          final data = responseData();
          data['count'] = 2;
          data['next'] = second ? null : '?page=2';
          if (second) {
            final reviews = data['ulasan'] as List;
            data['ulasan'] = [
              ...reviews,
              {
                ...reviews.first as Map<String, dynamic>,
                'id': 4,
                'komentar': 'Ulasan kedua',
              },
            ];
          }
          return http.Response(jsonEncode(data), 200);
        }),
      );
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: StoreReviewsPage(
            storeId: 1,
            productId: 'product-id',
            service: ReviewService(client),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StretchingOverscrollIndicator), findsNothing);
      expect(find.text('Sebelumnya'), findsNothing);
      expect(find.text('Berikutnya'), findsNothing);
      final vertical = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('load-more-reviews')),
        200,
        scrollable: vertical,
      );
      await tester.tap(find.byKey(const Key('load-more-reviews')));
      await tester.pumpAndSettle();
      expect(find.text('Koneksi terputus'), findsOneWidget);
      expect(find.byKey(const ValueKey('review-3')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Coba muat lagi'),
        120,
        scrollable: vertical,
      );
      await tester.tap(find.text('Coba muat lagi'));
      await tester.pumpAndSettle();
      expect(requests.map((uri) => uri.queryParameters['page']), [
        '1',
        '2',
        '2',
      ]);
      expect(find.text('Format data ulasan tidak sesuai.'), findsNothing);
      expect(find.text('Koneksi terputus'), findsNothing);
      expect(find.byKey(const ValueKey('review-3')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('review-4')),
        120,
        scrollable: vertical,
      );
      expect(find.byKey(const ValueKey('review-4')), findsOneWidget);
      expect(find.byKey(const Key('load-more-reviews')), findsNothing);
      expect(requests.last.queryParameters['produk'], 'product-id');
      await tester.drag(
        find.byKey(const Key('store-reviews-scroll')),
        const Offset(0, 1500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('review-rating-5')));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['page'], '1');
      expect(requests.last.queryParameters['rating'], '5');
      expect(find.byKey(const ValueKey('review-4')), findsNothing);
      await tester.tap(find.byKey(const Key('review-sort')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rating tertinggi'));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters, {
        'page': '1',
        'urut': 'tertinggi',
        'rating': '5',
        'produk': 'product-id',
      });
    },
  );

  testWidgets('changing filters ignores a late load-more response', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var moreRequests = 0;
    final client = ApiClient(
      tokenStore: MemoryTokenStore(),
      client: MockClient((request) async {
        if (request.url.queryParameters['page'] == '2') {
          moreRequests++;
          return pending.future;
        }
        final filtered = request.url.queryParameters['rating'] == '5';
        final data = responseData(empty: filtered);
        data['next'] = filtered ? null : '?page=2';
        return http.Response(jsonEncode(data), 200);
      }),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: StoreReviewsPage(storeId: 1, service: ReviewService(client)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('load-more-reviews')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('load-more-reviews')));
    await tester.pump();
    expect(moreRequests, 1);
    await tester.drag(
      find.byKey(const Key('store-reviews-scroll')),
      const Offset(0, 1200),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('review-rating-5')));
    await tester.pumpAndSettle();
    pending.complete(http.Response(jsonEncode(responseData()), 200));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada ulasan sesuai filter.'), findsOneWidget);
    expect(find.byKey(const ValueKey('review-3')), findsNothing);
  });
}
