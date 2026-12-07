// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:bhumilestari_mobile/main.dart';
import 'package:bhumilestari_mobile/navigation/app_navigation_config.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_router.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
<<<<<<< Updated upstream

void main() {
  testWidgets('menampilkan halaman utama BhumiLestari', (
=======
import 'package:bhumilestari_mobile/user/screens/login.dart';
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
  testWidgets('aplikasi dibuka langsung di halaman login', (
>>>>>>> Stashed changes
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

<<<<<<< Updated upstream
    expect(find.text('BhumiLestari'), findsOneWidget);
    expect(
      find.text(
        'Salam hangat dari Tim BhumiLestari - Sedang dalam pengembangan',
      ),
      findsOneWidget,
    );
=======
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
>>>>>>> Stashed changes
  });

  testWidgets('navigasi home membuka halaman produk', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Produk'));
    await tester.pumpAndSettle();

    expect(find.text('Halaman Produk - Sedang pengembangan'), findsOneWidget);
  });

  testWidgets('navigasi home membuka placeholder pesanan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Riwayat dan status pesanan akan ditampilkan di sini.'),
      findsOneWidget,
    );
  });

  test('router mendaftarkan route utama aplikasi', () {
    expect(
      AppRouter.routes.keys,
      containsAll([
        AppRouteNames.home,
        AppRouteNames.products,
        AppRouteNames.cart,
        AppRouteNames.orders,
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
      AppRouteNames.orders,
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
