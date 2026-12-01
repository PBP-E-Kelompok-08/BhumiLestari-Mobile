import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhumilestari_mobile/reviews/preview/figma_review_preview.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _GuestStore implements AuthTokenStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

void main() {
  testWidgets('Figma mobile preview renders and opens the review list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final client = ApiClient(
      tokenStore: _GuestStore(),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'toko': {'id': 1, 'nama': 'Toko contoh'},
            'ringkasan': {'rata_rata': 0, 'total': 0, 'distribusi': {}},
            'count': 0,
            'next': null,
            'previous': null,
            'ulasan': [],
          }),
          200,
        ),
      ),
    );
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FigmaReviewPreview(service: ReviewService(client)),
      ),
    );
    await tester.pumpAndSettle();
    // Image decoding must complete before capturing the visual reference.
    await tester.runAsync(() async {
      for (final file in [
        'review_avatar.png',
        'review_tree.png',
        'review_tree_empty.png',
        'review_related_product.jpeg',
        'review_chat.png',
      ]) {
        await precacheImage(
          AssetImage('assets/images/$file'),
          tester.element(find.byType(FigmaReviewPreview)),
        );
      }
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(FigmaReviewPreview),
      matchesGoldenFile('goldens/figma_review_preview.png'),
    );
    await tester.tap(find.byKey(const Key('write-review')));
    await tester.pumpAndSettle();
    expect(find.text('Kirim Ulasan'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/review_form.png'),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('view-all-reviews')));
    await tester.pumpAndSettle();
    expect(find.text('Ulasan Toko'), findsOneWidget);
    expect(find.text('Toko contoh'), findsOneWidget);
  });
}
