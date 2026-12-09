import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/screens/product_reviews_page.dart';
import 'package:bhumilestari_mobile/reviews/screens/review_form_page.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/reviews/widgets/product_review_snippet.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_product_thumbnail.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_store_header.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _Tokens implements AuthTokenStore {
  _Tokens([this.token]);
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async => token = value;
  @override
  Future<void> delete() async => token = null;
}

const product = Produk(
  id: 'real-product-uuid',
  name: 'Tas Hijau',
  description: '',
  seller: ProdukSeller(id: 42, storeName: 'Toko Hijau'),
);
Map<String, dynamic> review({String comment = 'Nyaman dipakai setiap hari.'}) =>
    {
      'id': 7,
      'pembeli': 'a****l',
      'rating': 4,
      'komentar': comment,
      // Keep the displayed wall-clock time fixed across developer/CI zones,
      // while still exercising the API's UTC timestamp format and toLocal().
      'created_at': DateTime(2026, 11, 25, 17).toUtc().toIso8601String(),
      'produk': {'id': product.id, 'nama': product.name},
    };
Map<String, dynamic> page({bool empty = false}) => {
  'toko': {'id': 42, 'nama': 'Toko Hijau'},
  'ringkasan': {
    'rata_rata': 4.2,
    'total': 10,
    'distribusi': {'4': 8, '5': 2},
  },
  'count': empty ? 0 : 1,
  'next': null,
  'previous': null,
  'ulasan': empty ? [] : [review()],
};
http.Response response(Object data, [int code = 200]) => http.Response(
  jsonEncode(data),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
ReviewService service(
  Future<http.Response> Function(http.Request) handler, {
  String? token,
}) {
  final client = ApiClient(
    tokenStore: _Tokens(token),
    client: MockClient(handler),
  );
  addTearDown(client.close);
  return ReviewService(client);
}

void size(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> fonts() async {
  for (final entry in {
    'ReviewLatin': ['NotoSans-Latin.ttf'],
    'ReviewNoto': [
      'NotoSansKannadaUI-Regular.ttf',
      'NotoSansKannadaUI-Bold.ttf',
    ],
    'ReviewPrompt': [
      'Prompt-Regular.ttf',
      'Prompt-Medium.ttf',
      'Prompt-Bold.ttf',
    ],
    'ReviewBakbak': ['BakbakOne-Regular.ttf'],
  }.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

void main() {
  testWidgets('catalogue photo reaches create and edit forms', (tester) async {
    size(tester);
    const picturedProduct = Produk(
      id: 'real-product-uuid',
      name: 'Tas Hijau',
      description: '',
      imageUrl: '/media/products/catalogue.png',
      seller: ProdukSeller(id: 42, storeName: 'Toko Hijau'),
    );
    final ownPage = page();
    (ownPage['ulasan'] as List).first['bisa_diedit'] = true;
    final api = service((_) async => response(ownPage), token: 'buyer-token');
    await tester.pumpWidget(
      MaterialApp(
        home: ProductReviewsPage(product: picturedProduct, service: api),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('write-review')));
    await tester.pumpAndSettle();
    final form = tester.widget<ReviewFormPage>(find.byType(ReviewFormPage));
    expect(form.arguments.productImageUrl, picturedProduct.imageUrl);
    final photo = tester.widget<ReviewProductThumbnail>(
      find.descendant(
        of: find.byType(ReviewFormPage),
        matching: find.byType(ReviewProductThumbnail),
      ),
    );
    expect(photo.imageUrl, picturedProduct.imageUrl);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('view-all-reviews')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<StoreReviewsPage>(find.byType(StoreReviewsPage))
          .productImageUrl,
      picturedProduct.imageUrl,
    );
    final menu = find.byKey(const Key('review-actions-7'));
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit ulasan'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ReviewFormPage>(find.byType(ReviewFormPage))
          .arguments
          .productImageUrl,
      picturedProduct.imageUrl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('store identity wraps long names on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
          child: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(20),
              child: ReviewStoreHeader(
                storeName: 'Toko Berrilium Produk Ramah Lingkungan Nusantara',
                description: 'Rating toko 5.0 / 5.0 · 120 ulasan',
                detail: '12 ulasan untuk produk ini',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('12 ulasan untuk produk ini'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'live overview reuses Figma snippet and keeps store summary distinct from product count',
    (tester) async {
      size(tester);
      await fonts();
      final api = service((request) async {
        expect(request.url.path, '/api/v1/reviews/toko/42/');
        expect(request.url.queryParameters['produk'], product.id);
        return response(page());
      });
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ProductReviewsPage(product: product, service: api),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProductReviewSnippet), findsOneWidget);
      expect(find.text('Nyaman dipakai setiap hari.'), findsOneWidget);
      expect(find.text('Ulasan (10)'), findsOneWidget);
      expect(find.text('4.2 / 5.0'), findsOneWidget);
      final productHeader = find.byKey(const Key('review-product-header'));
      final storeHeader = find.byKey(const Key('review-store-header'));
      expect(
        tester.getBottomLeft(productHeader).dy,
        lessThan(tester.getTopLeft(storeHeader).dy),
      );
      expect(
        tester.getBottomLeft(storeHeader).dy,
        lessThan(tester.getTopLeft(find.byType(ProductReviewSnippet)).dy),
      );
      expect(find.text('1 ulasan untuk produk ini'), findsOneWidget);
      expect(find.text('Grace Carey'), findsNothing);
      expect(find.text('Tote Bag Plain Series'), findsNothing);
      expect(find.text('25 November 2026 17.00'), findsOneWidget);
      await tester.runAsync(() async {
        for (final image in ['review_tree.png', 'review_tree_empty.png']) {
          await precacheImage(
            AssetImage('assets/images/$image'),
            tester.element(find.byType(ProductReviewSnippet)),
          );
        }
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/product_reviews_live.png'),
      );
    },
  );

  testWidgets(
    'view all keeps product filter and reloads overview after returning',
    (tester) async {
      size(tester);
      await fonts();
      var requests = 0;
      final api = service((request) async {
        requests++;
        expect(request.url.queryParameters['produk'], product.id);
        return response(page());
      });
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ProductReviewsPage(product: product, service: api),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('view-all-reviews')));
      await tester.pumpAndSettle();
      expect(find.byType(StoreReviewsPage), findsOneWidget);
      expect(requests, 2);
      expect(find.text('4.2 / 5.0'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/product_reviews_list.png'),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(requests, 3);
      expect(find.byType(ProductReviewSnippet), findsOneWidget);
    },
  );

  testWidgets('guest write asks for login without creating a review', (
    tester,
  ) async {
    size(tester);
    var requests = 0;
    final api = service((request) async {
      requests++;
      expect(request.method, 'GET');
      return response(page());
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ProductReviewsPage(product: product, service: api),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('write-review')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk menulis ulasan'), findsOneWidget);
    expect(find.byType(ReviewFormPage), findsNothing);
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    expect(requests, 1);
  });

  testWidgets(
    'signed-in write uses selected product and refreshes server data after submit',
    (tester) async {
      size(tester);
      var gets = 0;
      var posts = 0;
      final api = service((request) async {
        if (request.method == 'POST') {
          posts++;
          expect(request.url.path, '/api/v1/reviews/toko/42/');
          expect(request.headers['authorization'], 'Token buyer-token');
          expect(jsonDecode(request.body), {
            'produk_id': product.id,
            'rating': 5,
            'komentar': 'Sangat bagus',
          });
          return response({'ulasan': review(comment: 'Sangat bagus')}, 201);
        }
        gets++;
        final data = page(empty: gets == 1);
        if (gets > 1) {
          data['ulasan'] = [review(comment: 'Sangat bagus')];
          data['ringkasan'] = {'rata_rata': 4.3, 'total': 11, 'distribusi': {}};
        }
        return response(data);
      }, token: 'buyer-token');
      await tester.pumpWidget(
        MaterialApp(
          home: ProductReviewsPage(product: product, service: api),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('write-review')));
      await tester.pumpAndSettle();
      final form = tester.widget<ReviewFormPage>(find.byType(ReviewFormPage));
      expect(form.arguments.productName, product.name);
      await tester.tap(find.byKey(const Key('rating-5')));
      await tester.enterText(find.byType(TextFormField), 'Sangat bagus');
      await tester.scrollUntilVisible(
        find.byKey(const Key('submit-review')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('submit-review')));
      await tester.pumpAndSettle();
      expect(posts, 1);
      expect(gets, 2);
      expect(find.byType(ProductReviewsPage), findsOneWidget);
      expect(find.text('Sangat bagus'), findsOneWidget);
      expect(find.text('Ulasan (11)'), findsOneWidget);
    },
  );

  testWidgets(
    'failed overview request can retry and handles no product reviews',
    (tester) async {
      size(tester);
      var calls = 0;
      final api = service((_) async {
        calls++;
        return calls == 1
            ? response({'detail': 'Server sibuk'}, 503)
            : response(page(empty: true));
      });
      await tester.pumpWidget(
        MaterialApp(
          home: ProductReviewsPage(product: product, service: api),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Server sibuk'), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada ulasan.'), findsOneWidget);
      expect(find.text('0 ulasan untuk produk ini'), findsOneWidget);
      expect(find.byKey(const Key('write-review')), findsOneWidget);
    },
  );
}
