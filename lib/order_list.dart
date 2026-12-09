import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
      final data = await _service.list(
        status: _status,
        page: page,
      );

      if (!mounted || request != _request) return;

      setState(() {
        if (!append) _orders.clear();

        final ids = _orders.map((e) => e.id).toSet();

        _orders.addAll(
          data.orders.where((e) => ids.add(e.id)),
        );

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
          profileLabel: widget.profileLabel,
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
          dashboardMetric(
            'Pesanan Diproses',
            '${data.summary['diproses']}',
          ),
          dashboardMetric(
            'Pesanan Dikirim',
            '${data.summary['dikirim']}',
          ),
          dashboardMetric(
            'Pesanan Selesai',
            '${data.summary['selesai']}',
          ),
          DropdownButtonFormField<String>(
            key: const Key('orders-status'),
            initialValue: _status,
            isExpanded: true,
            hint: Text(
              'Filter Berdasarkan Status',
              style: GoogleFonts.prompt(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
            selectedItemBuilder: (BuildContext context) {
              return [
                'Semua Status',
                'Diproses',
                'Dikirim',
                'Selesai',
              ].map((status) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    status,
                    style: GoogleFonts.prompt(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                );
              }).toList();
            },
            decoration: const InputDecoration(
              filled: true,
              fillColor: Color(0xFF3F5B4A),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
            ),
            icon: const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white,
            ),
            dropdownColor: Colors.white,
            style: GoogleFonts.prompt(
              color: Colors.white,
              fontSize: 14,
            ),
            items: [
              DropdownMenuItem<String>(
                value: null,
                child: Text(
                  'Semua Status',
                  style: GoogleFonts.prompt(
                    color: const Color(0xFF26352E),
                    fontSize: 14,
                  ),
                ),
              ),
              DropdownMenuItem<String>(
                value: 'diproses',
                child: Text(
                  'Diproses',
                  style: GoogleFonts.prompt(
                    color: const Color(0xFF26352E),
                    fontSize: 14,
                  ),
                ),
              ),
              DropdownMenuItem<String>(
                value: 'dikirim',
                child: Text(
                  'Dikirim',
                  style: GoogleFonts.prompt(
                    color: const Color(0xFF26352E),
                    fontSize: 14,
                  ),
                ),
              ),
              DropdownMenuItem<String>(
                value: 'selesai',
                child: Text(
                  'Selesai',
                  style: GoogleFonts.prompt(
                    color: const Color(0xFF26352E),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
            onChanged: (value) {
              _status = value;
              _load();
            },
          ),
          const SizedBox(height: 14),
          Text('${data.count} pesanan sesuai filter'),
          const SizedBox(height: 12),
          if (_orders.isEmpty)
            const Text('Belum ada pesanan sesuai filter.'),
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
            Text(
              _moreError!,
              textAlign: TextAlign.center,
            ),
          if (data.hasNext)
            OutlinedButton(
              key: const Key('orders-more'),
              onPressed: _loadingMore
                  ? null
                  : () => _load(append: true),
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

  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

// ======================================================
// DETAIL PESANAN
// ======================================================

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.orderId,
    required this.role,
    required this.service,
    this.profileLabel = '',
  });

  final int orderId;
  final AppUserRole role;
  final OrderService service;
  final String profileLabel;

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

  // Mengambil detail pesanan dari API.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final order = await widget.service.detail(widget.orderId);

      if (mounted) {
        setState(() => _order = order);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = dashboardError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // Mengubah status pesanan.
  Future<void> _change(String action) async {
    if (_busy) return;

    // Dialog ditampilkan sebelum loading dimulai.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
          action == 'ship'
              ? 'Kirim pesanan?'
              : 'Selesaikan pesanan?',
        ),
        content: Text(
          action == 'ship'
              ? 'Konfirmasi bahwa pesanan sudah dikirim ke pembeli.'
              : 'Konfirmasi bahwa barang sudah diterima. '
                  'Pesanan selesai dapat diberi ulasan.',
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

    // Tidak mengirim request jika pengguna membatalkan.
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);

    try {
      final order = await widget.service.changeStatus(
        widget.orderId,
        action,
      );

      if (!mounted) return;

      setState(() => _order = order);

      _message('Status pesanan diperbarui.');
    } catch (error) {
      if (mounted) {
        _message(dashboardError(error));

        // Sinkronisasi ulang dengan status resmi server.
        await _load();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Membuka halaman ulasan produk.
  Future<void> _writeReview(OrderLine item) async {
    if (_busy || item.productId == null) return;

    setState(() => _busy = true);

    try {
      final product = await widget.service.reviewProduct(
        item.productId!,
      );

      if (!mounted) return;

      if (product.id != item.productId ||
          product.seller == null ||
          product.seller!.id <= 0) {
        throw const FormatException(
          'Data produk tidak lengkap.',
        );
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
      if (mounted) {
        _message(dashboardError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Kotak informasi sesuai desain Figma.
  Widget _section({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.changa(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1A2F35),
            ),
          ),
          const SizedBox(height: 5),
          child,
        ],
      ),
    );
  }

  // Baris label dan informasi.
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              '$label :',
              style: GoogleFonts.notoSansKannada(
                fontSize: 11,
                color: const Color(0xFF1A2F35),
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: GoogleFonts.notoSansKannada(
                fontSize: 11,
                color: const Color(0xFF1A2F35),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Isi halaman detail pesanan.
  Widget _buildOrderContent(StoreOrder order) {
    final isBuyer = widget.role == AppUserRole.buyer;

    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 12, 17, 20),
      children: [
        // RINCIAN BARANG
        _section(
          title: 'Rincian Barang',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < order.items.length; i++) ...[
                _infoRow(
                  'Nama Barang',
                  order.items[i].name,
                ),
                OrderProductRow(
                  item: order.items[i],
                  service: widget.service,
                  seller: widget.role == AppUserRole.seller,
                  detailed: true,
                ),
                if (i != order.items.length - 1)
                  const Divider(height: 12),
              ],
              _infoRow(
                'Ongkir',
                dashboardMoney(order.shippingCost),
              ),
              const Divider(color: Color(0xFFE0E0E0)),
              Text(
                'Total : ${dashboardMoney(order.total)}',
                style: GoogleFonts.changa(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1A2F35),
                ),
              ),
            ],
          ),
        ),

        // INFORMASI PEMBELI
        _section(
          title: 'Informasi Pembeli',
          child: Column(
            children: [
              _infoRow('Nama', order.recipient),
              _infoRow('Telepon', order.phone),
              _infoRow('Alamat', order.address),
            ],
          ),
        ),

        // CATATAN PEMBELI
        _section(
          title: 'Catatan Pembeli',
          child: Text(
            'Catatan pembeli belum tersedia.',
            style: GoogleFonts.notoSansKannada(
              fontSize: 11,
              color: const Color(0xFF1A2F35),
            ),
          ),
        ),

        // PEMBAYARAN
        _section(
          title: 'Pembayaran',
          child: Column(
            children: [
              _infoRow(
                'Metode Pembayaran',
                order.payment,
              ),
              _infoRow(
                'Status Pembayaran',
                'Belum tersedia',
              ),
            ],
          ),
        ),

        // KONFIRMASI PESANAN
        _section(
          title: 'Konfirmasi Pesanan',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoRow(
                'Status Pesanan',
                order.statusLabel,
              ),
              const SizedBox(height: 8),

              // Aksi Seller.
              if (widget.role == AppUserRole.seller &&
                  order.status == 'diproses')
                SizedBox(
                  height: 30,
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('ship-order'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF4D665D),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    onPressed: _busy
                        ? null
                        : () => _change('ship'),
                    child: const Text(
                      'Tandai Dikirim',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),

              // Aksi Buyer.
              if (widget.role == AppUserRole.buyer &&
                  order.status == 'dikirim')
                SizedBox(
                  height: 30,
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('complete-order'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF4D665D),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    onPressed: _busy
                        ? null
                        : () => _change('complete'),
                    child: const Text(
                      'Pesanan Diterima',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),

              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],
          ),
        ),

        // ULASAN PRODUK - KOTAK PALING BAWAH
        if (isBuyer && order.status == 'selesai')
          _section(
            title: 'Ulasan Produk',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < order.items.length; i++)
                  Align(
                    alignment: Alignment.centerRight,
                    child: order.items[i].productId == null
                        ? const Text(
                            'Produk sudah dihapus; ulasan baru tidak tersedia.',
                            style: TextStyle(fontSize: 10),
                          )
                        : TextButton(
                            key: Key('order-review-$i'),
                            onPressed: _busy
                                ? null
                                : () => _writeReview(order.items[i]),
                            child: Text(
                              'Tulis Ulasan - ${order.items[i].name}',
                            ),
                          ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // Tampilan halaman detail.
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: const Color(0xFFE9F3CF),
        bottomNavigationBar: AppBottomNavigationBar(
          role: widget.role,
          currentRoute: widget.role == AppUserRole.buyer
              ? AppRouteNames.purchaseHistory
              : AppRouteNames.orders,
          profileLabel: widget.profileLabel,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Header halaman.
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(
                      child: Text(
                        'Detail Pesanan #${widget.orderId}',
                        style: GoogleFonts.changa(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1A2F35),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Konten halaman.
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!),
                                TextButton(
                                  onPressed: _load,
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          )
                        : _order == null
                            ? const Center(
                                child: Text(
                                  'Pesanan tidak ditemukan.',
                                ),
                              )
                            : _buildOrderContent(_order!),
              ),
            ],
          ),
        ),
      ),
    );
  }
}