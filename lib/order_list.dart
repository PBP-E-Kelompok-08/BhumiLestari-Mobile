import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/theme/app_color.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';
import 'package:bhumilestari_mobile/cart/services/cart_api.dart';

class PesananPage extends StatefulWidget {
  const PesananPage({
    super.key,
    this.role = AppUserRole.seller,
    this.profileLabel = '',
  });

  final AppUserRole role;
  final String profileLabel;

  @override
  State<PesananPage> createState() => _PesananPageState();
}

class _PesananPageState extends State<PesananPage> {
  final CartApi _cartApi = CartApi();

  List<dynamic> orders = [];
  Map<String, dynamic> summary = {};

  bool isLoading = true;
  String? error;
  String? selectedStatus;

  bool get isSeller => widget.role == AppUserRole.seller;

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final response = await _cartApi.getOrders(
        status: selectedStatus,
      );

      if (!mounted) return;

      setState(() {
        orders = response['orders'] is List
            ? response['orders']
            : [];

        summary = response['summary'] is Map
            ? Map<String, dynamic>.from(response['summary'])
            : {};

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = _cartApi.errorMessage(e);
        isLoading = false;
      });
    }
  }

  int getSummary(String key) {
    return int.tryParse('${summary[key] ?? 0}') ?? 0;
  }

  String formatRupiah(dynamic value) {
    final number = int.tryParse('$value') ?? 0;
    final formatted = number.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'Rp $formatted';
  }

  String formatDate(dynamic value) {
    final date = DateTime.tryParse('$value')?.toLocal();

    if (date == null) return '-';

    const months = [
      'Januari', 'Februari', 'Maret', 'April',
      'Mei', 'Juni', 'Juli', 'Agustus',
      'September', 'Oktober', 'November', 'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Color statusColor(String status) {
    switch (status) {
      case 'diproses':
        return const Color(0xFFFFC83D);
      case 'dikirim':
        return const Color(0xFFA3B36B);
      case 'selesai':
        return Colors.grey.shade300;
      default:
        return Colors.grey.shade300;
    }
  }

  String orderDescription(Map<String, dynamic> order) {
    final items = order['items'] is List
        ? order['items'] as List
        : [];

    if (items.isEmpty) return 'Tidak ada detail produk';

    return items.map((item) {
      final name = item['product_name'] ?? 'Produk';
      final quantity = item['quantity'] ?? 0;
      return '$name ($quantity)';
    }).join(', ');
  }

  Widget ringkasan(String judul, int jumlah) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: GoogleFonts.prompt(fontSize: 14)),
          const SizedBox(height: 6),
          Text(
            '$jumlah',
            style: GoogleFonts.prompt(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> updateStatus(int orderId, String action) async {
    try {
      await _cartApi.updateOrderStatus(
        orderId: orderId,
        action: action,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'ship'
                ? 'Pesanan berhasil dikirim.'
                : 'Pesanan berhasil diselesaikan.',
          ),
        ),
      );

      await loadOrders();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_cartApi.errorMessage(e))),
      );
    }
  }

  Future<void> showOrderDetail(int orderId) async {
    try {
      final order = await _cartApi.getOrderDetail(orderId);

      if (!mounted) return;

      final items = order['items'] is List
          ? order['items'] as List
          : [];

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              'Detail Pesanan #$orderId',
              style: GoogleFonts.prompt(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Status: ${order['status_display'] ?? order['status'] ?? '-'}',
                    style: GoogleFonts.prompt(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Toko: ${order['store_name'] ?? '-'}',
                    style: GoogleFonts.prompt(fontSize: 12),
                  ),
                  Text(
                    'Penerima: ${order['recipient_name'] ?? '-'}',
                    style: GoogleFonts.prompt(fontSize: 12),
                  ),
                  Text(
                    'Alamat: ${order['shipping_address'] ?? '-'}',
                    style: GoogleFonts.prompt(fontSize: 12),
                  ),
                  const Divider(),
                  Text(
                    'Produk:',
                    style: GoogleFonts.prompt(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  ...items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '${item['product_name']} (${item['quantity']}) - ${formatRupiah(item['line_total'])}',
                        style: GoogleFonts.prompt(fontSize: 12),
                      ),
                    );
                  }),
                  const Divider(),
                  Text(
                    'Total: ${formatRupiah(order['total_price'])}',
                    style: GoogleFonts.prompt(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Pengiriman: ${order['shipping_method_display'] ?? '-'}',
                    style: GoogleFonts.prompt(fontSize: 12),
                  ),
                  Text(
                    'Pembayaran: ${order['payment_method_display'] ?? '-'}',
                    style: GoogleFonts.prompt(fontSize: 12),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_cartApi.errorMessage(e))),
      );
    }
  }

  Widget pesanan(Map<String, dynamic> order) {
    final id = int.tryParse('${order['id']}') ?? 0;
    final status = '${order['status'] ?? ''}';
    final statusDisplay = '${order['status_display'] ?? status}';

    final deskripsi = isSeller
        ? '${order['recipient_name'] ?? '-'} - ${orderDescription(order)}'
        : orderDescription(order);

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'No. Pesanan #$id',
                style: GoogleFonts.prompt(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: statusColor(status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusDisplay,
                  style: GoogleFonts.prompt(fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            deskripsi,
            style: GoogleFonts.prompt(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Total: ${formatRupiah(order['total_price'])}',
            style: GoogleFonts.prompt(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatDate(order['created_at']),
            style: GoogleFonts.prompt(fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => showOrderDetail(id),
                child: Text(
                  'Lihat Detail',
                  style: GoogleFonts.prompt(
                    fontSize: 10,
                    color: const Color(0xFF3F5B4A),
                  ),
                ),
              ),

              if (isSeller && status == 'diproses')
                ElevatedButton(
                  onPressed: () => updateStatus(id, 'ship'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3F5B4A),
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    'Kirim Pesanan',
                    style: GoogleFonts.prompt(fontSize: 10),
                  ),
                ),

              if (!isSeller && status == 'dikirim')
                ElevatedButton(
                  onPressed: () => updateStatus(id, 'complete'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3F5B4A),
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    'Pesanan Diterima',
                    style: GoogleFonts.prompt(fontSize: 10),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNavigationBar(
        role: widget.role,
        currentRoute: isSeller
            ? AppRouteNames.orders
            : AppRouteNames.purchaseHistory,
        profileLabel: widget.profileLabel,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadOrders,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                isSeller ? 'Transaksi dan Pesanan' : 'Riwayat Beli',
                style: GoogleFonts.changa(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),

              if (isSeller) ...[
                ringkasan('Pesanan Baru', getSummary('diproses')),
                ringkasan('Pesanan Dikirim', getSummary('dikirim')),
                ringkasan('Pesanan Selesai', getSummary('selesai')),
              ],

              Container(
                color: const Color(0xFF3F5B4A),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                margin: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: selectedStatus,
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    hint: Text(
                      'Filter Berdasarkan Status',
                      style: GoogleFonts.prompt(
                        fontSize: 11,
                        color: Colors.white,
                      ),
                    ),
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.white,
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Semua Status',
                            style: GoogleFonts.prompt(fontSize: 12)),
                      ),
                      DropdownMenuItem<String?>(
                        value: 'diproses',
                        child: Text('Baru',
                            style: GoogleFonts.prompt(fontSize: 12)),
                      ),
                      DropdownMenuItem<String?>(
                        value: 'dikirim',
                        child: Text('Dikirim',
                            style: GoogleFonts.prompt(fontSize: 12)),
                      ),
                      DropdownMenuItem<String?>(
                        value: 'selesai',
                        child: Text('Selesai',
                            style: GoogleFonts.prompt(fontSize: 12)),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        selectedStatus = value;
                      });
                      loadOrders();
                    },
                  ),
                ),
              ),

              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error != null)
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Gagal memuat pesanan:\n$error',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: loadOrders,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              else if (orders.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: Center(
                    child: Text(
                      'Belum ada pesanan.',
                      style: GoogleFonts.prompt(fontSize: 12),
                    ),
                  ),
                )
              else
                ...orders.map((order) {
                  return pesanan(
                    Map<String, dynamic>.from(order),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
