import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/review_form_page.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _TokenStore implements AuthTokenStore {
  String? token = 'test-token';
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async => token = value;
  @override
  Future<void> delete() async => token = null;
}

const args = ReviewFormArguments(
  storeId: 1,
  productId: 'd56e48f7-dc3d-449a-ad02-233c4c7ae15f',
  productName: 'Tote Bag Plain Series',
  storeName: 'Toko Hijau',
);

http.Response savedReview() => http.Response(
  jsonEncode({
    'ulasan': {
      'id': 7,
      'pembeli': 'Pembeli',
      'rating': 5,
      'komentar': 'Bagus',
      'produk': {'nama': 'Tote Bag Plain Series'},
      'created_at': '2026-11-25T10:00:00Z',
    },
  }),
  201,
);

void main() {
  test(
    'creation sends authenticated JSON and parses response envelope',
    () async {
      final client = ApiClient(
        tokenStore: _TokenStore(),
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/reviews/toko/1/');
          expect(request.headers['authorization'], 'Token test-token');
          expect(jsonDecode(request.body), {
            'produk_id': args.productId,
            'rating': 5,
            'komentar': 'Bagus',
          });
          return savedReview();
        }),
      );
      addTearDown(client.close);
      final review = await ReviewService(client).create(
        storeId: 1,
        productId: args.productId,
        rating: 5,
        comment: ' Bagus ',
      );
      expect(review.id, 7);
    },
  );

  test('guest submission never reaches the server', () async {
    final client = ApiClient(
      tokenStore: _TokenStore()..token = null,
      client: MockClient((_) async {
        fail('Guest must not submit');
      }),
    );
    addTearDown(client.close);
    expect(
      ReviewService(
        client,
      ).create(storeId: 1, productId: args.productId, rating: 5, comment: ''),
      throwsA(isA<ApiException>()),
    );
  });

  testWidgets('rating is required and failed request preserves the draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var requests = 0;
    final client = ApiClient(
      tokenStore: _TokenStore(),
      client: MockClient((_) async {
        requests++;
        return http.Response(
          '{"detail":"Anda sudah mengulas produk ini."}',
          409,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewFormPage(arguments: args, service: ReviewService(client)),
      ),
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('submit-review')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('submit-review')));
    await tester.pumpAndSettle();
    expect(requests, 0);
    await tester.scrollUntilVisible(
      find.byKey(const Key('rating-4')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Pilih rating 1–5 pohon terlebih dahulu.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('rating-4')));
    await tester.tap(find.byKey(const Key('rating-4')));
    await tester.enterText(
      find.byKey(const Key('review-comment')),
      'Komentar tetap ada',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('submit-review')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('submit-review')));
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(find.text('Anda sudah mengulas produk ini.'), findsOneWidget);
    expect(find.text('Komentar tetap ada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pending request prevents duplicate submissions and returns saved review',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pending = Completer<http.Response>();
      var requests = 0;
      final client = ApiClient(
        tokenStore: _TokenStore(),
        client: MockClient((_) {
          requests++;
          return pending.future;
        }),
      );
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final result = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReviewFormPage(
                        arguments: args,
                        service: ReviewService(client),
                      ),
                    ),
                  );
                  expect(result.id, 7);
                },
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka form'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rating-5')));
      await tester.scrollUntilVisible(
        find.byKey(const Key('submit-review')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('submit-review')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('submit-review')));
      await tester.pump();
      expect(requests, 1);
      pending.complete(savedReview());
      await tester.pumpAndSettle();
      expect(find.text('Buka form'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
