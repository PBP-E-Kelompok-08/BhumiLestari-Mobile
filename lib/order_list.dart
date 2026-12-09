import 'package:flutter/material.dart';

import 'dashboard/dashboard_widgets.dart';
import 'navigation/app_route_names.dart';
import 'navigation/app_user_role.dart';
import 'orders/order_service.dart';
import 'orders/order_product_row.dart';
import 'reviews/review_service.dart';
import 'reviews/screens/review_form_page.dart';
import 'theme/app_color.dart';
import 'user/user_session.dart';
import 'widgets/app_bottom_navigation.dart';

class PesananPage extends StatefulWidget {
  const PesananPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
    this.service,
  });
  final AppUserRole role;
  final String profileLabel;
  final OrderService? service;
  @override
  State<PesananPage> createState() => _PesananPageState();
}

class _PesananPageState extends State<PesananPage> {
  late final OrderService _service;
  final _orders = <StoreOrder>[];
  OrderPageData? _data;
  String? _status, _error, _moreError;
  bool _loading = true, _loadingMore = false;
  int _request = 0, _page = 1;
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? OrderService(UserSession.apiClient);
    _load();
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || _loadingMore || !(_data?.hasNext ?? false))) {
      return;
    }
    final request = ++_request;
    if (!append) _service.refreshProductPhotos();
    final page = append ? _page + 1 : 1;
    setState(() {
      _loading = !append;
      _loadingMore = append;
      _error = null;
      _moreError = null;
    });
    try {
      final data = await _service.list(status: _status, page: page);
      if (!mounted || request != _request) return;
      setState(() {
        if (!append) _orders.clear();
        final ids = _orders.map((e) => e.id).toSet();
        _orders.addAll(data.orders.where((e) => ids.add(e.id)));
        _data = data;
        _page = page;
      });
    } catch (error) {
      if (mounted && request == _request) {
        setState(() {
          if (append) {
            _moreError = dashboardError(error);
          } else {
            _error = dashboardError(error);
          }
        });
      }
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _detail(StoreOrder order) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(
          orderId: order.id,
          role: widget.role,
          service: _service,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    bottomNavigationBar: AppBottomNavigationBar(
      role: widget.role,
      currentRoute: widget.role == AppUserRole.buyer
        ? AppRouteNames.purchaseHistory
        : AppRouteNames.orders,
      profileLabel: widget.profileLabel,
      onReselect: _load,
    ),
    body: SafeArea(
      child: DashboardBody<OrderPageData>(
        loading: _loading,
        error: _error,
        data: _data,
        reload: _load,
        children: (data) => [
          Text(
            widget.role == AppUserRole.buyer
                ? 'Riwayat Pembelian'
                : 'Transaksi dan Pesanan',
            style: const TextStyle(
              fontFamily: 'ReviewPrompt',
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          dashboardMetric('Pesanan Diproses', '${data.summary['diproses']}'),
          dashboardMetric('Pesanan Dikirim', '${data.summary['dikirim']}'),
          dashboardMetric('Pesanan Selesai', '${data.summary['selesai']}'),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: const Key('orders-status'),
            initialValue: _status ?? 'semua',
            decoration: const InputDecoration(
              labelText: 'Filter berdasarkan status',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'semua', child: Text('Semua status')),
              DropdownMenuItem(value: 'diproses', child: Text('Diproses')),
              DropdownMenuItem(value: 'dikirim', child: Text('Dikirim')),
              DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
            ],
            onChanged: (value) {
              _status = value == 'semua' ? null : value;
              _load();
            },
          ),
          const SizedBox(height: 14),
          Text('${data.count} pesanan sesuai filter'),
          const SizedBox(height: 12),
          if (_orders.isEmpty) const Text('Belum ada pesanan sesuai filter.'),
          for (final order in _orders)
            DashboardCard(
              title: 'No. Pesanan #${order.id} · ${order.statusLabel}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.role == AppUserRole.buyer
                        ? order.storeName
                        : order.recipient,
                  ),
                  const SizedBox(height: 6),
                  for (final item in order.items)
                    OrderProductRow(
                      item: item,
                      service: _service,
                      seller: widget.role == AppUserRole.seller,
                    ),
                  const SizedBox(height: 6),
                  Text('Total: ${dashboardMoney(order.total)}'),
                  Text(_date(order.createdAt)),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: Key('order-detail-${order.id}'),
                      onPressed: () => _detail(order),
                      child: const Text('Lihat Detail'),
                    ),
                  ),
                ],
              ),
            ),
          if (_moreError != null)
            Text(_moreError!, textAlign: TextAlign.center),
          if (data.hasNext)
            OutlinedButton(
              key: const Key('orders-more'),
              onPressed: _loadingMore ? null : () => _load(append: true),
              child: Text(
                _loadingMore
                    ? 'Memuat...'
                    : _moreError == null
                    ? 'Muat pesanan lainnya'
                    : 'Coba lagi',
              ),
            ),
        ],
      ),
    ),
  );
}

