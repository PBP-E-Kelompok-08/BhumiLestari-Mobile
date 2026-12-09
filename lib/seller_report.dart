import 'package:flutter/material.dart';

import 'dashboard/dashboard_service.dart';
import 'dashboard/dashboard_widgets.dart';
import 'navigation/app_route_names.dart';
import 'navigation/app_user_role.dart';
import 'theme/app_color.dart';
import 'user/user_session.dart';
import 'widgets/app_bottom_navigation.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
    this.service,
  });
  final AppUserRole role;
  final String profileLabel;
  final DashboardService? service;
  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  late final DashboardService _service;
  SalesReport? _data;
  String _period = 'bulanan';
  int _request = 0;
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? DashboardService(UserSession.apiClient);
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.report(_period);
      if (mounted && request == _request) setState(() => _data = data);
    } catch (error) {
      if (mounted && request == _request) {
        setState(() => _error = dashboardError(error));
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Widget _reviews(SalesReport data) {
    final cards = data.reviewCards;
    final rows = data.reviewRows;
    return DashboardCard(
      title: 'Ulasan dan Rating',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final card in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${card.label}: ${card.value.replaceAll(',', '.').replaceAll('/ 5.0', '/ 5')}',
              ),
            ),
          const Divider(),
          Text(
            data.reviewTitle,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Belum ada ulasan pada periode ini.'),
            ),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(row.name)),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      '${row.rating.replaceAll(',', '.')} / 5 · ${row.count} ulasan',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    bottomNavigationBar: AppBottomNavigationBar(
      role: widget.role,
      currentRoute: AppRouteNames.salesReport,
      profileLabel: widget.profileLabel,
      onReselect: _load,
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Laporan dan Analisis Penjualan',
                  style: TextStyle(
                    fontFamily: 'ReviewPrompt',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  key: const Key('sales-period'),
                  initialValue: _period,
                  decoration: const InputDecoration(
                    labelText: 'Rentang waktu',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'bulanan',
                      child: Text('Bulanan'),
                    ),
                    DropdownMenuItem(
                      value: 'mingguan',
                      child: Text('7 hari terakhir'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null && value != _period) {
                      _period = value;
                      _load();
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: DashboardBody<SalesReport>(
              loading: _loading,
              error: _error,
              data: _data,
              reload: _load,
              children: (data) => [
                Text(data.role == 'admin' ? 'Seluruh toko' : 'Toko milikmu'),
                const SizedBox(height: 10),
                dashboardMetric(
                  'Total Pendapatan',
                  dashboardMoney(data.revenue),
                ),
                dashboardMetric(
                  'Rata-rata Pesanan',
                  dashboardMoney(data.averageOrder),
                ),
                dashboardMetric('Pertumbuhan', data.growth),
                dashboardBest(data.best),
                _reviews(data),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
