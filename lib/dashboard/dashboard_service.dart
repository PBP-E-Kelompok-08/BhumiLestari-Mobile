import '../config/api_endpoints.dart';
import '../services/api_client.dart';

Map<String, dynamic> dashboardMap(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Format respons dashboard tidak sesuai.');
  }
  return value;
}

int dashboardInt(Object? value) => (value as num).toInt();

class BestSellingProduct {
  BestSellingProduct(Map<String, dynamic> json)
    : name = json['product_name'] as String,
      units = dashboardInt(json['units_sold']),
      revenue = dashboardInt(json['revenue']);
  final String name;
  final int units, revenue;
}

class RevenuePoint {
  RevenuePoint(Map<String, dynamic> json)
    : label = json['label'] as String,
      revenue = dashboardInt(json['revenue']),
      percentage = dashboardInt(json['height_percentage']).clamp(0, 100),
      highest = json['is_highest'] == true;
  final String label;
  final int revenue, percentage;
  final bool highest;
}

class SellerSummary {
  SellerSummary(Map<String, dynamic> json)
    : storeId = dashboardInt(json['store_id']),
      storeName = json['store_name'] as String,
      products = dashboardInt(json['product_count']),
      orders = dashboardInt(json['order_count']),
      revenue = dashboardInt(json['monthly_revenue']),
      chart = (json['revenue_chart'] as List)
          .map((e) => RevenuePoint(dashboardMap(e)))
          .toList(),
      best = (json['best_selling_products'] as List)
          .map((e) => BestSellingProduct(dashboardMap(e)))
          .toList(),
      rating =
          (dashboardMap(dashboardMap(json['reviews'])['ringkasan'])['rata_rata']
                  as num)
              .toDouble(),
      reviewCount = dashboardInt(
        dashboardMap(dashboardMap(json['reviews'])['ringkasan'])['total'],
      );
  final int storeId, products, orders, revenue;
  final String storeName;
  final List<RevenuePoint> chart;
  final List<BestSellingProduct> best;
  final double rating;
  final int reviewCount;
}

class SalesReport {
  SalesReport(Map<String, dynamic> json)
    : period = json['period'] as String,
      role = json['role'] as String,
      revenue = dashboardInt(json['revenue']),
      averageOrder = dashboardInt(json['average_order_value']),
      growth = json['growth'] as String,
      best = (json['best_selling_products'] as List)
          .map((e) => BestSellingProduct(dashboardMap(e)))
          .toList(),
      reviewTitle = dashboardMap(json['reviews'])['judul_tabel'] as String,
      reviewCards = (dashboardMap(json['reviews'])['kartu'] as List)
          .map((e) => ReviewMetric(dashboardMap(e)))
          .toList(),
      reviewRows = (dashboardMap(json['reviews'])['baris'] as List)
          .map((e) => ReviewBreakdown(dashboardMap(e)))
          .toList();
  final String period, role, growth;
  final int revenue, averageOrder;
  final List<BestSellingProduct> best;
  final String reviewTitle;
  final List<ReviewMetric> reviewCards;
  final List<ReviewBreakdown> reviewRows;
}

class ReviewMetric {
  ReviewMetric(Map<String, dynamic> json)
    : label = json['label'] as String,
      value = switch (json['nilai']) {
        String value => value,
        num value => '$value',
        _ => throw const FormatException('Nilai laporan ulasan tidak sesuai.'),
      };
  final String label, value;
}

class ReviewBreakdown {
  ReviewBreakdown(Map<String, dynamic> json)
    : name = json['nama'] as String,
      count = dashboardInt(json['jumlah']),
      rating = json['rata'] as String;
  final String name, rating;
  final int count;
}

class DashboardService {
  const DashboardService(this.client);
  final ApiClient client;

  Future<SellerSummary> summary() async => SellerSummary(
    dashboardMap(await client.getJson(ApiEndpoints.sellerSummary)),
  );

  Future<SalesReport> report(String period) async {
    if (!{'mingguan', 'bulanan'}.contains(period)) {
      throw ArgumentError.value(period, 'period');
    }
    return SalesReport(
      dashboardMap(
        await client.getJson(
          ApiEndpoints.salesReport,
          queryParameters: {'period': period},
        ),
      ),
    );
  }
}
