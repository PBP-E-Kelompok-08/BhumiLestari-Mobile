import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:bhumilestari_mobile/reviews/review_photo.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_photo_picker.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _Tokens implements AuthTokenStore {
  @override
  Future<String?> read() async => 'photo-test-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

Future<Uint8List> samplePng() async =>
    (await rootBundle.load('assets/images/review_tree.png')).buffer
        .asUint8List();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List fixtureBytes;
  late ReviewPhoto fixturePhoto;
  setUpAll(() async {
    fixtureBytes = await samplePng();
    fixturePhoto = await ReviewPhoto.fromBytes('tree.png', fixtureBytes);
  });
  test('valid PNG derives MIME from contents, not filename', () async {
    final photo = await ReviewPhoto.fromBytes('upload.jpg', await samplePng());
    expect(photo.mimeType, 'image/png');
    expect(photo.bytes, isNotEmpty);
  });

  test('rejects oversized, disguised and corrupt images', () async {
    await expectLater(
      ReviewPhoto.fromBytes('large.png', Uint8List(ReviewPhoto.maxBytes + 1)),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('2 MB'),
        ),
      ),
    );
    await expectLater(
      ReviewPhoto.fromBytes(
        'fake.png',
        Uint8List.fromList(utf8.encode('not an image')),
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('Format'),
        ),
      ),
    );
    await expectLater(
      ReviewPhoto.fromBytes(
        'corrupt.png',
        Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 0]),
      ),
      throwsA(isA<ApiException>()),
    );
  });

  test(
    'sends repeated foto parts and authenticated text fields to DRF',
    () async {
      final photo = await ReviewPhoto.fromBytes('pohon.png', await samplePng());
      final client = ApiClient(
        tokenStore: _Tokens(),
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/reviews/toko/1/');
          expect(request.headers['authorization'], 'Token photo-test-token');
          final type = MediaType.parse(request.headers['content-type']!);
          expect(type.mimeType, 'multipart/form-data');
          final fields = <String, String>{};
          var files = 0;
          await for (final part in MimeMultipartTransformer(
            type.parameters['boundary']!,
          ).bind(Stream.value(request.bodyBytes))) {
            final bytes = await part.fold<List<int>>(
              [],
              (all, chunk) => all..addAll(chunk),
            );
            final disposition = part.headers['content-disposition']!;
            final name = RegExp(r'name="([^"]+)"')
                .firstMatch(disposition)!
                .group(1)!;
            if (name == 'foto') {
              files++;
              expect(part.headers['content-type'], 'image/png');
              expect(bytes, photo.bytes);
              expect(disposition, contains('filename="pohon.png"'));
            } else {
              fields[name] = utf8.decode(bytes);
            }
          }
          expect(files, 2);
          expect(fields, {
            'produk_id': 'product-id',
            'rating': '5',
            'komentar': 'Bagus',
          });
          return http.Response(
            jsonEncode({
              'ulasan': {
                'id': 1,
                'pembeli': 'Pembeli',
                'rating': 5,
                'komentar': 'Bagus',
                'produk': {'nama': 'Tas'},
                'created_at': '2026-11-25T10:00:00Z',
                'foto': ['https://example.test/foto.png'],
                'jumlah_foto': 2,
              },
            }),
            201,
          );
        }),
      );
      addTearDown(client.close);
      final result = await ReviewService(client).create(
        storeId: 1,
        productId: 'product-id',
        rating: 5,
        comment: ' Bagus ',
        photos: [photo, photo],
      );
      expect(result.photoCount, 2);
      await expectLater(
        ReviewService(client).create(
          storeId: 1,
          productId: 'product-id',
          rating: 5,
          comment: '',
          photos: [photo, photo, photo, photo],
        ),
        throwsA(isA<ApiException>()),
      );
    },
  );

  testWidgets(
    'pick, cancel, reject excess and remove preserve valid attachments',
    (tester) async {
      final bytes = fixtureBytes;
      final photo = fixturePhoto;
      var selected = <ReviewPhoto>[];
      var nextFiles = [
        XFile.fromData(bytes, name: 'tree.png', length: bytes.length),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReviewPhotoPickerField(
              picker: () async => nextFiles,
              loadPhoto: (_) async => photo,
              onChanged: (photos) => selected = photos,
              onBusyChanged: (_) {},
            ),
          ),
        ),
      );
      Future<void> pick() async {
        await tester.tap(find.byKey(const Key('pick-review-photos')));
        await tester.pumpAndSettle();
      }

      await pick();
      expect(selected, hasLength(1));
      expect(find.byType(Image), findsOneWidget);
      nextFiles = [];
      await pick();
      expect(selected, hasLength(1));
      nextFiles = List.generate(
        3,
        (_) => XFile.fromData(bytes, name: 'tree.png', length: bytes.length),
      );
      await pick();
      expect(selected, hasLength(1));
      expect(
        find.text('Maksimal 3 foto. Kurangi jumlah pilihanmu.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('remove-photo-0')));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      expect(find.text('Pilih Foto (0/3)'), findsOneWidget);
    },
  );
}
