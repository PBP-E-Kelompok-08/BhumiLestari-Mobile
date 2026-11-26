import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/services/api_client.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

import 'review.dart';

enum ModerationAction {
  accept(
    'terima',
    'Terima & sembunyikan',
    'Laporan diterima dan ulasan disembunyikan dari daftar publik.',
  ),
  reject(
    'tolak',
    'Tolak laporan',
    'Laporan ditolak. Ulasan pembeli tetap tampil.',
  ),
  delete(
    'hapus',
    'Hapus ulasan',
    'Ulasan, foto, balasan, dan laporan terkait dihapus permanen. Tindakan ini tidak dapat dibatalkan.',
  );

  const ModerationAction(this.value, this.label, this.explanation);
  final String value, label, explanation;
}

class ModerationReport {
  const ModerationReport({
    required this.id,
    required this.reporter,
    required this.reason,
    required this.status,
    required this.statusLabel,
    required this.createdAt,
    required this.storeName,
    required this.review,
  });
  final int id;
  final String reporter, reason, status, statusLabel, storeName;
  final DateTime createdAt;
  final StoreReview review;
  bool get pending => status == 'menunggu';
  factory ModerationReport.fromJson(Map<String, dynamic> json) {
    final review = json['ulasan'] as Map<String, dynamic>;
    return ModerationReport(
      id: (json['id'] as num).toInt(),
      reporter: (json['pelapor'] as Map<String, dynamic>)['nama'] as String,
      reason: json['alasan'] as String,
      status: json['status'] as String,
      statusLabel: json['status_display'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      storeName: (review['toko'] as Map<String, dynamic>)['nama'] as String,
      review: StoreReview.fromJson(review),
    );
  }
}

class ModerationPageData {
  const ModerationPageData({
    required this.count,
    required this.hasNext,
    required this.reports,
  });
  final int count;
  final bool hasNext;
  final List<ModerationReport> reports;
  factory ModerationPageData.fromJson(Map<String, dynamic> json) =>
      ModerationPageData(
        count: (json['count'] as num).toInt(),
        hasNext: json['next'] != null,
        reports: (json['laporan'] as List)
            .map(
              (item) => ModerationReport.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
      );
}

class ModerationService {
  const ModerationService(this.client);
  final ApiClient client;
  Future<ModerationPageData> list({
    String status = 'menunggu',
    int page = 1,
  }) async {
    final data = await client.getJson(
      ApiEndpoints.reviewReports,
      queryParameters: {'status': status, 'page': '$page'},
    );
    try {
      return ModerationPageData.fromJson(data as Map<String, dynamic>);
    } on Object {
      throw const ApiException(message: 'Format data laporan tidak sesuai.');
    }
  }

  Future<void> act(int reportId, ModerationAction action) async {
    await client.patchJson(
      ApiEndpoints.reviewReport(reportId),
      body: {'aksi': action.value},
    );
  }
}