String _date(DateTime value) {
  final date = value.toLocal();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.orderId,
    required this.role,
    required this.service,
  });
  final int orderId;
  final AppUserRole role;
  final OrderService service;
  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  StoreOrder? _order;
  bool _loading = true, _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await widget.service.detail(widget.orderId);
      if (mounted) setState(() => _order = order);
    } catch (error) {
      if (mounted) setState(() => _error = dashboardError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _change(String action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(
            action == 'ship' ? 'Kirim pesanan?' : 'Selesaikan pesanan?',
          ),
          content: Text(
            action == 'ship'
                ? 'Konfirmasi bahwa pesanan sudah dikirim ke pembeli.'
                : 'Konfirmasi bahwa barang sudah diterima. Pesanan selesai dapat diberi ulasan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Konfirmasi'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final order = await widget.service.changeStatus(widget.orderId, action);
      if (!mounted) return;
      setState(() => _order = order);
      _message('Status pesanan diperbarui.');
    } catch (error) {
      if (mounted) _message(dashboardError(error));
      // Reconcile with server after rejected/stale status transitions.
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _writeReview(OrderLine item) async {
    if (_busy || item.productId == null) return;
    setState(() => _busy = true);
    try {
      final product = await widget.service.reviewProduct(item.productId!);
      if (!mounted) return;
      if (product.id != item.productId ||
          product.seller == null ||
          product.seller!.id <= 0) {
        throw const FormatException('Data produk tidak lengkap.');
      }
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReviewFormPage(
            arguments: ReviewFormArguments(
              storeId: product.seller!.id,
              productId: product.id!,
              productName: product.name,
              storeName: product.seller!.storeName,
              productImageUrl: product.imageUrl,
            ),
            service: ReviewService(widget.service.client),
          ),
        ),
      );
    } catch (error) {
      if (mounted) _message(dashboardError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Pesanan #${widget.orderId}'),
        leading: BackButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: DashboardBody<StoreOrder>(
          loading: _loading,
          error: _error,
          data: _order,
          reload: _load,
          children: (order) => [
            dashboardMetric('Status Pesanan', order.statusLabel),
            DashboardCard(
              title: order.storeName,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.recipient),
                  Text(order.phone),
                  Text(order.address),
                  Text('Pengiriman: ${order.shipping}'),
                  Text('Pembayaran: ${order.payment}'),
                  Text('Tanggal: ${_date(order.createdAt)}'),
                ],
              ),
            ),
            for (var i = 0; i < order.items.length; i++)
              DashboardCard(
                title: order.items[i].name,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderProductRow(
                      item: order.items[i],
                      service: widget.service,
                      seller: widget.role == AppUserRole.seller,
                      detailed: true,
                    ),
                    if (widget.role == AppUserRole.buyer &&
                        order.status == 'selesai')
                      order.items[i].productId == null
                          ? const Text(
                              'Produk sudah dihapus; ulasan baru tidak tersedia.',
                            )
                          : TextButton(
                              key: Key('order-review-$i'),
                              onPressed: _busy
                                  ? null
                                  : () => _writeReview(order.items[i]),
                              child: const Text('Tulis Ulasan'),
                            ),
                  ],
                ),
              ),
            dashboardMetric('Ongkos Kirim', dashboardMoney(order.shippingCost)),
            dashboardMetric('Total Pesanan', dashboardMoney(order.total)),
            if (widget.role == AppUserRole.seller && order.status == 'diproses')
              FilledButton(
                key: const Key('ship-order'),
                onPressed: _busy ? null : () => _change('ship'),
                child: const Text('Tandai Dikirim'),
              ),
            if (widget.role == AppUserRole.buyer && order.status == 'dikirim')
              FilledButton(
                key: const Key('complete-order'),
                onPressed: _busy ? null : () => _change('complete'),
                child: const Text('Pesanan Diterima'),
              ),
          ],
        ),
      ),
    ),
  );
}
