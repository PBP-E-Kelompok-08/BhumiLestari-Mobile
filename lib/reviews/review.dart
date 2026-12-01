class StoreReview {
  const StoreReview({
    required this.id,
    required this.buyer,
    required this.rating,
    required this.comment,
    required this.productName,
    required this.createdAt,
    required this.edited,
    required this.photosLocked,
    required this.photoCount,
    required this.photos,
    this.reply,
    this.productId,
    this.isMine = false,
    this.canEdit = false,
    this.canDelete = false,
    this.replyCreatedAt,
    this.hidden = false,
  });

  final int id;
  final String buyer;
  final int rating;
  final String comment;
  final String productName;
  final DateTime createdAt;
  final bool edited;
  final bool photosLocked;
  final int photoCount;
  final List<String> photos;
  final String? reply;
  final String? productId;
  final bool isMine;
  final bool canEdit;
  final bool canDelete;
  final DateTime? replyCreatedAt;
  final bool hidden;

  bool get replyEditable =>
      replyCreatedAt != null &&
      DateTime.now().toUtc().difference(replyCreatedAt!.toUtc()) <
          const Duration(days: 1);

  factory StoreReview.fromJson(Map<String, dynamic> json) {
    final product = json['produk'] as Map<String, dynamic>;
    final reply = json['balasan'] as Map<String, dynamic>?;
    return StoreReview(
      id: (json['id'] as num).toInt(),
      buyer: json['pembeli'] as String,
      rating: (json['rating'] as num).toInt(),
      comment: json['komentar'] as String? ?? '',
      productName: product['nama'] as String? ?? 'Produk dihapus',
      createdAt: DateTime.parse(json['created_at'] as String),
      edited: json['diedit'] == true,
      photosLocked: json['foto_terkunci'] == true,
      photoCount: (json['jumlah_foto'] as num? ?? 0).toInt(),
      photos: List<String>.from(json['foto'] as List? ?? const []),
      reply: reply?['pesan'] as String?,
      productId: product['id'] as String?,
      isMine: json['milik_saya'] == true,
      canEdit: json['bisa_diedit'] == true,
      canDelete: json['bisa_dihapus'] == true,
      hidden: json['disembunyikan'] == true,
      replyCreatedAt: DateTime.tryParse(reply?['created_at'] as String? ?? ''),
    );
  }
}

class StoreReviewPageData {
  const StoreReviewPageData({
    required this.storeName,
    required this.average,
    required this.total,
    required this.distribution,
    required this.count,
    required this.hasNext,
    required this.reviews,
  });

  final String storeName;
  // The summary is store-wide, even when the review list is filtered.
  final double average;
  final int total;
  final Map<int, int> distribution;
  final int count;
  final bool hasNext;
  final List<StoreReview> reviews;

  factory StoreReviewPageData.fromJson(Map<String, dynamic> json) {
    final store = json['toko'] as Map<String, dynamic>;
    final summary = json['ringkasan'] as Map<String, dynamic>;
    final distribution = summary['distribusi'] as Map<String, dynamic>;
    return StoreReviewPageData(
      storeName: store['nama'] as String,
      average: (summary['rata_rata'] as num? ?? 0).toDouble(),
      total: (summary['total'] as num).toInt(),
      distribution: {
        for (var rating = 1; rating <= 5; rating++)
          rating: (distribution['$rating'] as num? ?? 0).toInt(),
      },
      count: (json['count'] as num).toInt(),
      hasNext: json['next'] != null,
      reviews: (json['ulasan'] as List)
          .map((item) => StoreReview.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
