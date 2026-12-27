import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Covers the status bar once [child] has scrolled under it. Invisible at rest,
/// so the header's gradient still reaches the top of the screen.
class StatusBarScrim extends StatefulWidget {
  final Widget child;

  const StatusBarScrim({super.key, required this.child});

  @override
  State<StatusBarScrim> createState() => _StatusBarScrimState();
}

class _StatusBarScrimState extends State<StatusBarScrim> {
  double _opacity = 0;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.paddingOf(context).top;
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (scroll) {
        if (scroll.depth != 0 || height == 0) return false;
        final opacity = (scroll.metrics.pixels / height).clamp(0.0, 1.0);
        if (opacity != _opacity) setState(() => _opacity = opacity);
        return false;
      },
      child: Stack(
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: height,
            child: IgnorePointer(
              child: Opacity(
                key: const ValueKey('status-bar-scrim'),
                opacity: _opacity,
                child: ColoredBox(color: context.colors.background),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
