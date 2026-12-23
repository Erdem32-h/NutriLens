import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/pdf_image_document.dart';

void main() {
  final redGreen = PdfPageImage.fromRgba(
    width: 2,
    height: 1,
    rgba: Uint8List.fromList([255, 0, 0, 255, 0, 255, 0, 255]),
  );

  test('keeps the pixels and drops the alpha channel', () {
    expect(zlib.decode(redGreen.compressedRgb), [255, 0, 0, 0, 255, 0]);
  });

  test('refuses pixel data that does not match the size', () {
    expect(
      () => PdfPageImage.fromRgba(width: 2, height: 2, rgba: Uint8List(4)),
      throwsArgumentError,
    );
  });

  test('every page is A4 and is in the page list', () {
    final text = latin1.decode(buildImagePdf([redGreen, redGreen, redGreen]));

    expect(text, startsWith('%PDF-1.4'));
    expect(text.trimRight(), endsWith('%%EOF'));
    expect(text, contains('/Count 3'));
    expect('/MediaBox [0 0 595 842]'.allMatches(text), hasLength(3));
  });

  test('the cross-reference table points at the real objects', () {
    final text = latin1.decode(buildImagePdf([redGreen, redGreen]));

    final start = int.parse(
      RegExp(r'startxref\n(\d+)').firstMatch(text)!.group(1)!,
    );
    expect(text.substring(start), startsWith('xref'));
    final offsets = RegExp(r'^(\d{10}) 00000 n ', multiLine: true)
        .allMatches(text.substring(start))
        .map((m) => int.parse(m.group(1)!))
        .toList();
    expect(offsets, hasLength(2 + 2 * 3));
    for (final (i, offset) in offsets.indexed) {
      expect(text.substring(offset), startsWith('${i + 1} 0 obj'));
    }
  });
}
