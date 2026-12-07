import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/reviews/review.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/review_form_page.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_card.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _Tokens implements AuthTokenStore {
  @override
  Future<String?> read() async => 'management-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

Map<String, dynamic> reviewData({bool mine = true, bool editable = true}) => {
  'id': 7,
  'pembeli': 'Pembeli',
  'rating': 4,
  'komentar': 'Komentar awal',
  'produk': {'id': 'product-id', 'nama': 'Tote Bag'},
  'created_at': '2026-11-25T10:00:00Z',
  'foto': [],
  'jumlah_foto': 1,
  'milik_saya': mine,
  'bisa_diedit': editable && mine,
  'bisa_dihapus': mine,
};
http.Response jsonResponse(Object data, {int status = 200}) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void mobileSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  test('update and delete use authenticated detail endpoint', () async {
    final client = ApiClient(
      tokenStore: _Tokens(),
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/reviews/7/');
        expect(request.headers['authorization'], 'Token management-token');
        if (request.method == 'PATCH') {
          expect(jsonDecode(request.body), {'rating': 5, 'komentar': 'Baru'});
          return jsonResponse({
            'ulasan': {
              ...reviewData(),
              'rating': 5,
              'komentar': 'Baru',
              'diedit': true,
            },
          });
        }
        expect(request.method, 'DELETE');
        return http.Response('', 204);
      }),
    );
    addTearDown(client.close);
    final service = ReviewService(client);
    final result = await service.update(
      reviewId: 7,
      rating: 5,
      comment: ' Baru ',
    );
    expect(result.edited, isTrue);
    expect(result.canEdit, isTrue);
    await service.delete(7);
  });

  testWidgets('management menu follows server permissions', (tester) async {
    Future<void> show(Map<String, dynamic> data) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReviewCard(
            review: StoreReview.fromJson(data),
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );
    await show(reviewData(mine: false));
    expect(find.byKey(const Key('review-actions-7')), findsNothing);
    await show(reviewData(editable: false));
    await tester.tap(find.byKey(const Key('review-actions-7')));
    await tester.pumpAndSettle();
    expect(find.text('Edit ulasan'), findsNothing);
    expect(find.text('Hapus ulasan'), findsOneWidget);
  });

  testWidgets('edit prefills draft, preserves it on 403 and retries', (
    tester,
  ) async {
    mobileSize(tester);
    var calls = 0;
    final client = ApiClient(
      tokenStore: _Tokens(),
      client: MockClient((request) async {
        calls++;
        expect(request.method, 'PATCH');
        final body = jsonDecode(request.body);
        expect(body['rating'], 5);
        expect(body['komentar'], 'Komentar baru');
        if (calls == 1) {
          return jsonResponse({
            'detail': 'Ulasan tidak dapat diedit.',
          }, status: 403);
        }
        return jsonResponse({
          'ulasan': {
            ...reviewData(),
            'rating': 5,
            'komentar': 'Komentar baru',
            'diedit': true,
          },
        });
      }),
    );
    addTearDown(client.close);
    StoreReview? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              child: const Text('Buka edit'),
              onPressed: () async {
                saved = await Navigator.of(context).push<StoreReview>(
                  MaterialPageRoute(
                    builder: (_) => ReviewFormPage(
                      arguments: const ReviewFormArguments(
                        storeId: 1,
                        productId: 'product-id',
                        storeName: 'Toko',
                        productName: 'Tote Bag',
                      ),
                      initialReview: StoreReview.fromJson(reviewData()),
                      service: ReviewService(client),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Ulasan'), findsOneWidget);
    expect(find.text('Komentar awal'), findsOneWidget);
    expect(find.byKey(const Key('pick-review-photos')), findsNothing);
    await tester.tap(find.byKey(const Key('rating-5')));
    await tester.enterText(
      find.byKey(const Key('review-comment')),
      'Komentar baru',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('submit-review')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('submit-review')));
    await tester.pumpAndSettle();
    expect(find.text('Ulasan tidak dapat diedit.'), findsOneWidget);
    expect(find.text('Komentar baru'), findsOneWidget);
    await tester.tap(find.byKey(const Key('submit-review')));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(saved?.comment, 'Komentar baru');
    expect(find.text('Buka edit'), findsOneWidget);
  });

  testWidgets(
    'delete cancellation, failure and confirmed success reload the list',
    (tester) async {
      mobileSize(tester);
      var deleted = false;
      var deleteCalls = 0;
      var changes = 0;
      final client = ApiClient(
        tokenStore: _Tokens(),
        client: MockClient((request) async {
          if (request.method == 'DELETE') {
            deleteCalls++;
            if (deleteCalls == 1) {
              return jsonResponse({
                'detail': 'Gagal menghapus. Coba lagi.',
              }, status: 500);
            }
            deleted = true;
            return http.Response('', 204);
          }
          return jsonResponse({
            'toko': {'id': 1, 'nama': 'Toko'},
            'ringkasan': {
              'rata_rata': deleted ? 0 : 4,
              'total': deleted ? 0 : 1,
              'distribusi': {},
            },
            'count': deleted ? 0 : 1,
            'next': null,
            'previous': null,
            'ulasan': deleted ? [] : [reviewData()],
          });
        }),
      );
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: StoreReviewsPage(
            storeId: 1,
            service: ReviewService(client),
            onReviewChanged: (id, review) {
              expect(id, 7);
              expect(review, isNull);
              changes++;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> openDelete() async {
        await tester.scrollUntilVisible(
          find.byKey(const Key('review-actions-7')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('review-actions-7')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus ulasan'));
        await tester.pumpAndSettle();
      }

      await openDelete();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(deleteCalls, 0);
      await openDelete();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(deleteCalls, 1);
      expect(changes, 0);
      expect(find.text('Gagal menghapus. Coba lagi.'), findsOneWidget);
      await openDelete();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(deleteCalls, 2);
      expect(changes, 1);
      expect(find.text('0 ulasan toko'), findsOneWidget);
      expect(find.byKey(const Key('review-actions-7')), findsNothing);
    },
  );
}
