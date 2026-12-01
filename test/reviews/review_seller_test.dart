import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_text_action_dialog.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _Tokens implements AuthTokenStore {
  @override
  Future<String?> read() async => 'seller-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

Map<String, dynamic> review({Object? reply}) => {
  'id': 7,
  'pembeli': 'Pembeli',
  'rating': 4,
  'komentar': 'Komentar pembeli',
  'produk': {'id': 'product-id', 'nama': 'Tas'},
  'created_at': '2026-11-25T10:00:00Z',
  'balasan': reply,
};
http.Response response(Object data, [int code = 200]) => http.Response(
  jsonEncode(data),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
Object page(Map<String, dynamic> item) => {
  'toko': {'id': 1, 'nama': 'Toko'},
  'ringkasan': {'rata_rata': 4, 'total': 1, 'distribusi': {}},
  'count': 1,
  'next': null,
  'previous': null,
  'ulasan': [item],
};

void size(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 180, scrollable: find.byType(Scrollable).first);

void main() {
  test('seller service uses correct bodies and raw reply response', () async {
    final calls = <String>[];
    final client = ApiClient(
      tokenStore: _Tokens(),
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        expect(request.headers['authorization'], 'Token seller-token');
        if (request.url.path.endsWith('/laporan/')) {
          expect(jsonDecode(request.body), {'alasan': 'Konten tidak pantas'});
          return response({'id': 1, 'status': 'menunggu'}, 201);
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        expect(jsonDecode(request.body), {'pesan': 'Terima kasih'});
        return response(
          review(
            reply: {
              'pesan': 'Terima kasih',
              'created_at': DateTime.now().toUtc().toIso8601String(),
            },
          ),
          request.method == 'POST' ? 201 : 200,
        );
      }),
    );
    addTearDown(client.close);
    final service = ReviewService(client);
    expect((await service.reply(7, ' Terima kasih ')).reply, 'Terima kasih');
    expect(
      (await service.reply(7, 'Terima kasih', edit: true)).replyEditable,
      isTrue,
    );
    await service.deleteReply(7);
    await service.report(7, ' Konten tidak pantas ');
    expect(calls, [
      'POST /api/v1/reviews/7/balasan/',
      'PATCH /api/v1/reviews/7/balasan/',
      'DELETE /api/v1/reviews/7/balasan/',
      'POST /api/v1/reviews/7/laporan/',
    ]);
  });

  testWidgets(
    'text dialog validates reason, preserves errors and prevents double submit',
    (tester) async {
      size(tester);
      var calls = 0;
      final pending = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('Buka'),
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => ReviewTextActionDialog(
                    title: 'Laporkan Ulasan',
                    label: 'Alasan laporan',
                    submitLabel: 'Kirim Laporan',
                    minLength: 5,
                    onSubmit: (text) async {
                      calls++;
                      if (calls == 1) {
                        throw const ApiException(
                          message: 'Terlalu banyak permintaan.',
                          statusCode: 429,
                        );
                      }
                      await pending.future;
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('review-action-text')),
        'abc',
      );
      await tester.tap(find.byKey(const Key('submit-review-action')));
      await tester.pumpAndSettle();
      expect(find.text('Alasan minimal 5 karakter.'), findsOneWidget);
      expect(calls, 0);
      await tester.enterText(
        find.byKey(const Key('review-action-text')),
        'Konten tidak pantas',
      );
      await tester.tap(find.byKey(const Key('submit-review-action')));
      await tester.pumpAndSettle();
      expect(find.text('Terlalu banyak permintaan.'), findsOneWidget);
      expect(find.text('Konten tidak pantas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('submit-review-action')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('submit-review-action')));
      await tester.pump();
      expect(calls, 2);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('Buka'), findsOneWidget);
    },
  );

  testWidgets(
    'seller actions are hidden for other stores and expired replies cannot be edited',
    (tester) async {
      size(tester);
      final client = ApiClient(
        tokenStore: _Tokens(),
        client: MockClient(
          (_) async => response(
            page(
              review(
                reply: {
                  'pesan': 'Balasan lama',
                  'created_at': DateTime.now()
                      .toUtc()
                      .subtract(const Duration(days: 2))
                      .toIso8601String(),
                },
              ),
            ),
          ),
        ),
      );
      addTearDown(client.close);
      Future<void> show(int owner) => tester.pumpWidget(
        MaterialApp(
          home: StoreReviewsPage(
            key: ValueKey(owner),
            storeId: 1,
            managedStoreId: owner,
            service: ReviewService(client),
          ),
        ),
      );
      await show(2);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review-actions-7')), findsNothing);
      expect(find.text('Balas ulasan'), findsNothing);
      await show(1);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Hapus balasan'));
      expect(find.text('Edit balasan'), findsNothing);
      expect(find.text('Hapus balasan'), findsOneWidget);
    },
  );

  testWidgets('report is submitted without deleting the customer review', (
    tester,
  ) async {
    size(tester);
    var reports = 0;
    final client = ApiClient(
      tokenStore: _Tokens(),
      client: MockClient((request) async {
        if (request.method == 'POST') {
          reports++;
          return response({'id': 1, 'status': 'menunggu'}, 201);
        }
        return response(page(review()));
      }),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: StoreReviewsPage(
          storeId: 1,
          managedStoreId: 1,
          service: ReviewService(client),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('review-actions-7')));
    await tester.tap(find.byKey(const Key('review-actions-7')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laporkan ulasan'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('review-action-text')),
      'Alasan laporan yang valid',
    );
    await tester.tap(find.byKey(const Key('submit-review-action')));
    await tester.pumpAndSettle();
    expect(reports, 1);
    expect(find.text('Laporan terkirim untuk ditinjau admin.'), findsOneWidget);
    expect(find.text('Komentar pembeli'), findsOneWidget);
  });

  testWidgets('owner creates, edits and deletes a reply while review remains', (
    tester,
  ) async {
    size(tester);
    Object? reply;
    var deletes = 0;
    final client = ApiClient(
      tokenStore: _Tokens(),
      client: MockClient((request) async {
        if (request.method == 'DELETE') {
          deletes++;
          reply = null;
          return http.Response('', 204);
        }
        if (request.method == 'POST' || request.method == 'PATCH') {
          reply = {
            'pesan': jsonDecode(request.body)['pesan'],
            'created_at': DateTime.now().toUtc().toIso8601String(),
          };
          return response(
            review(reply: reply),
            request.method == 'POST' ? 201 : 200,
          );
        }
        return response(page(review(reply: reply)));
      }),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: StoreReviewsPage(
          storeId: 1,
          managedStoreId: 1,
          service: ReviewService(client),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Balas ulasan'));
    await tester.tap(find.text('Balas ulasan'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('review-action-text')),
      'Terima kasih sudah belanja',
    );
    await tester.tap(find.byKey(const Key('submit-review-action')));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Edit balasan'));
    await tester.tap(find.text('Edit balasan'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('review-action-text')))
          .controller!
          .text,
      'Terima kasih sudah belanja',
    );
    await tester.enterText(
      find.byKey(const Key('review-action-text')),
      'Sampai jumpa kembali',
    );
    await tester.tap(find.byKey(const Key('submit-review-action')));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Hapus balasan'));
    expect(find.text('Sampai jumpa kembali'), findsOneWidget);
    await tester.tap(find.text('Hapus balasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(deletes, 0);
    await tester.tap(find.text('Hapus balasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(deletes, 1);
    expect(find.text('Komentar pembeli'), findsOneWidget);
  });
}
