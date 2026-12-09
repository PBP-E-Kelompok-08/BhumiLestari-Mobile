import 'package:flutter/material.dart';

import '../user/user_session.dart';
import 'app_route_names.dart';
import 'app_user_role.dart';

/// Resolve the real signed-in role before showing protected dashboard pages.
class DashboardRoute extends StatefulWidget {
  const DashboardRoute({
    super.key,
    required this.allowed,
    required this.builder,
  });
  final Set<AppUserRole> allowed;
  final Widget Function(AppUserRole role, String profileLabel) builder;
  @override
  State<DashboardRoute> createState() => _DashboardRouteState();
}

class _DashboardRouteState extends State<DashboardRoute> {
  late Future<Map<String, dynamic>?> _user;
  @override
  void initState() {
    super.initState();
    _user = UserSession.currentUser();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: _user,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Sesi belum dapat diperiksa.'),
                TextButton(
                  onPressed: () =>
                      setState(() => _user = UserSession.currentUser()),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      }
      final user = snapshot.data;
      final role = switch (user?['role']) {
        'seller' => AppUserRole.seller,
        'buyer' => AppUserRole.buyer,
        'admin' => AppUserRole.admin,
        _ => AppUserRole.guest,
      };
      if (!widget.allowed.contains(role)) {
        return Scaffold(
          appBar: AppBar(title: const Text('Akses halaman')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    role == AppUserRole.guest
                        ? 'Silakan login untuk membuka halaman ini.'
                        : 'Akun ini tidak memiliki akses ke halaman ini.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pushNamed(
                      context,
                      role == AppUserRole.guest
                          ? AppRouteNames.login
                          : AppRouteNames.products,
                    ),
                    child: Text(
                      role == AppUserRole.guest ? 'Login' : 'Kembali ke Produk',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return widget.builder(
        role,
        '${user?['current_name'] ?? user?['full_name'] ?? user?['username'] ?? ''}',
      );
    },
  );
}
