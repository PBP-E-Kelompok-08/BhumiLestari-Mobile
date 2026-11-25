import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

import 'review.dart';

class ReviewService {
  const ReviewService(this.client);

  final ApiClient client;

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
