import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bhumilestari_mobile/reviews/review.dart';
import 'package:bhumilestari_mobile/reviews/screens/review_photo_viewer.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_card.dart';

// Serve a real bundled PNG without depending on an external image server.
class _ImageClient implements HttpClient {
  _ImageClient(this.bytes);
  final Uint8List bytes;
  int status = 200;
  final requested = <Uri>[];
  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requested.add(url);
    return _ImageRequest(bytes, status);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ImageRequest implements HttpClientRequest {
  _ImageRequest(this.bytes, this.status);
  final Uint8List bytes;
  final int status;
  @override
  Future<HttpClientResponse> close() async => _ImageResponse(bytes, status);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ImageResponse extends Stream<List<int>> implements HttpClientResponse {
  _ImageResponse(this.bytes, this.statusCode);
  final Uint8List bytes;
  @override
  final int statusCode;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const photos = [
  'https://photos.test/first.png',
  'https://photos.test/second.png',
];

StoreReview review({bool locked = false}) => StoreReview(
  id: 7,
  buyer: 'Pembeli',
  rating: 5,
  comment: 'Bagus',
  productName: 'Tas',
  createdAt: DateTime(2026, 12, 7),
  edited: false,
  photosLocked: locked,
  photoCount: photos.length,
  photos: photos,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _ImageClient client;
  setUp(() async {
    final bytes = (await rootBundle.load('assets/images/review_tree.png'))
        .buffer
        .asUint8List();
    client = _ImageClient(bytes);
    debugNetworkImageHttpClientProvider = () => client;
  });
  tearDown(() {
    debugNetworkImageHttpClientProvider = null;
    imageCache.clear();
    imageCache.clearLiveImages();
  });

  void photoTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      try {
        await body(tester);
      } finally {
        // Flutter checks painting debug globals before the usual tearDown.
        debugNetworkImageHttpClientProvider = null;
      }
    });
  }

  Future<void> showReview(WidgetTester tester, {bool locked = false}) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReviewCard(review: review(locked: locked)),
        ),
      ),
    );
    if (!locked) {
      await tester.runAsync(() async {
        for (final url in photos) {
          await precacheImage(
            NetworkImage(url),
            tester.element(find.byType(ReviewCard)),
          );
        }
      });
    }
    await tester.pumpAndSettle();
  }

  photoTest('locked photos are neither loaded nor made clickable', (
    tester,
  ) async {
    await showReview(tester, locked: true);
    expect(find.text('Login untuk melihat 2 foto ulasan.'), findsOneWidget);
    expect(find.byKey(const ValueKey('open-review-photo-7-0')), findsNothing);
    expect(client.requested, isEmpty);
  });

  photoTest('thumbnail opens selected photo, zooms, navigates and closes', (
    tester,
  ) async {
    await showReview(tester);
    await tester.tap(find.byKey(const ValueKey('open-review-photo-7-1')));
    await tester.pumpAndSettle();
    expect(find.text('Foto ulasan 2 / 2'), findsOneWidget);
    final zoomFinder = find.byKey(const ValueKey('review-photo-zoom-1'));
    final zoom = tester.widget<InteractiveViewer>(zoomFinder);
    expect(
      find
          .byType(RawImage)
          .evaluate()
          .any((element) => (element.widget as RawImage).image != null),
      isTrue,
    );
    final center = tester.getCenter(zoomFinder);
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(
      zoom.transformationController!.value.getMaxScaleOnAxis(),
      greaterThan(1),
    );
    expect(
      tester.widget<PageView>(find.byType(PageView)).physics,
      isA<NeverScrollableScrollPhysics>(),
    );
    await tester.tap(find.byTooltip('Atur ulang zoom'));
    await tester.pumpAndSettle();
    expect(zoom.transformationController!.value.getMaxScaleOnAxis(), 1);
    await tester.tap(find.byTooltip('Foto sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Foto ulasan 1 / 2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(find.text('Foto ulasan 2 / 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup foto'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewPhotoViewer), findsNothing);
    expect(find.byType(ReviewCard), findsOneWidget);
  });

  photoTest('pinch enlarges the photo and double tap restores it', (
    tester,
  ) async {
    await showReview(tester);
    await tester.tap(find.byKey(const ValueKey('open-review-photo-7-0')));
    await tester.pumpAndSettle();
    final finder = find.byKey(const ValueKey('review-photo-zoom-0'));
    final center = tester.getCenter(finder);
    final left = await tester.createGesture(pointer: 1);
    final right = await tester.createGesture(pointer: 2);
    await left.down(center - const Offset(40, 0));
    await right.down(center + const Offset(40, 0));
    await tester.pump();
    await left.moveTo(center - const Offset(110, 0));
    await right.moveTo(center + const Offset(110, 0));
    await tester.pump();
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    final controller = tester
        .widget<InteractiveViewer>(finder)
        .transformationController!;
    expect(controller.value.getMaxScaleOnAxis(), greaterThan(1));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), 1);
  });

  photoTest('failed image can be retried successfully', (tester) async {
    client.status = 404;
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPhotoViewer(
          photos: const ['https://photos.test/unavailable.png'],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Foto belum dapat dimuat.'), findsOneWidget);
    client.status = 200;
    await tester.tap(find.text('Coba lagi'));
    await tester.runAsync(() async {});
    await tester.pump();
    expect(find.byKey(const ValueKey('review-full-photo-0-1')), findsOneWidget);
    await tester.runAsync(() async {
      await precacheImage(
        const NetworkImage('https://photos.test/unavailable.png'),
        tester.element(find.byType(ReviewPhotoViewer)),
      );
    });
    await tester.pumpAndSettle();
    expect(find.text('Foto belum dapat dimuat.'), findsNothing);
    expect(client.requested.length, greaterThanOrEqualTo(2));
    expect(tester.takeException(), isNull);
  });
}
