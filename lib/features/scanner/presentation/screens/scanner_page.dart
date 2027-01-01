import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/ad_banner_widget.dart';
import 'scanner_screen.dart';

/// Opens the scanner for a caller outside the widget tree (the home widget).
///
/// A scanner already in the stack is returned to, not duplicated: two of them
/// would fight over the camera.
void openScannerFromOutside(GoRouter router) {
  String top() =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;
  final open = router.routerDelegate.currentConfiguration.matches.any(
    (match) => match.matchedLocation == '/scanner',
  );
  if (!open) {
    router.go('/scanner');
    return;
  }
  while (top() != '/scanner' && router.canPop()) {
    router.pop();
  }
}

/// The scanner as its own full-screen route: the camera, the ad banner under
/// it, and a way back for callers that reached it with `go` (onboarding, home
/// widget), where there is nothing to pop.
class ScannerPage extends StatelessWidget {
  final Widget child;

  const ScannerPage({super.key, this.child = const ScannerScreen()});

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: context.canPop(),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go('/meals');
    },
    child: ColoredBox(
      color: Colors.black,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: child),
            const AdBannerWidget(),
          ],
        ),
      ),
    ),
  );
}
