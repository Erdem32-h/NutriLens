import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'pdf_image_document.dart';

/// 216 dpi. A whole number, so no page edge falls between two pixels.
const double _pdfPixelRatio = 3;

/// Renders a widget off-screen, captures it to a PNG, and opens the OS share
/// sheet. Reusable for any fixed-size card or PDF page.
class ShareService {
  const ShareService();

  /// [card] is laid out at [logicalSize] in an off-screen Overlay and captured
  /// at [pixelRatio] (e.g. 360 logical × 3.0 = 1080px). Writes [fileName] to the
  /// temp dir and shares it with [caption]. [context] must have an Overlay
  /// (any routed screen does).
  Future<void> captureAndShare({
    required BuildContext context,
    required Widget card,
    required Size logicalSize,
    required double pixelRatio,
    required String fileName,
    required String caption,
  }) async {
    final image = await _capture(context, card, logicalSize, pixelRatio);
    final png = await _bytes(image, ui.ImageByteFormat.png);

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(png, flush: true);

    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: caption),
    );
  }

  /// Draws [page] (laid out at one pixel per PDF point) for [sharePdf].
  Future<PdfPageImage> capturePdfPage(BuildContext context, Widget page) async {
    final image = await _capture(
      context,
      page,
      Size(kPdfPageWidth.toDouble(), kPdfPageHeight.toDouble()),
      _pdfPixelRatio,
    );
    final (width, height) = (image.width, image.height);
    final rgba = await _bytes(image, ui.ImageByteFormat.rawRgba);
    return Isolate.run(
      () => PdfPageImage.fromRgba(width: width, height: height, rgba: rgba),
    );
  }

  /// Opens the share sheet with a PDF; false when the user closed it. [origin]
  /// is the tapped button: an iPad needs to know where to put the sheet.
  Future<bool> sharePdf({
    required List<PdfPageImage> pages,
    required String fileName,
    Rect? origin,
  }) async {
    final temp = await getTemporaryDirectory();
    final dir = Directory('${temp.path}/pdf_share');
    // Reports hold health data: keep the last one only.
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(buildImagePdf(pages), flush: true);

    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        sharePositionOrigin: origin,
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  Future<ui.Image> _capture(
    BuildContext context,
    Widget child,
    Size logicalSize,
    double pixelRatio,
  ) async {
    final boundaryKey = GlobalKey();
    final overlay = Overlay.of(context, rootOverlay: true);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        // Park it above the visible viewport: lays out at full size, unseen.
        left: 0,
        top: -logicalSize.height - 100,
        child: Material(
          type: MaterialType.transparency,
          child: RepaintBoundary(
            key: boundaryKey,
            child: SizedBox(
              width: logicalSize.width,
              height: logicalSize.height,
              child: child,
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      // Let the off-screen subtree lay out + paint (image decode may need an
      // extra frame; caller precaches network/memory images beforehand).
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;

      // The hosting screen may have been popped while the capture was in
      // flight (user taps share, then navigates away). Guard the lookup so
      // that becomes a catchable error instead of a null-deref crash.
      final renderObject = boundaryKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw StateError('share: capture target disposed before paint');
      }

      return await renderObject.toImage(pixelRatio: pixelRatio);
    } finally {
      entry.remove();
    }
  }

  /// Frees [image] even if encoding throws.
  Future<Uint8List> _bytes(ui.Image image, ui.ImageByteFormat format) async {
    try {
      final data = await image.toByteData(format: format);
      if (data == null) throw StateError('share: capture produced no bytes');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}

final shareServiceProvider = Provider<ShareService>(
  (ref) => const ShareService(),
);
