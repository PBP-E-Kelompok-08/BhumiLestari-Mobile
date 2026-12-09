import 'package:flutter/material.dart';

import '../seller_summary.dart';
import '../seller_report.dart';
import '../order_list.dart';
import 'app_user_role.dart';
import 'dashboard_route.dart';

import 'package:bhumilestari_mobile/account_settings.dart';
import 'package:bhumilestari_mobile/chat.dart';
import 'package:bhumilestari_mobile/menu.dart';
import 'package:bhumilestari_mobile/navigation/app_route_names.dart';
import 'package:bhumilestari_mobile/navigation/feature_placeholder_page.dart';
import 'package:bhumilestari_mobile/produk/screens/produk.dart';
import 'package:bhumilestari_mobile/reviews/screens/store_reviews_page.dart';
import 'package:bhumilestari_mobile/reviews/screens/product_reviews_page.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/reviews/screens/review_form_page.dart';
import 'package:bhumilestari_mobile/reviews/screens/moderation_reports_page.dart';
import 'package:bhumilestari_mobile/user/screens/login.dart';
import 'package:bhumilestari_mobile/user/screens/register.dart';
import 'package:bhumilestari_mobile/cart/cart.dart';

import 'package:bhumilestari_mobile/produk/screens/produk_verif.dart';

abstract final class AppRouter {
  static final Map<String, WidgetBuilder> routes = {
    AppRouteNames.home: (_) => const OurHomePage(),
    AppRouteNames.sellerSummary: (_) => DashboardRoute(
      allowed: const {AppUserRole.seller},
      builder: (role, label) => RingkasanPage(role: role, profileLabel: label),
    ),
    AppRouteNames.products: (_) => const ProdukPage(),
    AppRouteNames.productReviews: (context) {
      final product = ModalRoute.of(context)?.settings.arguments;
      if (product is! Produk ||
          product.seller == null ||
          product.seller!.id <= 0 ||
          (product.id?.trim().isEmpty ?? true)) {
        return const Scaffold(
          body: Center(
            child: Text(
              'Pilih produk yang memiliki data toko terlebih dahulu.',
            ),
          ),
        );
      }
      return ProductReviewsPage(product: product);
    },
    AppRouteNames.writeReview: (context) {
      final arguments = ModalRoute.of(context)?.settings.arguments;
      if (arguments is! ReviewFormArguments ||
          arguments.storeId <= 0 ||
          arguments.productId.isEmpty) {
        return const Scaffold(
          body: Center(
            child: Text(
              'Pilih produk dari pesanan yang selesai terlebih dahulu.',
            ),
          ),
        );
      }
      return ReviewFormPage(arguments: arguments);
    },
    AppRouteNames.storeReviews: (context) {
      final arguments = ModalRoute.of(context)?.settings.arguments;
      if (arguments is! StoreReviewsArguments || arguments.storeId <= 0) {
        return const Scaffold(body: Center(child: Text('Toko belum dipilih.')));
      }
      return StoreReviewsPage(
        storeId: arguments.storeId,
        productId: arguments.productId,
      );
    },
    AppRouteNames.legacyProducts: (_) => const ProdukPage(),
    AppRouteNames.cart: (_) => const CartPage(),
    AppRouteNames.orders: (_) => DashboardRoute(
      allowed: const {AppUserRole.buyer, AppUserRole.seller},
      builder: (role, label) => PesananPage(role: role, profileLabel: label),
    ),
    AppRouteNames.purchaseHistory: (_) => DashboardRoute(
      allowed: const {AppUserRole.buyer},
      builder: (role, label) => PesananPage(role: role, profileLabel: label),
    ),
    AppRouteNames.salesReport: (_) => DashboardRoute(
      allowed: const {AppUserRole.seller, AppUserRole.admin},
      builder: (role, label) => LaporanPage(role: role, profileLabel: label),
    ),
    AppRouteNames.chat: (_) => const ChatEntryPage(),
    AppRouteNames.profile: (_) => const FeaturePlaceholderPage(
      title: 'Profil Pengguna',
      description: 'Profil dan pengaturan akun akan ditampilkan di sini.',
      icon: Icons.person_outline,
    ),
    AppRouteNames.accountSettings: (_) => const PengaturanAkunPage(),
    AppRouteNames.login: (_) => const LoginPage(),
    AppRouteNames.register: (_) => const RegisterPage(),
    AppRouteNames.productVerification: (_) => const ProductVerificationPage(),
    AppRouteNames.reviewModeration: (_) => DashboardRoute(
      allowed: const {AppUserRole.admin},
      builder: (_, label) =>
          ModerationReportsPage(showNavigation: true, profileLabel: label),
    ),
  };
}
