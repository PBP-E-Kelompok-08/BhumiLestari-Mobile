import 'package:flutter/material.dart';

import '../services/api_exception.dart';
import '../theme/app_color.dart';
import 'dashboard_service.dart';

String dashboardMoney(int value) =>
    'Rp. ${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';

String dashboardError(Object error) {
  if (error is ApiException) {
    if (error.statusCode == 401) return 'Sesi berakhir. Silakan login kembali.';
    if (error.statusCode == 403) {
      return 'Akun ini tidak memiliki akses ke halaman ini.';
    }
    return error.message;
  }
  return 'Data belum dapat dimuat. Coba lagi.';
}

class DashboardCard extends StatelessWidget {
  const DashboardCard({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    color: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'ReviewPrompt',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

Widget dashboardMetric(String title, String value) => DashboardCard(
  title: title,
  child: Text(
    value,
    style: const TextStyle(
      fontFamily: 'ReviewPrompt',
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: AppColors.textDark,
    ),
  ),
);

Widget dashboardBest(List<BestSellingProduct> products) => DashboardCard(
  title: 'Produk Terlaris',
  child: products.isEmpty
      ? const Text('Belum ada produk terjual pada periode ini.')
      : Column(
          children: [
            for (var i = 0; i < products.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text('${i + 1}. ${products[i].name}')),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        '${products[i].units} terjual\n${dashboardMoney(products[i].revenue)}',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
);

class DashboardBody<T> extends StatelessWidget {
  const DashboardBody({
    super.key,
    required this.loading,
    required this.error,
    required this.data,
    required this.reload,
    required this.children,
  });
  final bool loading;
  final String? error;
  final T? data;
  final Future<void> Function() reload;
  final List<Widget> Function(T) children;
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: reload, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }
    if (data == null) return const SizedBox.shrink();
    return RefreshIndicator(
      onRefresh: reload,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          children: children(data as T),
        ),
      ),
    );
  }
}
