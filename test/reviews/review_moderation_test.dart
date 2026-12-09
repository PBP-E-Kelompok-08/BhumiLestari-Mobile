import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/main_reviews_preview.dart' as preview;
import 'package:bhumilestari_mobile/reviews/moderation.dart';
import 'package:bhumilestari_mobile/reviews/screens/moderation_reports_page.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _Tokens implements AuthTokenStore {
  @override
  Future<String?> read() async => 'admin-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

Map<String, dynamic> report({String status = 'menunggu'}) => {
  'id': 4,
  'pelapor': {'id': 2, 'nama': 'Pemilik toko'},
  'alasan': 'Konten tidak pantas',
  'status': status,
  'status_display': status,
  'created_at': '2026-11-25T10:00:00Z',
  'ulasan': {
    'id': 7,
    'pembeli': 'a****l',
    'rating': 4,
    'komentar': 'Komentar pembeli',
    'created_at': '2026-11-24T10:00:00Z',
    'toko': {'id': 1, 'nama': 'Toko Hijau'},
    'produk': {'id': null, 'nama': 'Produk lama'},
    'disembunyikan': status == 'diterima',
  },
};
Map<String, dynamic> page({
  String status = 'menunggu',
  bool empty = false,
  bool next = false,
}) => {
  'count': empty ? 0 : 1,
  'next': next ? 'next' : null,
  'previous': null,
  'laporan': empty ? [] : [report(status: status)],
};
http.Response response(Object data, [int code = 200]) => http.Response(
  jsonEncode(data),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
ModerationService service(
  Future<http.Response> Function(http.Request) handler,
) {
  final client = ApiClient(tokenStore: _Tokens(), client: MockClient(handler));
  addTearDown(client.close);
  return ModerationService(client);
}

void size(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> openReport(WidgetTester tester) async {
  await tester.tap(find.byType(ExpansionTile));
  await tester.pumpAndSettle();
}

Future<void> actionButton(WidgetTester tester, String action) async {
  final button = find.byKey(Key('moderate-4-$action'));
  await tester.scrollUntilVisible(
    button,
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'admin footer stays visible during loading empty error and retry',
    (tester) async {
      size(tester);
      GoogleFonts.config.allowRuntimeFetching = false;
      final pending = Completer<http.Response>();
      var calls = 0;
      final api = service((_) async {
        calls++;
        if (calls == 1) return pending.future;
        if (calls == 2) return response({'detail': 'Server sibuk'}, 503);
        return response(page(empty: true));
      });
      await tester.pumpWidget(
        MaterialApp(
          home: ModerationReportsPage(
            service: api,
            showNavigation: true,
            profileLabel: 'Admin QA',
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Moderasi'), findsOneWidget);
      expect(find.text('Admin QA'), findsOneWidget);
      expect(
        tester
            .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
            .currentIndex,
        1,
      );
      pending.complete(response(page(empty: true)));
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada laporan pada status ini.'), findsOneWidget);
      expect(find.text('Halaman 1'), findsNothing);
      expect(find.text('Sebelumnya'), findsNothing);
      expect(find.text('Berikutnya'), findsNothing);
      await tester.tap(find.text('Moderasi'));
      await tester.pumpAndSettle();
      expect(find.text('Server sibuk'), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('0 laporan'), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'admin moves report moderation report moderation without losing footer',
    (tester) async {
      size(tester);
      GoogleFonts.config.allowRuntimeFetching = false;
      final api = service((_) async => response(page(empty: true)));
      Widget reportScreen() => const Scaffold(
        body: Text('Laporan tujuan'),
        bottomNavigationBar: AppBottomNavigationBar(
          role: AppUserRole.admin,
          currentRoute: AppRouteNames.salesReport,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: reportScreen(),
          routes: {
            AppRouteNames.reviewModeration: (_) =>
                ModerationReportsPage(service: api, showNavigation: true),
            AppRouteNames.salesReport: (_) => reportScreen(),
          },
        ),
      );
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Moderasi'));
        await tester.pumpAndSettle();
        expect(find.text('Moderasi Ulasan'), findsOneWidget);
        expect(find.byType(BottomNavigationBar), findsOneWidget);
        expect(
          tester
              .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
              .currentIndex,
          1,
        );
        await tester.tap(find.text('Lap. Penjualan'));
        await tester.pumpAndSettle();
        expect(find.text('Laporan tujuan'), findsOneWidget);
        expect(
          tester
              .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
              .currentIndex,
          2,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );
  test('moderation uses authenticated list and correct PATCH action, including 204', () async {
    final calls = <String>[];
    final api = service((request) async {
      expect(request.headers['authorization'], 'Token admin-token');
      calls.add('${request.method} ${request.url.path}');
      if (request.method == 'GET') {
        expect(request.url.queryParameters, {'status': 'semua', 'page': '2'});
        return response(page());
      }
      expect(request.url.path, '/api/v1/reviews/laporan/4/');
      final action = jsonDecode(request.body)['aksi'];
      return action == 'hapus' ? http.Response('', 204) : response(report());
    });
    final data = await api.list(status: 'semua', page: 2);
    expect(data.reports.single.storeName, 'Toko Hijau');
    expect(data.reports.single.review.productId, isNull);
    for (final action in ModerationAction.values) {
      await api.act(4, action);
    }
    expect(calls, [
      'GET /api/v1/reviews/laporan/',
      for (var i = 0; i < 3; i++) 'PATCH /api/v1/reviews/laporan/4/',
    ]);
  });

  testWidgets('non-admin sees permission message and no moderation actions', (
    tester,
  ) async {
    final api = service(
      (_) async => response({'detail': 'Tidak diizinkan.'}, 403),
    );
    await tester.pumpWidget(
      MaterialApp(home: ModerationReportsPage(service: api)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('hanya untuk admin'), findsOneWidget);
    expect(find.byType(ExpansionTile), findsNothing);
    expect(find.text('Hapus ulasan'), findsNothing);
  });

  testWidgets(
    'failed load can retry, pagination and status filter reset page',
    (tester) async {
      final queries = <Map<String, String>>[];
      final api = service((request) async {
        queries.add(request.url.queryParameters);
        if (queries.length == 1) {
          return response({'detail': 'Server sibuk'}, 503);
        }
        return response(page(next: request.url.queryParameters['page'] == '1'));
      });
      await tester.pumpWidget(
        MaterialApp(home: ModerationReportsPage(service: api)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Berikutnya'));
      await tester.pumpAndSettle();
      expect(queries.last['page'], '2');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua').last);
      await tester.pumpAndSettle();
      expect(queries.last, {'page': '1', 'status': 'semua'});
    },
  );

  testWidgets('processed report is read only and shows hidden state', (
    tester,
  ) async {
    final api = service((_) async => response(page(status: 'diterima')));
    await tester.pumpWidget(
      MaterialApp(home: ModerationReportsPage(service: api)),
    );
    await tester.pumpAndSettle();
    await openReport(tester);
    expect(find.text('Ulasan disembunyikan dari publik.'), findsOneWidget);
    expect(find.text('Tolak laporan'), findsNothing);
    expect(find.text('Hapus ulasan'), findsNothing);
  });

  testWidgets('cancel sends nothing; confirm sends once and reloads queue', (
    tester,
  ) async {
    size(tester);
    var patches = 0;
    final pending = Completer<http.Response>();
    final api = service((request) async {
      if (request.method == 'PATCH') {
        patches++;
        expect(jsonDecode(request.body), {'aksi': 'terima'});
        return pending.future;
      }
      return response(page(empty: patches > 0));
    });
    await tester.pumpWidget(
      MaterialApp(home: ModerationReportsPage(service: api)),
    );
    await tester.pumpAndSettle();
    await openReport(tester);
    await actionButton(tester, 'terima');
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(patches, 0);
    await actionButton(tester, 'terima');
    await tester.tap(find.byKey(const Key('confirm-moderation')));
    await tester.pumpAndSettle();
    final button = tester.widget<OutlinedButton>(
      find.byKey(const Key('moderate-4-terima')),
    );
    expect(button.onPressed, isNull);
    expect(patches, 1);
    pending.complete(response(report(status: 'diterima')));
    await tester.pumpAndSettle();
    expect(find.text('0 laporan'), findsOneWidget);
    expect(find.byType(ExpansionTile), findsNothing);
  });

  testWidgets('stale report conflict reloads queue and explains failure', (
    tester,
  ) async {
    size(tester);
    var stale = false;
    final api = service((request) async {
      if (request.method == 'PATCH') {
        stale = true;
        return response({'detail': 'Laporan sudah diproses admin lain.'}, 409);
      }
      return response(page(empty: stale));
    });
    await tester.pumpWidget(
      MaterialApp(home: ModerationReportsPage(service: api)),
    );
    await tester.pumpAndSettle();
    await openReport(tester);
    await actionButton(tester, 'hapus');
    await tester.tap(find.byKey(const Key('confirm-moderation')));
    await tester.pumpAndSettle();
    expect(find.text('Laporan sudah diproses admin lain.'), findsOneWidget);
    expect(find.text('0 laporan'), findsOneWidget);
  });

  for (final action in ModerationAction.values) {
    testWidgets(
      'demo seller report → admin ${action.value} → public visibility',
      (tester) async {
        size(tester);
        final session = preview.createReviewPreviewSession();
        addTearDown(session.$1.client.close);
        await tester.runAsync(() async {
          session.$2(true);
          await session.$1.report(1, 'Konten tidak pantas');
          await expectLater(
            ModerationService(session.$1.client).list(),
            throwsA(isA<ApiException>()),
          );
        });
        Set<int>? removed;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    removed = await session.$3(context);
                  },
                  child: const Text('Admin'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Admin'));
        await tester.pumpAndSettle();
        await openReport(tester);
        final button = find.byKey(Key('moderate-1-${action.value}'));
        await tester.scrollUntilVisible(
          button,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm-moderation')));
        // The demo PATCH has simulated latency before the reload starts.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(find.text('0 laporan'), findsOneWidget);
        // Processed reports remain inspectable, except permanent deletion cascades.
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Semua').last);
        await tester.pumpAndSettle();
        expect(
          find.byType(ExpansionTile),
          action == ModerationAction.delete ? findsNothing : findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          removed,
          action == ModerationAction.reject ? isEmpty : contains(1),
        );
        await tester.runAsync(() async {
          session.$2(false);
          final data = await session.$1.list(storeId: 1);
          expect(data.total, action == ModerationAction.reject ? 12 : 11);
          expect(
            data.reviews.any((review) => review.id == 1),
            action == ModerationAction.reject,
          );
        });
      },
    );
  }
}
