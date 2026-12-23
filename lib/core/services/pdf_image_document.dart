import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A4 in PDF points.
const int kPdfPageWidth = 595;
const int kPdfPageHeight = 842;

/// One page, already compressed: raw pixels of a page take over 13 MB, so
/// they should not be kept for the whole document.
class PdfPageImage {
  final int width;
  final int height;
  final Uint8List compressedRgb;

  const PdfPageImage._(this.width, this.height, this.compressedRgb);

  /// [rgba] must be opaque; the alpha channel is dropped.
  factory PdfPageImage.fromRgba({
    required int width,
    required int height,
    required Uint8List rgba,
  }) {
    final pixels = width * height;
    if (rgba.length != pixels * 4) {
      throw ArgumentError('${rgba.length} bytes for $width x $height pixels');
    }
    final rgb = Uint8List(pixels * 3);
    for (var from = 0, to = 0; from < rgba.length; from += 4) {
      rgb[to++] = rgba[from];
      rgb[to++] = rgba[from + 1];
      rgb[to++] = rgba[from + 2];
    }
    return PdfPageImage._(width, height, Uint8List.fromList(zlib.encode(rgb)));
  }
}

/// A PDF where every page is one full-page picture.
///
/// Pages are pictures because the app draws its text with the phone's own
/// fonts: text inside a PDF needs a font file for every script a meal name can
/// be written in, and the Chinese one alone is several MB.
Uint8List buildImagePdf(List<PdfPageImage> pages) {
  final out = BytesBuilder(copy: false);
  final offsets = <int>[];
  void write(String text) => out.add(latin1.encode(text));
  void object(String dictionary, [Uint8List? stream]) {
    offsets.add(out.length);
    write('${offsets.length} 0 obj\n$dictionary\n');
    if (stream != null) {
      write('stream\n');
      out.add(stream);
      write('\nendstream\n');
    }
    write('endobj\n');
  }

  // Objects 1 and 2 are the catalog and the page list; page i then takes
  // three: the page, its drawing instruction and its picture.
  int pageObject(int i) => 3 + i * 3;

  write('%PDF-1.4\n');
  // Marks the file as binary for programs that would otherwise treat it as
  // text and change the line endings.
  out.add(const [0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
  object('<< /Type /Catalog /Pages 2 0 R >>');
  final kids = [for (var i = 0; i < pages.length; i++) '${pageObject(i)} 0 R'];
  object('<< /Type /Pages /Kids [${kids.join(' ')}] /Count ${pages.length} >>');
  for (final (i, page) in pages.indexed) {
    final id = pageObject(i);
    object(
      '<< /Type /Page /Parent 2 0 R '
      '/MediaBox [0 0 $kPdfPageWidth $kPdfPageHeight] '
      '/Contents ${id + 1} 0 R '
      '/Resources << /XObject << /Im ${id + 2} 0 R >> >> >>',
    );
    final draw = latin1.encode(
      'q $kPdfPageWidth 0 0 $kPdfPageHeight 0 0 cm /Im Do Q',
    );
    object('<< /Length ${draw.length} >>', draw);
    object(
      '<< /Type /XObject /Subtype /Image /Width ${page.width} '
      '/Height ${page.height} /ColorSpace /DeviceRGB /BitsPerComponent 8 '
      '/Filter /FlateDecode /Length ${page.compressedRgb.length} >>',
      page.compressedRgb,
    );
  }

  final xref = out.length;
  write('xref\n0 ${offsets.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    write('${'$offset'.padLeft(10, '0')} 00000 n \n');
  }
  write(
    'trailer\n<< /Size ${offsets.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return out.takeBytes();
}
