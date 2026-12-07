import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bhumilestari_mobile/produk/screens/produk_verif.dart';

void main() {
  testWidgets('halaman verifikasi produk tampil', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProductVerificationPage()));
    await tester.pump();

    expect(find.text('Verifikasi Produk'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(find.text('Ditolak'), findsOneWidget);
  });
}
