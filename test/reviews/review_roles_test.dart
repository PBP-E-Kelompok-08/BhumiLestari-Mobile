import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/reviews/moderation.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/moderation_reports_page.dart';
import 'package:bhumilestari_mobile/reviews/screens/review_form_page.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _Tokens implements AuthTokenStore {
  _Tokens(this.token);
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async => token = value;
  @override
  Future<void> delete() async => token = null;
}

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

ApiClient client(
  String? role,
  Future<http.Response> Function(http.Request) send,
) {
  final api = ApiClient(
    tokenStore: _Tokens(role == null ? null : '$role-test-token'),
    client: MockClient(send),
  );
  addTearDown(api.close);
  return api;
}

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

const arguments = ReviewFormArguments(
  storeId: 1,
  productId: 'product-id',
  storeName: 'Toko QA',
  productName: 'Tas QA',
);

void main() {
  final protectedCalls = <String, Future<void> Function(ApiClient)>{
    'create review': (c) async {
      await ReviewService(c).create(
        storeId: 1,
        productId: 'product-id',
        rating: 5,
        comment: 'Bagus',
      );
    },
    'edit review': (c) async {
      await ReviewService(c).update(reviewId: 7, rating: 4, comment: 'Revisi');
    },
    'delete review': (c) => ReviewService(c).delete(7),
    'reply': (c) async {
      await ReviewService(c).reply(7, 'Terima kasih');
    },
    'edit reply': (c) async {
      await ReviewService(c).reply(7, 'Revisi', edit: true);
    },
    'delete reply': (c) => ReviewService(c).deleteReply(7),
    'report': (c) => ReviewService(c).report(7, 'Alasan laporan'),
    'moderation queue': (c) async {
      await ModerationService(c).list();
    },
    for (final action in ModerationAction.values)
      'moderation ${action.value}': (c) => ModerationService(c).act(4, action),
  };
  for (final entry in protectedCalls.entries) {
    test('guest cannot send ${entry.key} without a token', () async {
      var requests = 0;
      final api = client(null, (_) async {
        requests++;
        return jsonResponse({});
      });
      await expectLater(
        entry.value(api),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
      );
      expect(requests, 0);
    });
  }

  // These fixtures describe API permissions. Backend authorization is tested
  // separately using real DRF tokens, not implemented inside this MockClient.
  final roles = [
    (
      name: 'guest',
      role: null,
      owner: null,
      edit: false,
      delete: false,
      reply: false,
      old: false,
    ),
    (
      name: 'buyer own review',
      role: 'buyer',
      owner: null,
      edit: true,
      delete: true,
      reply: false,
      old: false,
    ),
    (
      name: 'buyer foreign review',
      role: 'buyer',
      owner: null,
      edit: false,
      delete: false,
      reply: false,
      old: false,
    ),
    (
      name: 'buyer expired edit window',
      role: 'buyer',
      owner: null,
      edit: false,
      delete: true,
      reply: false,
      old: false,
    ),
    (
      name: 'seller own store',
      role: 'seller',
      owner: 1,
      edit: false,
      delete: false,
      reply: false,
      old: false,
    ),
    (
      name: 'seller other store',
      role: 'seller',
      owner: 2,
      edit: false,
      delete: false,
      reply: false,
      old: false,
    ),
    (
      name: 'seller fresh reply',
      role: 'seller',
      owner: 1,
      edit: false,
      delete: false,
      reply: true,
      old: false,
    ),
    (
      name: 'seller expired reply',
      role: 'seller',
      owner: 1,
      edit: false,
      delete: false,
      reply: true,
      old: true,
    ),
    (
      name: 'admin review deletion',
      role: 'admin',
      owner: null,
      edit: false,
      delete: true,
      reply: false,
      old: false,
    ),
  ];
  for (final scenario in roles) {
    testWidgets('${scenario.name}: only permitted review actions are exposed', (
      tester,
    ) async {
      phone(tester);
      var requests = 0;
      final api = client(scenario.role, (request) async {
        requests++;
        expect(request.method, 'GET');
        expect(
          request.headers['authorization'],
          scenario.role == null ? null : 'Token ${scenario.role}-test-token',
        );
        return jsonResponse({
          'toko': {'id': 1, 'nama': 'Toko QA'},
          'ringkasan': {
            'rata_rata': 4,
            'total': 1,
            'distribusi': {'4': 1},
          },
          'count': 1,
          'next': null,
          'previous': null,
          'ulasan': [
            {
              'id': 7,
              'pembeli': 'Pembeli QA',
              'rating': 4,
              'komentar': 'Produk QA',
              'created_at': DateTime.now().toUtc().toIso8601String(),
              'produk': {'id': 'product-id', 'nama': 'Tas QA'},
              'bisa_diedit': scenario.edit,
              'bisa_dihapus': scenario.delete,
              'balasan': scenario.reply
                  ? {
                      'pesan': 'Terima kasih',
                      'created_at': DateTime.now()
                          .toUtc()
                          .subtract(Duration(days: scenario.old ? 2 : 0))
                          .toIso8601String(),
                    }
                  : null,
            },
          ],
        });
      });
      await tester.pumpWidget(
        MaterialApp(
          home: StoreReviewsPage(
            storeId: 1,
            managedStoreId: scenario.owner,
            service: ReviewService(api),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final ownStore = scenario.owner == 1;
      final menu = find.byKey(const Key('review-actions-7'));
      expect(
        find.text('Balas ulasan'),
        ownStore && !scenario.reply ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Edit balasan'),
        ownStore && scenario.reply && !scenario.old
            ? findsOneWidget
            : findsNothing,
      );
      expect(
        find.text('Hapus balasan'),
        ownStore && scenario.reply ? findsOneWidget : findsNothing,
      );
      if (scenario.edit || scenario.delete || ownStore) {
        await tester.ensureVisible(menu);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        expect(
          find.text('Edit ulasan'),
          scenario.edit ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Hapus ulasan'),
          scenario.delete ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Laporkan ulasan'),
          ownStore ? findsOneWidget : findsNothing,
        );
      } else {
        expect(menu, findsNothing);
      }
      expect(requests, 1); // Merely opening the menu never mutates data.
      expect(tester.takeException(), isNull);
    });
  }

  for (final scenario in [
    (
      role: 'buyer',
      status: 403,
      message: 'Anda hanya dapat mengulas produk yang pernah Anda beli.',
    ),
    (role: 'buyer', status: 409, message: 'Anda sudah mengulas produk ini.'),
    (
      role: 'seller',
      status: 403,
      message: 'Hanya pembeli yang dapat menulis ulasan.',
    ),
    (
      role: 'admin',
      status: 403,
      message: 'Hanya pembeli yang dapat menulis ulasan.',
    ),
    (role: 'buyer', status: 401, message: 'Token tidak valid.'),
  ]) {
    testWidgets(
      '${scenario.role} create rejection ${scenario.status}: keeps draft and shows server reason',
      (tester) async {
        phone(tester);
        var requests = 0;
        final api = client(scenario.role, (request) async {
          requests++;
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/reviews/toko/1/');
          expect(
            request.headers['authorization'],
            'Token ${scenario.role}-test-token',
          );
          expect(jsonDecode(request.body)['rating'], 4);
          return jsonResponse({'detail': scenario.message}, scenario.status);
        });
        await tester.pumpWidget(
          MaterialApp(
            home: ReviewFormPage(
              arguments: arguments,
              service: ReviewService(api),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rating-4')));
        await tester.enterText(
          find.byKey(const Key('review-comment')),
          'Draf tetap tersimpan',
        );
        final submit = find.byKey(const Key('submit-review'));
        await tester.scrollUntilVisible(
          submit,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(find.text(scenario.message), findsOneWidget);
        expect(find.text('Draf tetap tersimpan'), findsOneWidget);
        expect(find.byType(ReviewFormPage), findsOneWidget);
        expect(requests, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final role in <String?>[null, 'buyer', 'seller']) {
    testWidgets('${role ?? 'guest'} cannot operate the moderation screen', (
      tester,
    ) async {
      phone(tester);
      var requests = 0;
      final api = client(role, (_) async {
        requests++;
        return jsonResponse({'detail': 'Tidak diizinkan.'}, 403);
      });
      await tester.pumpWidget(
        MaterialApp(
          home: ModerationReportsPage(service: ModerationService(api)),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Halaman ini hanya untuk admin. Silakan login dengan akun admin.',
        ),
        findsOneWidget,
      );
      for (final action in ModerationAction.values) {
        expect(find.text(action.label), findsNothing);
      }
      expect(requests, role == null ? 0 : 1);
      expect(tester.takeException(), isNull);
    });
  }
}
