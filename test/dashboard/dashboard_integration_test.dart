import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/dashboard/dashboard_service.dart';
import 'package:bhumilestari_mobile/navigation/app_navigation_config.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/navigation/dashboard_route.dart';
import 'package:bhumilestari_mobile/order_list.dart';
import 'package:bhumilestari_mobile/orders/order_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/review_form_page.dart';
import 'package:bhumilestari_mobile/seller_summary.dart';
import 'package:bhumilestari_mobile/seller_report.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

class _Tokens implements AuthTokenStore {
  @override
  Future<String?> read() async => 'account-token';
  @override
  Future<void> write(String value) async {}
  @override
  Future<void> delete() async {}
}

http.Response response(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
ApiClient api(Future<http.Response> Function(http.Request) handler) {
  final client = ApiClient(
    tokenStore: _Tokens(),
    client: MockClient((request) {
      expect(request.headers['authorization'], 'Token account-token');
      return handler(request);
    }),
  );
  addTearDown(client.close);
  return client;
}

Map<String, dynamic> summary({bool empty = false}) => {
  'store_id': 42,
  'store_name': 'Toko API',
  'product_count': empty ? 0 : 8,
  'order_count': empty ? 0 : 12,
  'monthly_revenue': empty ? 0 : 170000,
  'reviews': {
    'ringkasan': {'rata_rata': empty ? 0 : 4.7, 'total': empty ? 0 : 3},
  },
  'revenue_chart': [
    for (final label in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
      {
        'label': label,
        'date': '2026-12-09',
        'revenue': empty ? 0 : 10000,
        'height_percentage': empty ? 0 : 100,
        'is_highest': !empty,
      },
  ],
  'best_selling_products': empty
      ? []
      : [
          {
            'product_id': 'product-id',
            'product_name': 'Tas API',
            'units_sold': 2,
            'revenue': 30000,
          },
        ],
};
Map<String, dynamic> report(String period, {String role = 'seller'}) => {
  'role': role,
  'period': period,
  'revenue': period == 'bulanan' ? 150000 : 30000,
  'average_order_value': 15000,
  'growth': 'Belum ada pembanding',
  'best_selling_products': [],
  'reviews': {
    'kartu': [
      {'label': 'Rata-rata Rating', 'nilai': '4,7 / 5,0'},
      {'label': 'Ulasan Baru', 'nilai': 3},
      {
        'label': role == 'admin' ? 'Laporan Menunggu' : 'Perlu Dibalas',
        'nilai': 1,
      },
    ],
    'judul_tabel': role == 'admin' ? 'Rating per Toko' : 'Rating per Produk',
    'baris': [
      {'nama': 'Tas API', 'jumlah': 3, 'rata': '4,7'},
    ],
  },
};
Map<String, dynamic> order({
  int id = 7,
  String status = 'diproses',
  bool deleted = false,
}) => {
  'id': id,
  'store_name': 'Toko API',
  'recipient_name': 'Pembeli API',
  'phone': '08123456789',
  'shipping_address': 'Alamat pengiriman API',
  'shipping_method_display': 'Reguler',
  'payment_method_display': 'COD',
  'shipping_cost': 7000,
  'total_price': 27000,
  'status': status,
  'status_display': {
    'diproses': 'Diproses',
    'dikirim': 'Dikirim',
    'selesai': 'Selesai',
  }[status],
  'created_at': '2026-12-09T01:00:00Z',
  'items': [
    {
      'id': id,
      'product_id': deleted ? null : 'product-id',
      'product_name': 'Tas Pesanan $id',
      'quantity': 2,
      'price': 10000,
      'line_total': 20000,
    },
  ],
};
Object orders(List<Object> values, {bool next = false}) => {
  'count': values.length,
  'next': next ? 'next' : null,
  'summary': {'diproses': 1, 'dikirim': 2, 'selesai': 3},
  'orders': values,
};
void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    180,
    scrollable: find.byType(Scrollable).first,
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    UserSession.user = null;
  });
  tearDown(() => UserSession.user = null);

  for (final page in ['summary', 'report']) {
    testWidgets('$page fits a narrow screen with enlarged text', (
      tester,
    ) async {
      phone(tester);
      tester.view.physicalSize = const Size(320, 915);
      final service = DashboardService(
        api(
          (_) async =>
              response(page == 'summary' ? summary() : report('bulanan')),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
            child: page == 'summary'
                ? RingkasanPage(service: service)
                : LaporanPage(service: service),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('late report response cannot overwrite a newer selected period', (
    tester,
  ) async {
    phone(tester);
    final monthly = Completer<http.Response>();
    final service = DashboardService(
      api((request) async {
        if (request.url.queryParameters['period'] == 'bulanan') {
          return monthly.future;
        }
        return response(report('mingguan'));
      }),
    );
    await tester.pumpWidget(MaterialApp(home: LaporanPage(service: service)));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sales-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 hari terakhir').last);
    await tester.pumpAndSettle();
    expect(find.text('Rp. 30.000'), findsOneWidget);
    monthly.complete(response(report('bulanan')));
    await tester.pumpAndSettle();
    expect(find.text('Rp. 30.000'), findsOneWidget);
    expect(find.text('Rp. 150.000'), findsNothing);
  });

  testWidgets('buyer completion enables review only after server success', (
    tester,
  ) async {
    phone(tester);
    final pending = Completer<http.Response>();
    final service = OrderService(
      api((request) async {
        if (request.method == 'PATCH') {
          expect(jsonDecode(request.body), {'action': 'complete'});
          return pending.future;
        }
        return response({'order': order(status: 'dikirim')});
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailPage(
          orderId: 7,
          role: AppUserRole.buyer,
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('complete-order'));
    await scrollTo(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pump();
    expect(find.byKey(const Key('order-review-0')), findsNothing);
    pending.complete(response({'order': order(status: 'selesai')}));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('order-review-0')),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('order-review-0')), findsOneWidget);
  });

  test('services use authenticated dashboard/order contracts', () async {
    final calls = <String>[];
    final client = api((request) async {
      calls.add('${request.method} ${request.url.path}');
      if (request.url.path.endsWith('/summary/')) return response(summary());
      if (request.url.path.endsWith('/sales-report/')) {
        expect(request.url.queryParameters, {'period': 'mingguan'});
        return response(report('mingguan'));
      }
      if (request.url.path.endsWith('/orders/')) {
        expect(request.url.queryParameters, {'page': '2', 'status': 'dikirim'});
        return response(orders([order()]));
      }
      if (request.method == 'PATCH') {
        expect(jsonDecode(request.body), {'action': 'ship'});
        return response({'order': order(status: 'dikirim')});
      }
      return response({'order': order()});
    });
    expect((await DashboardService(client).summary()).reviewCount, 3);
    expect((await DashboardService(client).report('mingguan')).revenue, 30000);
    final service = OrderService(client);
    expect(
      (await service.list(page: 2, status: 'dikirim')).summary['selesai'],
      3,
    );
    expect((await service.detail(7)).items.single.total, 20000);
    expect((await service.changeStatus(7, 'ship')).status, 'dikirim');
    expect(calls.length, 5);
  });

  testWidgets('summary displays real values, chart and review data', (
    tester,
  ) async {
    phone(tester);
    final service = DashboardService(api((_) async => response(summary())));
    await tester.pumpWidget(MaterialApp(home: RingkasanPage(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang, Toko API!'), findsOneWidget);
    expect(find.text('Rp. 170.000'), findsOneWidget);
    await scrollTo(tester, find.text('4.7 / 5.0 · 3 ulasan'));
    expect(find.text('Toko Eco Friendly'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zero summary has honest empty states', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: RingkasanPage(
          service: DashboardService(
            api((_) async => response(summary(empty: true))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp. 0'), findsOneWidget);
    await scrollTo(
      tester,
      find.text('Belum ada produk terjual pada periode ini.'),
    );
    expect(
      find.text('Belum ada produk terjual pada periode ini.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'summary errors and malformed data can retry without sample stats',
    (tester) async {
      phone(tester);
      var requests = 0;
      final service = DashboardService(
        api((_) async {
          requests++;
          if (requests == 1) return response({'detail': 'Akses ditolak'}, 403);
          if (requests == 2) return response({'store_name': 'Tidak lengkap'});
          return response(summary());
        }),
      );
      await tester.pumpWidget(
        MaterialApp(home: RingkasanPage(service: service)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Akun ini tidak memiliki akses ke halaman ini.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Data belum dapat dimuat. Coba lagi.'), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Rp. 170.000'), findsOneWidget);
      expect(requests, 3);
    },
  );

  for (final role in [AppUserRole.seller, AppUserRole.admin]) {
    testWidgets(
      '${role.name} report switches periods and keeps rating consistent',
      (tester) async {
        phone(tester);
        final queries = <String>[];
        final service = DashboardService(
          api((request) async {
            final period = request.url.queryParameters['period']!;
            queries.add(period);
            return response(report(period, role: role.name));
          }),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: LaporanPage(role: role, service: service),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Rp. 150.000'), findsOneWidget);
        await tester.tap(find.byKey(const Key('sales-period')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('7 hari terakhir').last);
        await tester.pumpAndSettle();
        expect(find.text('Rp. 30.000'), findsOneWidget);
        await scrollTo(tester, find.text('Rata-rata Rating: 4.7 / 5.0'));
        expect(queries, ['bulanan', 'mingguan']);
        expect(
          find.text(
            role == AppUserRole.admin ? 'Rating per Toko' : 'Rating per Produk',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'order pagination retains entries after failure and resets on status filter',
    (tester) async {
      phone(tester);
      final queries = <Map<String, String>>[];
      var fail = true;
      final service = OrderService(
        api((request) async {
          if (request.url.path.contains('/products/')) {
            return response({
              'product': {
                'id': 'product-id',
                'name': 'Tas API',
                'image_url': '',
              },
            });
          }
          final query = request.url.queryParameters;
          queries.add(query);
          if (query['page'] == '2') {
            if (fail) {
              fail = false;
              return response({'detail': 'Gangguan sementara'}, 500);
            }
            return response(orders([order(id: 8)]));
          }
          return response(orders([order()], next: query['status'] == null));
        }),
      );
      await tester.pumpWidget(MaterialApp(home: PesananPage(service: service)));
      await tester.pumpAndSettle();
      final more = find.byKey(const Key('orders-more'));
      await scrollTo(tester, more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('Gangguan sementara'), findsOneWidget);
      expect(find.byKey(const Key('order-detail-7')), findsOneWidget);
      await tester.tap(more);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('order-detail-8')));
      expect(find.byKey(const Key('order-detail-8')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('orders-status')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('orders-status')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dikirim').last);
      await tester.pumpAndSettle();
      expect(queries.last, {'page': '1', 'status': 'dikirim'});
      expect(tester.takeException(), isNull);
    },
  );

  for (final scenario in [
    (
      role: AppUserRole.seller,
      status: 'diproses',
      ship: true,
      complete: false,
      review: false,
    ),
    (
      role: AppUserRole.seller,
      status: 'dikirim',
      ship: false,
      complete: false,
      review: false,
    ),
    (
      role: AppUserRole.buyer,
      status: 'diproses',
      ship: false,
      complete: false,
      review: false,
    ),
    (
      role: AppUserRole.buyer,
      status: 'dikirim',
      ship: false,
      complete: true,
      review: false,
    ),
    (
      role: AppUserRole.buyer,
      status: 'selesai',
      ship: false,
      complete: false,
      review: true,
    ),
  ]) {
    testWidgets(
      '${scenario.role.name} ${scenario.status} exposes only valid order actions',
      (tester) async {
        phone(tester);
        final service = OrderService(
          api((_) async => response({'order': order(status: scenario.status)})),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: OrderDetailPage(
              orderId: 7,
              role: scenario.role,
              service: service,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -650));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('ship-order')),
          scenario.ship ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const Key('complete-order')),
          scenario.complete ? findsOneWidget : findsNothing,
        );
        if (scenario.review) {
          await tester.scrollUntilVisible(
            find.byKey(const Key('order-review-0')),
            -100,
            scrollable: find.byType(Scrollable).first,
          );
        }
        expect(
          find.byKey(const Key('order-review-0')),
          scenario.review ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('seller confirms shipment once and cancellation sends nothing', (
    tester,
  ) async {
    phone(tester);
    var patches = 0;
    final pending = Completer<http.Response>();
    final service = OrderService(
      api((request) async {
        if (request.method == 'PATCH') {
          patches++;
          expect(jsonDecode(request.body), {'action': 'ship'});
          return pending.future;
        }
        return response({'order': order()});
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailPage(
          orderId: 7,
          role: AppUserRole.seller,
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final ship = find.byKey(const Key('ship-order'));
    await scrollTo(tester, ship);
    await tester.tap(ship);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(patches, 0);
    await tester.tap(ship);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pump();
    expect(tester.widget<FilledButton>(ship).onPressed, isNull);
    expect(patches, 1);
    pending.complete(response({'order': order(status: 'dikirim')}));
    await tester.pumpAndSettle();
    expect(ship, findsNothing);
    expect(find.text('Status pesanan diperbarui.'), findsOneWidget);
  });

  testWidgets('stale buyer completion reloads authoritative server status', (
    tester,
  ) async {
    phone(tester);
    var patches = 0;
    final service = OrderService(
      api((request) async {
        if (request.method == 'PATCH') {
          patches++;
          expect(jsonDecode(request.body), {'action': 'complete'});
          return response({'detail': 'Transisi status tidak diizinkan.'}, 400);
        }
        return response({
          'order': order(status: patches == 0 ? 'dikirim' : 'selesai'),
        });
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailPage(
          orderId: 7,
          role: AppUserRole.buyer,
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('complete-order')));
    await tester.tap(find.byKey(const Key('complete-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('complete-order')), findsNothing);
    expect(find.text('Transisi status tidak diizinkan.'), findsOneWidget);
    expect(patches, 1);
  });

  testWidgets(
    'completed purchase opens review with actual product/store/photo context',
    (tester) async {
      phone(tester);
      final calls = <String>[];
      final service = OrderService(
        api((request) async {
          calls.add(request.url.path);
          if (request.url.path.contains('/products/')) {
            return response({
              'data': {
                'id': 'product-id',
                'name': 'Tas dari Katalog',
                'image_url': '',
                'seller': {'id': 42, 'store_name': 'Toko Katalog'},
              },
            });
          }
          return response({'order': order(status: 'selesai')});
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: OrderDetailPage(
            orderId: 7,
            role: AppUserRole.buyer,
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('order-review-0'));
      await scrollTo(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final form = tester.widget<ReviewFormPage>(find.byType(ReviewFormPage));
      expect(form.arguments.productId, 'product-id');
      expect(form.arguments.storeId, 42);
      expect(form.arguments.productName, 'Tas dari Katalog');
      expect(form.arguments.storeName, 'Toko Katalog');
      expect(form.service!.client, same(service.client));
      expect(calls, [
        '/api/v1/checkout/orders/7/',
        '/api/v1/products/product-id/',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('deleted product cannot open a new review', (tester) async {
    phone(tester);
    final service = OrderService(
      api(
        (_) async =>
            response({'order': order(status: 'selesai', deleted: true)}),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailPage(
          orderId: 7,
          role: AppUserRole.buyer,
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await scrollTo(
      tester,
      find.text('Produk sudah dihapus; ulasan baru tidak tersedia.'),
    );
    expect(find.byKey(const Key('order-review-0')), findsNothing);
  });

  final access = {
    'ringkasan': {AppUserRole.seller},
    'laporan': {AppUserRole.seller, AppUserRole.admin},
    'pesanan': {AppUserRole.buyer, AppUserRole.seller},
  };
  for (final route in access.entries) {
    for (final role in AppUserRole.values) {
      testWidgets('${role.name} access to ${route.key} matches role contract', (
        tester,
      ) async {
        UserSession.user = role == AppUserRole.guest
            ? null
            : {'role': role.name, 'full_name': 'Akun QA'};
        var builds = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: DashboardRoute(
              allowed: route.value,
              builder: (actual, label) {
                builds++;
                expect(actual, role);
                expect(label, 'Akun QA');
                return const Scaffold(body: Text('Halaman terotorisasi'));
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(builds, route.value.contains(role) ? 1 : 0);
        expect(
          find.text('Halaman terotorisasi'),
          route.value.contains(role) ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'seller summary tab opens its own route instead of popping to catalogue',
    (tester) async {
      final summaryTab = AppNavigationConfig.destinationsFor(AppUserRole.seller)
          .singleWhere((d) => d.label == 'Ringkasan');
      expect(summaryTab.route, AppRouteNames.sellerSummary);
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            AppRouteNames.sellerSummary: (_) =>
                const Scaffold(body: Text('Ringkasan tujuan')),
          },
          home: const Scaffold(
            bottomNavigationBar: AppBottomNavigationBar(
              role: AppUserRole.seller,
              currentRoute: AppRouteNames.products,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Ringkasan'));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan tujuan'), findsOneWidget);
    },
  );
}
