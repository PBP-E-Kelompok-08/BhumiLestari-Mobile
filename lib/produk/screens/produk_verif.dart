// Letak: tetap di lokasi file lama (yang berisi ProductVerificationPage)

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bhumilestari_mobile/config/api_endpoints.dart';
import 'package:bhumilestari_mobile/produk/model/produk_verif.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/app_user_role.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';
import 'package:bhumilestari_mobile/widgets/app_bottom_navigation.dart';
import 'package:bhumilestari_mobile/produk/widgets/produk_verif_widget.dart';

String get _productsRoot =>
    ApiEndpoints.products.replaceFirst(RegExp(r'/+$'), '');

String get _verificationBase => '$_productsRoot/verifikasi/';

String _verificationDetail(String id) => '$_productsRoot/$id/tinjau/';

const _webVerificationUrl = '';

class ProductVerificationPage extends StatefulWidget {
  const ProductVerificationPage({super.key});

  @override
  State<ProductVerificationPage> createState() =>
      _ProductVerificationPageState();
}

class _ProductVerificationPageState extends State<ProductVerificationPage> {
  final _api = UserSession.apiClient;

  VerifStatus? _filter; // null = semua
  List<VerifProduct> _products = [];
  int _pending = 0;
  int _verified = 0;
  int _rejected = 0;
  bool _loading = true;
  String? _error;
  String _name = '';

  @override
  void initState() {
    super.initState();
    _loadName();
    _load();
  }

  // UserSession.user hanya cache di memori; currentUser() mengisinya dari profil.
  Future<void> _loadName() async {
    final user = await UserSession.currentUser();
    if (!mounted || user == null) return;
    final name = (user['name'] ?? user['username'] ?? '').toString();
    if (name.isNotEmpty) {
      setState(() => _name = name);
    }
  }

  String _messageFor(Object e) {
    if (e is ApiException) {
      if (e.statusCode == 403) {
        return 'Halaman ini hanya untuk admin.';
      }
      if (e.statusCode == 401) {
        return 'Sesi login berakhir. Silakan login kembali.';
      }
    }
    return apiErrorMessage(e);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final Map<String, String> params = {'page_size': '50'};
      if (_filter != null) {
        params['status'] = _filter!.name;
      }

      final response = await _api.getJson(
        _verificationBase,
        queryParameters: params,
      );
      final res = response as Map<String, dynamic>;
      if (!mounted) return;

      final summary = res['summary'] as Map<String, dynamic>;
      final List<VerifProduct> products = [];
      for (final item in res['products'] as List) {
        products.add(VerifProduct.fromJson(item as Map<String, dynamic>));
      }

      setState(() {
        _pending = summary['pending'] as int;
        _verified = summary['verified'] as int;
        _rejected = summary['rejected'] as int;
        _products = products;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _messageFor(e);
        _loading = false;
      });
    }
  }

  Future<void> _review(
    VerifProduct p,
    Map<String, String> body,
    String okMsg,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.patchJson(_verificationDetail(p.id), body: body);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(okMsg)));
      await _load();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(_messageFor(e))));
    }
  }

  Future<void> _approve(VerifProduct p) {
    return _review(p, {'action': 'approve'}, 'Produk disetujui.');
  }

  Future<void> _reject(VerifProduct p) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const RejectDialog(),
    );
    if (reason == null) return;
    await _review(p, {'action': 'reject', 'reason': reason}, 'Produk ditolak.');
  }

  // Buka dokumen verifikasi penjual.
  Future<void> _openDocument(VerifProduct p) async {
    final messenger = ScaffoldMessenger.of(context);

    // 1) Kalau API mengirim URL dokumen, buka langsung.
    // 2) Kalau tidak, buka halaman verifikasi web admin (jika diisi).
    String raw = _webVerificationUrl;
    if (p.documentUrl != null && p.documentUrl!.isNotEmpty) {
      raw = p.documentUrl!;
    }

    if (raw.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Dokumen belum bisa dibuka dari aplikasi. Buka lewat halaman admin web.',
          ),
        ),
      );
      return;
    }

    var uri = Uri.parse(raw);
    if (!uri.hasScheme) {
      uri = Uri.parse(ApiEndpoints.products).resolve(raw);
    }

    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka dokumen.')),
      );
    }
  }

  // Isi daftar produk (loading / error / kosong / daftar kartu)
  List<Widget> _buildProductList() {
    if (_loading) {
      return [
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(color: verifForest)),
        ),
      ];
    }

    if (_error != null) {
      return [ErrorState(message: _error!, onRetry: _load)];
    }

    if (_products.isEmpty) {
      return [const EmptyState()];
    }

    final List<Widget> items = [];
    for (final p in _products) {
      items.add(
        VerifProductCard(
          product: p,
          onApprove: () => _approve(p),
          onReject: () => _reject(p),
          onOpenDocument: () => _openDocument(p),
        ),
      );
      items.add(const SizedBox(height: 14));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [
      const Text(
        'Verifikasi Produk',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: verifInk,
        ),
      ),
      const SizedBox(height: 18),
      SummaryCard(label: 'Menunggu', value: _pending),
      const SizedBox(height: 14),
      SummaryCard(label: 'Terverifikasi', value: _verified),
      const SizedBox(height: 14),
      SummaryCard(label: 'Ditolak', value: _rejected),
      const SizedBox(height: 28),
      StatusFilter(
        value: _filter,
        onChanged: (v) {
          setState(() => _filter = v);
          _load();
        },
      ),
      const SizedBox(height: 16),
    ];
    children.addAll(_buildProductList());

    return Scaffold(
      backgroundColor: verifBg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            children: children,
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        role: AppUserRole.admin,
        currentRoute: AppRouteNames.productVerification,
        profileLabel: _name,
      ),
    );
  }
}
