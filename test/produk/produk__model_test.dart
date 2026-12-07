import 'package:flutter_test/flutter_test.dart';
import 'package:bhumilestari_mobile/produk/model/produk.dart';

void main() {
  final json = {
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
  };

  test('fromJson memetakan field dengan benar', () {
    final p = Produk.fromJson(json);
    expect(p.name, 'Sedotan Bambu');
    expect(p.ecoFeatures, ['reusable']);
    expect(p.price, 25000.0);
    expect(p.finalPrice, 22500.0);
    expect(p.seller!.storeName, 'Toko Regina');
    expect(p.reviewCount, 12);
  });

  test('field opsional memakai default', () {
    final p = Produk.fromJson({'name': 'X'});
    expect(p.description, '');
    expect(p.materials, isEmpty);
    expect(p.price, 0.0);
    expect(p.stock, 0);
    expect(p.seller, isNull);
  });

  test('toJson hanya berisi field yang boleh dikirim', () {
    final map = Produk.fromJson(json).toJson();
    expect(map['eco_features'], ['reusable']);
    expect(map['stock'], 40);
    expect(map.containsKey('id'), isFalse);
    expect(map.containsKey('final_price'), isFalse);
    expect(map.containsKey('seller'), isFalse);
  });
}
