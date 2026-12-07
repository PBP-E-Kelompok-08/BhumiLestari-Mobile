import 'package:flutter_test/flutter_test.dart';
import 'package:bhumilestari_mobile/produk/model/produk_verif.dart';

void main() {
  final json = {
    'id': 'p-001',
    'name': 'Tas Bambu',
    'seller': {'store_name': 'Toko Regina'},
    'created_at': '2024-01-15T10:30:00Z',
    'status': 'verified',
    'verification_document_uploaded': true,
    'verification_document_url': 'https://example.com/doc_regina.pdf',
  };

  test('fromJson memetakan field dengan benar', () {
    final p = VerifProduct.fromJson(json);
    expect(p.name, 'Tas Bambu');
    expect(p.seller.storeName, 'Toko Regina');
    expect(p.status, VerifStatus.verified);
    expect(p.hasDocument, isTrue);
    expect(p.documentUrl, 'https://example.com/doc_regina.pdf');
  });

  test('field opsional memakai default', () {
    final p = VerifProduct.fromJson({
      'id': '1',
      'name': 'X',
      'seller': <String, dynamic>{},
      'created_at': '2024-01-15T10:30:00Z',
      'status': 'pending',
    });
    expect(p.seller.storeName, '');
    expect(p.verificationSummary, '');
    expect(p.hasDocument, isFalse);
    expect(p.documentUrl, isNull);
  });

  test('createdDate ngubah createdAt ke DateTime lokal', () {
    final p = VerifProduct.fromJson(json);
    expect(p.createdDate, DateTime.utc(2024, 1, 15, 10, 30).toLocal());
  });

  test('toJson pakai key snake_case', () {
    final map = VerifProduct.fromJson(json).toJson();
    expect(map['created_at'], '2024-01-15T10:30:00Z');
    expect(map['status'], 'verified');
    expect(map['verification_document_uploaded'], true);
  });
}
