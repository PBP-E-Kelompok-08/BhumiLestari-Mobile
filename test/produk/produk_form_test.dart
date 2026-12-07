import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bhumilestari_mobile/produk/model/produk.dart';
import 'package:bhumilestari_mobile/produk/screens/produk_form.dart';
import 'package:bhumilestari_mobile/produk/services/product_api.dart';

void main() {
  testWidgets('form produk tampil', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProdukFormPage()));

    expect(find.text('Tambah/Update Produk Toko Anda'), findsOneWidget);
  });

  testWidgets('mode edit mengisi nama produk', (tester) async {
    final produk = Produk.fromJson({
      'id': 'p-001',
      'name': 'Sedotan Bambu',
      'description': 'Ramah lingkungan',
      'category': 'home_living',
      'materials': ['bambu'],
      'origin': 'Bogor',
      'eco_features': ['reusable'],
      'price': 25000,
      'discount': 10,
      'stock': 40,
      'final_price': 22500,
      'seller': {'id': 3, 'store_name': 'Toko Regina'},
      'rating': 4.5,
      'review_count': 12,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProdukFormPage(product: ProductApi().toFormData(produk)),
      ),
    );

    expect(find.text('Sedotan Bambu'), findsOneWidget);
  });
}
