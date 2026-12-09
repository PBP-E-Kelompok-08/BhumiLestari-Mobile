// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bhumilestari_mobile/main.dart';
import 'package:bhumilestari_mobile/order_list.dart';
import 'package:bhumilestari_mobile/navigation/app_navigation_config.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_router.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/produk/screens/produk.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';

class _RouteObserver extends NavigatorObserver {
  final pushed = <String?>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    pushed.add(route.settings.name);
  }
}

Widget _navigationApp({
  required AppUserRole role,
  required String currentRoute,
  required NavigatorObserver observer,
  required Map<String, WidgetBuilder> routes,
}) => MaterialApp(
  navigatorObservers: [observer],
  routes: routes,
  home: Scaffold(
    body: const Text('Halaman awal'),
    bottomNavigationBar: AppBottomNavigationBar(
      role: role,
      currentRoute: currentRoute,
    ),
  ),
);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    UserSession.user = null;
  });
  tearDown(() {
    UserSession.user = null;
  });
  testWidgets('menampilkan halaman utama BhumiLestari', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(ProdukPage), findsOneWidget);
    expect(find.textContaining('Selamat Datang'), findsOneWidget);
  });

  testWidgets('tab Produk membuka route katalog dari navigasi buyer', (
    WidgetTester tester,
  ) async {
    final observer = _RouteObserver();
    await tester.pumpWidget(
      _navigationApp(
        role: AppUserRole.buyer,
        currentRoute: AppRouteNames.purchaseHistory,
        observer: observer,
        // Isolate navigation from the catalog's asynchronous API request.
        routes: {
          AppRouteNames.products: (_) =>
              const Scaffold(body: Text('Katalog tujuan')),
        },
      ),
    );

    await tester.tap(find.text('Produk'));
    await tester.pumpAndSettle();

    expect(observer.pushed.last, AppRouteNames.products);
    expect(find.text('Katalog tujuan'), findsOneWidget);
    expect(find.text('Halaman awal'), findsNothing);
  });

  for (final entry in [
    (AppUserRole.buyer, 'Riwayat Beli', AppRouteNames.purchaseHistory),
    (AppUserRole.seller, 'Pesanan', AppRouteNames.orders),
  ]) {
    testWidgets('${entry.$2} membuka route pesanan untuk ${entry.$1.name}', (
      tester,
    ) async {
      UserSession.user = {'role': entry.$1.name, 'full_name': 'Akun QA'};
      final observer = _RouteObserver();
      await tester.pumpWidget(
        _navigationApp(
          role: entry.$1,
          currentRoute: AppRouteNames.products,
          observer: observer,
          routes: {entry.$3: AppRouter.routes[entry.$3]!},
        ),
      );
      await tester.tap(find.text(entry.$2));
      await tester.pumpAndSettle();
      expect(observer.pushed.last, entry.$3);
      expect(find.text('Halaman awal'), findsNothing);
      expect(find.byType(PesananPage), findsOneWidget);
      expect(
        tester
            .widget<AppBottomNavigationBar>(find.byType(AppBottomNavigationBar))
            .currentRoute,
        entry.$3,
      );
    });
  }

  for (final role in [
    AppUserRole.guest,
    AppUserRole.seller,
    AppUserRole.admin,
  ]) {
    testWidgets('route Riwayat Beli menolak ${role.name}', (tester) async {
      UserSession.user = role == AppUserRole.guest ? null : {'role': role.name};
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: AppRouteNames.purchaseHistory,
          routes: {
            AppRouteNames.purchaseHistory:
                AppRouter.routes[AppRouteNames.purchaseHistory]!,
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PesananPage), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  test('router mendaftarkan route utama aplikasi', () {
    expect(
      AppRouter.routes.keys,
      containsAll([
        AppRouteNames.home,
        AppRouteNames.products,
        AppRouteNames.cart,
        AppRouteNames.orders,
        AppRouteNames.purchaseHistory,
        AppRouteNames.salesReport,
        AppRouteNames.chat,
        AppRouteNames.profile,
      ]),
    );
  });

  test('navigasi buyer memuat fitur yang sesuai role', () {
    final routes = AppNavigationConfig.destinationsFor(AppUserRole.buyer)
        .map((destination) => destination.route);

    expect(routes, [
      AppRouteNames.products,
      AppRouteNames.cart,
      AppRouteNames.purchaseHistory,
      AppRouteNames.chat,
      AppRouteNames.profile,
    ]);
  });

  test('navigasi admin tidak memuat keranjang dan chat', () {
    final routes = AppNavigationConfig.destinationsFor(AppUserRole.admin)
        .map((destination) => destination.route);

    expect(routes, contains(AppRouteNames.productVerification));
    expect(routes, contains(AppRouteNames.reviewModeration));
    expect(routes, isNot(contains(AppRouteNames.cart)));
    expect(routes, isNot(contains(AppRouteNames.chat)));
  });
}
