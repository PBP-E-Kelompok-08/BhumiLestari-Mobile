import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

import 'review.dart';
import 'review_photo.dart';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ReviewService {
  const ReviewService(this.client);

  final ApiClient client;

  Future<void> report(int reviewId, String reason) async {
    await client.postJson(
      ApiEndpoints.reportReview(reviewId),
      body: {'alasan': reason.trim()},
    );
  }

  Future<StoreReview> reply(
    int reviewId,
    String message, {
    bool edit = false,
  }) async {
    final response = edit
        ? await client.patchJson(
            ApiEndpoints.reviewReply(reviewId),
            body: {'pesan': message.trim()},
          )
        : await client.postJson(
            ApiEndpoints.reviewReply(reviewId),
            body: {'pesan': message.trim()},
          );
    try {
      return StoreReview.fromJson(response as Map<String, dynamic>);
    } on Object {
      throw const ApiException(message: 'Respons balasan tidak lengkap.');
    }
  }

  Future<void> deleteReply(int reviewId) async {
    await client.deleteJson(ApiEndpoints.reviewReply(reviewId));
  }

  Future<StoreReview> update({
    required int reviewId,
    required int rating,
    required String comment,
  }) async {
    final response = await client.patchJson(
      ApiEndpoints.review(reviewId),
      body: {'rating': rating, 'komentar': comment.trim()},
    );
    try {
      final body = response as Map<String, dynamic>;
      return StoreReview.fromJson(body['ulasan'] as Map<String, dynamic>);
    } on Object {
      throw const ApiException(
        message: 'Respons perubahan ulasan tidak lengkap.',
      );
    }
  }

  Future<void> delete(int reviewId) async {
    await client.deleteJson(ApiEndpoints.review(reviewId));
  }

  Future<StoreReview> create({
    required int storeId,
    required String productId,
    required int rating,
    required String comment,
    List<ReviewPhoto> photos = const [],
  }) async {
    if (storeId <= 0 || productId.isEmpty) {
      throw ArgumentError('Pilih toko dan produk yang ingin diulas.');
    }
    if (photos.length > ReviewPhoto.maxCount) {
      throw const ApiException(message: 'Maksimal 3 foto ulasan.');
    }
    final response = photos.isNotEmpty
        ? await client.postMultipart(
            ApiEndpoints.storeReviews(storeId),
            fields: {
              'produk_id': productId,
              'rating': '$rating',
              'komentar': comment.trim(),
            },
            files: [
              for (final photo in photos)
                http.MultipartFile.fromBytes(
                  'foto',
                  photo.bytes,
                  filename: photo.name,
                  contentType: MediaType.parse(photo.mimeType),
                ),
            ],
          )
        : await client.postJson(
            ApiEndpoints.storeReviews(storeId),
            body: {
              'produk_id': productId,
              'rating': rating,
              'komentar': comment.trim(),
            },
          );
    try {
      final body = response as Map<String, dynamic>;
      return StoreReview.fromJson(body['ulasan'] as Map<String, dynamic>);
    } on Object {
      throw const ApiException(
        message: 'Respons penyimpanan ulasan tidak lengkap.',
      );
    }
  }

  Future<StoreReviewPageData> list({
    required int storeId,
    String? productId,
    int page = 1,
    int? rating,
    String order = 'terbaru',
  }) async {
    if (storeId <= 0) throw ArgumentError.value(storeId, 'storeId');
    final response = await client.getJson(
      ApiEndpoints.storeReviews(storeId),
      // Public for guests, but use the token when present so the server can
      // return the appropriate names, photos and ownership permissions.
      authenticated: await client.hasToken(),
      queryParameters: {
        'page': '$page',
        'urut': order,
        if (rating != null) 'rating': '$rating',
        'produk': ?productId,
      },
    );
    try {
      return StoreReviewPageData.fromJson(response as Map<String, dynamic>);
    } on Object {
      throw const ApiException(message: 'Format data ulasan tidak sesuai.');
    }
  }
}
