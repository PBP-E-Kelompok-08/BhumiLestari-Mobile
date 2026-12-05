import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/produk/widgets/produk_card.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _GuestTokens implements AuthTokenStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

const productId = 'd56e48f7-dc3d-449a-ad02-233c4c7ae15f';
Produk product({
  String? id = productId,
  ProdukSeller? seller = const ProdukSeller(id: 42, storeName: 'Toko Hijau'),
}) => Produk(id: id, name: 'Tas Hijau', description: '', seller: seller);

void mobileSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  tearDown(() {
    GoogleFonts.config.allowRuntimeFetching = true;
  });

  for (final role in ['guest', 'buyer', 'seller', 'admin']) {
    testWidgets(
      '$role opens product-filtered API reviews and refreshes on return',
      (tester) async {
        mobileSize(tester);
        Uri? requested;
        StoreReviewsArguments? arguments;
        var refreshed = 0;
        final client = ApiClient(
          tokenStore: _GuestTokens(),
          client: MockClient((request) async {
            requested = request.url;
            return http.Response(
              jsonEncode({
                'toko': {'id': 42, 'nama': 'Toko Hijau'},
                'ringkasan': {'rata_rata': 4.5, 'total': 10, 'distribusi': {}},
                'count': 0,
                'next': null,
                'previous': null,
                'ulasan': [],
              }),
              200,
            );
          }),
        );
        addTearDown(client.close);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProdukCard(
                  produk: product(),
                  role: role,
                  onDelete: () {},
                  onEdit: () {},
                  onReviewsClosed: () async {
                    refreshed++;
                  },
                ),
              ),
            ),
            onGenerateRoute: (settings) {
              expect(settings.name, AppRouteNames.storeReviews);
              arguments = settings.arguments! as StoreReviewsArguments;
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => StoreReviewsPage(
                  storeId: arguments!.storeId,
                  productId: arguments!.productId,
                  service: ReviewService(client),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Ulasan'));
        await tester.pumpAndSettle();
        expect(arguments!.storeId, 42);
        expect(arguments!.productId, productId);
        expect(requested!.path, '/api/v1/reviews/toko/42/');
        expect(requested!.queryParameters['produk'], productId);
        expect(find.text('Ulasan Produk'), findsOneWidget);
        expect(find.text('Toko Hijau'), findsOneWidget);
        expect(refreshed, 0);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(refreshed, 1);
        expect(find.text('Tas Hijau'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  final incomplete = <String, Produk>{
    'missing seller': product(seller: null),
    'zero store id': product(seller: const ProdukSeller()),
    'missing product id': product(id: null),
    'empty product id': product(id: ' '),
  };
  for (final entry in incomplete.entries) {
    testWidgets(
      '${entry.key} explains unavailable reviews without navigating',
      (tester) async {
        mobileSize(tester);
        var navigated = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ProdukCard(
                produk: entry.value,
                role: 'guest',
                onDelete: () {},
              ),
            ),
            onGenerateRoute: (_) {
              navigated = true;
              return MaterialPageRoute<void>(builder: (_) => const SizedBox());
            },
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Ulasan'));
        await tester.pumpAndSettle();
        expect(navigated, isFalse);
        expect(
          find.textContaining('data toko atau produk belum lengkap'),
          findsOneWidget,
        );
      },
    );
  }
}
