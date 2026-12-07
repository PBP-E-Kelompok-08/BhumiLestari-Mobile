import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:bhumilestari_mobile/produk/screens/produk.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('menampilkan loading di awal', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProdukPage()));

    expect(find.text('Memuat produk...'), findsOneWidget);
  });

  testWidgets('menampilkan sapaan tamu dan kolom pencarian', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProdukPage()));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang Tamu!'), findsOneWidget);
    expect(find.text('Cari produk di sini'), findsOneWidget);
  });
}
