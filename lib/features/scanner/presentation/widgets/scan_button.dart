import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../providers/scanner_mode_provider.dart';

/// Bottom space a list needs so its last row can scroll clear of [ScanButton].
const double kScanButtonClearance = 88;

/// Floating "scan" button that opens the scanner over the current page.
class ScanButton extends ConsumerWidget {
  /// Scanner mode to open in: 0 barcode, 1 food photo.
  final int mode;

  /// Distinct per page: the meal diary is pushed over the feed, and two
  /// buttons sharing a hero tag would clash.
  final String heroTag;

  ScanButton({required this.mode, required this.heroTag})
    : super(key: Key('scan-button-$heroTag'));

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      FloatingActionButton.extended(
        heroTag: 'scan-$heroTag',
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: Text(context.l10n.scanAction),
        onPressed: () {
          ref.read(pendingScannerModeProvider.notifier).state = mode;
          context.pushNamed(RouteNames.scanner);
        },
      );
}
