// Local review preview. The normal application still starts from main.dart.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:bhumilestari_mobile/reviews/review_service.dart';
import 'package:bhumilestari_mobile/reviews/moderation.dart';
import 'package:bhumilestari_mobile/reviews/screens/moderation_reports_page.dart';
import 'package:bhumilestari_mobile/reviews/preview/figma_review_preview.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/reviews/widgets/review_card.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/auth_token_store.dart';

class _GuestStore implements AuthTokenStore {
  @override
  Future<String?> read() async => 'local-preview-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> delete() async {}
}

// Demo data exists only in this optional entry point. It is never sent to PWS.
(ReviewService, ValueChanged<bool>, Future<Set<int>> Function(BuildContext))
createReviewPreviewSession() {
  var sellerMode = false;
  var adminMode = false;
  var nextReportId = 1;
  final reports = <int, Map<String, dynamic>>{};
  final moderatedReviewIds = <int>{};
  Map<String, dynamic> present(Map<String, dynamic> review) => {
    ...review,
    'milik_saya': !sellerMode && review['milik_saya'] == true,
    'bisa_diedit': !sellerMode && review['bisa_diedit'] == true,
    'bisa_dihapus': !sellerMode && review['bisa_dihapus'] == true,
  };
  final reviews = List.generate(
    12,
    (index) => <String, dynamic>{
      'id': index + 1,
      'pembeli': ['A****a', 'B****i', 'C****a'][index % 3],
      'rating': 5 - index % 5,
      'komentar': [
        'Bahannya terasa kuat dan nyaman dipakai sehari-hari.',
        'Pengemasan rapi. Semoga pilihan warnanya bertambah.',
        'Produk sesuai deskripsi, terima kasih!',
      ][index % 3],
      'produk': {'id': 'demo-product', 'nama': 'Tote Bag Plain Series'},
      'created_at': DateTime.utc(2026, 11, 25 - index, 10).toIso8601String(),
      'diedit': index == 1,
      'foto_terkunci': index % 3 == 0,
      'jumlah_foto': index % 3 == 0 ? 1 : 0,
      'foto': <String>[],
      'balasan': index.isEven
          ? {'pesan': 'Terima kasih sudah berbelanja di toko kami!'}
          : null,
    },
  );
  var nextReviewId = reviews.length + 1;
  final service = ReviewService(
    ApiClient(
      tokenStore: _GuestStore(),
      client: MockClient((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        http.Response response(Object data, int code) => http.Response(
          jsonEncode(data),
          code,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
        final moderation = RegExp(r'^/api/v1/reviews/laporan/(\d+/)?$')
            .firstMatch(request.url.path);
        if (moderation != null) {
          if (!adminMode) {
            return response({
              'detail': 'Hanya admin yang dapat memoderasi laporan.',
            }, 403);
          }
          Map<String, dynamic> reportData(Map<String, dynamic> report) => {
            ...report,
            'ulasan': {
              ...present(
                reviews.firstWhere(
                  (review) => review['id'] == report['reviewId'],
                ),
              ),
              'toko': {'id': 1, 'nama': 'Toko Eucalyptus'},
            },
          };
          if (request.method == 'GET') {
            final status = request.url.queryParameters['status'] ?? 'menunggu';
            if (![
              'menunggu',
              'diterima',
              'ditolak',
              'semua',
            ].contains(status)) {
              return response({'detail': 'Status laporan tidak valid.'}, 400);
            }
            final filtered = reports.values
                .where(
                  (report) => status == 'semua' || report['status'] == status,
                )
                .toList()
                .reversed
                .toList();
            final page =
                int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
            final start = (page - 1) * 5;
            return response({
              'count': filtered.length,
              'next': start + 5 < filtered.length ? 'demo-next' : null,
              'previous': page > 1 ? 'demo-previous' : null,
              'laporan': filtered.skip(start).take(5).map(reportData).toList(),
            }, 200);
          }
          final id = int.tryParse(
            moderation.group(1)?.replaceAll('/', '') ?? '',
          );
          final report = reports[id];
          if (report == null) {
            return response({'detail': 'Laporan tidak ditemukan.'}, 404);
          }
          if (report['status'] != 'menunggu') {
            return response({'detail': 'Laporan sudah diproses.'}, 409);
          }
          final input = jsonDecode(request.body) as Map<String, dynamic>;
          switch (input['aksi']) {
            case 'terima':
              moderatedReviewIds.add(report['reviewId'] as int);
              reviews.firstWhere(
                (review) => review['id'] == report['reviewId'],
              )['disembunyikan'] = true;
              report['status'] = 'diterima';
              report['status_display'] = 'Diterima';
            case 'tolak':
              report['status'] = 'ditolak';
              report['status_display'] = 'Ditolak';
            case 'hapus':
              moderatedReviewIds.add(report['reviewId'] as int);
              reviews.removeWhere(
                (review) => review['id'] == report['reviewId'],
              );
              reports.removeWhere(
                (_, item) => item['reviewId'] == report['reviewId'],
              );
              return http.Response('', 204);
            default:
              return response({
                'aksi': ['Aksi tidak valid.'],
              }, 400);
          }
          return response(reportData(report), 200);
        }
        final action = RegExp(r'/api/v1/reviews/(\d+)/(balasan|laporan)/$')
            .firstMatch(request.url.path);
        if (action != null) {
          http.Response response(Object data, int code) => http.Response(
            jsonEncode(data),
            code,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
          if (!sellerMode) {
            return response({
              'detail': 'Ulasan ini bukan milik toko Anda.',
            }, 403);
          }
          final id = int.parse(action.group(1)!);
          final index = reviews.indexWhere((review) => review['id'] == id);
          if (index < 0 || reviews[index]['disembunyikan'] == true) {
            return response({'detail': 'Ulasan tidak ditemukan.'}, 404);
          }
          final current = reviews[index];
          if (action.group(2) == 'laporan') {
            if (reports.values.any((report) => report['reviewId'] == id)) {
              return response({
                'detail': 'Anda sudah melaporkan ulasan ini.',
              }, 409);
            }
            final input = jsonDecode(request.body) as Map<String, dynamic>;
            final reason = (input['alasan'] as String).trim();
            if (reason.length < 5 || reason.length > 300) {
              return response({
                'alasan': ['Alasan harus 5–300 karakter.'],
              }, 400);
            }
            final reportId = nextReportId++;
            reports[reportId] = {
              'id': reportId,
              'reviewId': id,
              'alasan': reason,
              'status': 'menunggu',
              'status_display': 'Menunggu',
              'pelapor': {'id': 1, 'nama': 'Penjual Eucalyptus'},
              'created_at': DateTime.now().toUtc().toIso8601String(),
            };
            return response({
              'id': reportId,
              'status': 'menunggu',
              'alasan': reason,
            }, 201);
          }
          if (request.method == 'DELETE') {
            current['balasan'] = null;
            return http.Response('', 204);
          }
          final existing = current['balasan'] as Map<String, dynamic>?;
          if (request.method == 'POST' && existing != null) {
            return response({'detail': 'Ulasan ini sudah Anda balas.'}, 409);
          }
          if (request.method == 'PATCH' && existing == null) {
            return response({'detail': 'Belum ada balasan.'}, 404);
          }
          if (request.method == 'PATCH') {
            final created = DateTime.tryParse(
              existing?['created_at'] as String? ?? '',
            );
            if (created == null ||
                DateTime.now().toUtc().difference(created.toUtc()) >=
                    const Duration(days: 1)) {
              return response({
                'detail': 'Balasan hanya dapat diedit dalam 1 hari setelah diposting.',
              }, 403);
            }
          }
          final input = jsonDecode(request.body) as Map<String, dynamic>;
          final message = (input['pesan'] as String).trim();
          if (message.isEmpty || message.length > 300) {
            return response({
              'pesan': ['Pesan wajib diisi, maksimal 300 karakter.'],
            }, 400);
          }
          current['balasan'] = {
            'pesan': message,
            'created_at':
                existing?['created_at'] ??
                DateTime.now().toUtc().toIso8601String(),
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          };
          return response(
            present(current),
            request.method == 'POST' ? 201 : 200,
          );
        }
        if (request.method == 'PATCH' || request.method == 'DELETE') {
          if (sellerMode) {
            return http.Response(
              '{"detail":"Anda hanya dapat mengubah ulasan sendiri."}',
              403,
            );
          }
          final id = int.tryParse(
            request.url.pathSegments.where((part) => part.isNotEmpty).last,
          );
          final index = reviews.indexWhere((review) => review['id'] == id);
          http.Response error(String detail, int code) => http.Response(
            jsonEncode({'detail': detail}),
            code,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
          if (index < 0) return error('Ulasan tidak ditemukan.', 404);
          final current = reviews[index];
          if (current['milik_saya'] != true) {
            return error('Anda hanya dapat mengubah ulasan sendiri.', 403);
          }
          if (request.method == 'DELETE') {
            reviews.removeAt(index);
            reports.removeWhere((_, report) => report['reviewId'] == id);
            return http.Response('', 204);
          }
          if (current['bisa_diedit'] != true) {
            return error('Batas waktu edit ulasan telah berakhir.', 403);
          }
          final input = jsonDecode(request.body) as Map<String, dynamic>;
          current['rating'] = input['rating'];
          current['komentar'] = input['komentar'];
          current['diedit'] = true;
          return http.Response(
            jsonEncode({'ulasan': current}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'POST') {
          final input = <String, dynamic>{};
          final photos = <String>[];
          final contentType = MediaType.parse(
            request.headers['content-type'] ?? 'application/json',
          );
          if (contentType.mimeType == 'multipart/form-data') {
            final parts = MimeMultipartTransformer(
              contentType.parameters['boundary']!,
            ).bind(Stream.value(request.bodyBytes));
            await for (final part in parts) {
              final bytes = await part.fold<List<int>>(
                [],
                (buffer, data) => buffer..addAll(data),
              );
              final disposition = part.headers['content-disposition'] ?? '';
              final name = RegExp(r'name="([^"]+)"')
                  .firstMatch(disposition)
                  ?.group(1);
              if (name == 'foto') {
                photos.add(
                  'data:${part.headers['content-type']};base64,${base64Encode(bytes)}',
                );
              } else if (name != null) {
                input[name] = utf8.decode(bytes);
              }
            }
          } else {
            input.addAll(jsonDecode(request.body) as Map<String, dynamic>);
          }
          final review = <String, dynamic>{
            'id': nextReviewId++,
            'pembeli': 'Kamu (contoh)',
            'rating': int.parse('${input['rating']}'),
            'komentar': input['komentar'],
            'produk': {
              'id': input['produk_id'],
              'nama': 'Tote Bag Plain Series',
            },
            'created_at': DateTime.now().toUtc().toIso8601String(),
            'diedit': false,
            'milik_saya': true,
            'bisa_diedit': true,
            'bisa_dihapus': true,
            'foto_terkunci': false,
            'jumlah_foto': photos.length,
            'foto': photos,
            'balasan': null,
          };
          reviews.insert(0, review);
          return http.Response(
            jsonEncode({'ulasan': review}),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        final query = request.url.queryParameters;
        final rating = int.tryParse(query['rating'] ?? '');
        final visible = reviews
            .where((review) => review['disembunyikan'] != true)
            .toList();
        final filtered = visible
            .where((item) => rating == null || item['rating'] == rating)
            .toList();
        final order = query['urut'];
        if (order == 'tertinggi' || order == 'terendah') {
          filtered.sort((a, b) {
            final result = (a['rating'] as int).compareTo(b['rating'] as int);
            return order == 'tertinggi' ? -result : result;
          });
        }
        final page = int.tryParse(query['page'] ?? '1') ?? 1;
        final start = (page - 1) * 5;
        final totalRating = visible.fold<int>(
          0,
          (sum, item) => sum + (item['rating'] as int),
        );
        return http.Response(
          jsonEncode({
            'toko': {'id': 1, 'nama': 'Toko Eucalyptus · Data contoh'},
            'ringkasan': {
              'rata_rata': visible.isEmpty ? 0 : totalRating / visible.length,
              'total': visible.length,
              'distribusi': {
                for (var rating = 1; rating <= 5; rating++)
                  '$rating': visible
                      .where((item) => item['rating'] == rating)
                      .length,
              },
            },
            'count': filtered.length,
            'next': start + 5 < filtered.length ? 'demo-next-page' : null,
            'previous': page > 1 ? 'demo-previous-page' : null,
            'ulasan': filtered.skip(start).take(5).map(present).toList(),
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    ),
  );
  return (
    service,
    (seller) => sellerMode = seller,
    (context) async {
      moderatedReviewIds.clear();
      final wasSeller = sellerMode;
      adminMode = true;
      sellerMode = false;
      try {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => ModerationReportsPage(
              service: ModerationService(service.client),
            ),
          ),
        );
      } finally {
        adminMode = false;
        sellerMode = wasSeller;
      }
      return {...moderatedReviewIds};
    },
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const storeId = int.fromEnvironment('REVIEW_STORE_ID', defaultValue: 1);
  const productId = String.fromEnvironment('REVIEW_PRODUCT_ID');
  const demo = bool.fromEnvironment('REVIEW_DEMO', defaultValue: true);
  final preview = demo ? createReviewPreviewSession() : null;
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pratinjau Ulasan BhumiLestari',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: ReviewColors.green),
        useMaterial3: true,
      ),
      builder: (context, child) => ColoredBox(
        color: const Color(0xFF202020),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 412, maxHeight: 915),
            child: child!,
          ),
        ),
      ),
      home: preview != null
          ? FigmaReviewPreview(
              service: preview.$1,
              onPreviewRoleChanged: preview.$2,
              onPreviewModeration: preview.$3,
            )
          : StoreReviewsPage(
              storeId: storeId,
              productId: productId.isEmpty ? null : productId,
              service: null,
            ),
    ),
  );
}
