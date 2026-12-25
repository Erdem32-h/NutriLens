import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/utils/product_barcode_picker.dart';

void main() {
  test('prefers the product barcode over a QR found first', () {
    expect(
      pickProductBarcode([
        'https://example.com/promo',
        'KAMPANYA2026',
        '8000500310427',
      ]),
      '8000500310427',
    );
  });

  test('accepts a GS1 Digital Link', () {
    const link = 'https://id.gs1.org/01/08000500310427';
    expect(pickProductBarcode(['KAMPANYA2026', link]), link);
  });

  test('skips a misread barcode in favour of a valid one', () {
    expect(
      pickProductBarcode(['8000500310428', '8695077002334']),
      '8695077002334',
    );
  });

  test('falls back to a routable non-GTIN code', () {
    expect(pickProductBarcode(['https://example.com', 'ABC123']), 'ABC123');
  });

  test('returns null when nothing can be looked up', () {
    expect(pickProductBarcode(const []), isNull);
    expect(pickProductBarcode([null, '', 'https://example.com']), isNull);
    expect(pickProductBarcode(['8000500310428']), isNull);
  });
}
