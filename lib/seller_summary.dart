import 'package:flutter/material.dart';

import 'dashboard/dashboard_service.dart';
import 'dashboard/dashboard_widgets.dart';
import 'navigation/app_route_names.dart';
import 'navigation/app_user_role.dart';
import 'reviews/screens/store_reviews_page.dart';
import 'theme/app_color.dart';
import 'user/user_session.dart';
import 'widgets/app_bottom_navigation.dart';

class RingkasanPage extends StatefulWidget {
  const RingkasanPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
    this.service,
  });
  final AppUserRole role;
  final String profileLabel;
  final DashboardService? service;
  @override
  State<RingkasanPage> createState() => _RingkasanPageState();
}

class _RingkasanPageState extends State<RingkasanPage> {
  late final DashboardService _service;
  SellerSummary? _data;
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? DashboardService(UserSession.apiClient);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.summary();
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (mounted) setState(() => _error = dashboardError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _chart(SellerSummary data) => DashboardCard(
    title: 'Penjualan Seminggu Terakhir',
    child: data.chart.isEmpty
        ? const Text('Belum ada data penjualan.')
        : Column(
            children: [
              SizedBox(
                height: 120 + MediaQuery.textScalerOf(context).scale(24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final point in data.chart)
                      Expanded(
                        child: Semantics(
                          label:
                              '${point.label}: ${dashboardMoney(point.revenue)}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: 24,
                                child: point.highest
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          dashboardMoney(point.revenue),
                                          maxLines: 1,
                                          style: const TextStyle(fontSize: 9),
                                        ),
                                      )
                                    : null,
                              ),
                              SizedBox(
                                height: 90,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    width: 22,
                                    height: point.percentage * .9,
                                    color: point.highest
                                        ? AppColors.orange
                                        : const Color(0xFFA39284),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: MediaQuery.textScalerOf(context)
                                    .scale(24),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    point.label,
                                    maxLines: 1,
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (data.chart.every((p) => p.revenue == 0))
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Belum ada penjualan selesai dalam 7 hari terakhir.',
                  ),
                ),
            ],
          ),
  );
  Widget _rating(SellerSummary data) => DashboardCard(
    title: 'Rating Toko',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          children: [
            for (var i = 0; i < 5; i++)
              Icon(
                data.rating >= i + 1
                    ? Icons.star
                    : data.rating > i
                    ? Icons.star_half
                    : Icons.star_border,
                size: 32,
                color: Colors.amber,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${data.rating.toStringAsFixed(1)} / 5.0 · ${data.reviewCount} ulasan',
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(
            context,
            AppRouteNames.storeReviews,
            arguments: StoreReviewsArguments(storeId: data.storeId),
          ),
          child: const Text('Lihat Ulasan Toko'),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    bottomNavigationBar: AppBottomNavigationBar(
      role: widget.role,
      currentRoute: AppRouteNames.sellerSummary,
      profileLabel: widget.profileLabel,
      onReselect: _load,
    ),
    body: SafeArea(
      child: DashboardBody<SellerSummary>(
        loading: _loading,
        error: _error,
        data: _data,
        reload: _load,
        children: (data) => [
          Text(
            'Selamat datang, ${data.storeName}!',
            style: const TextStyle(
              fontFamily: 'ReviewPrompt',
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          dashboardMetric('Jumlah Produk', '${data.products}'),
          dashboardMetric('Jumlah Pesanan', '${data.orders}'),
          dashboardMetric('Pendapatan Bulan Ini', dashboardMoney(data.revenue)),
          _chart(data),
          dashboardBest(data.best),
          _rating(data),
        ],
      ),
    ),
  );
}
