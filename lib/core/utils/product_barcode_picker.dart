import 'barcode_validator.dart';
import 'gs1_digital_link.dart';

/// Chooses which code to look up when a still photo holds several.
///
/// The live camera only ever sees what the user is aiming at, but a gallery
/// photo of a package often carries a promo QR next to the EAN, in no
/// guaranteed order. A verified product code (GTIN with a correct check digit,
/// or a GS1 Digital Link) therefore wins over anything else that merely looks
/// routable. Returns null when nothing in the photo can be looked up.
String? pickProductBarcode(Iterable<String?> values) {
  String? fallback;
  for (final raw in values) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) continue;
    if (_isVerifiedProductCode(value)) return value;
    if (fallback == null && BarcodeValidator.isValidBarcode(value)) {
      fallback = value;
    }
  }
  return fallback;
}

bool _isVerifiedProductCode(String value) {
  if (Gs1DigitalLink.tryParse(value) != null) return true;
  const gtinLengths = {8, 12, 13, 14};
  return gtinLengths.contains(value.length) &&
      BarcodeValidator.hasValidGtinCheckDigit(value);
}
