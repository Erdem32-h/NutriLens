import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Custom bottom navigation:
///   [feed] [products] [SCANNER (big, center)] [favorites] [profile]
///
/// The scanner button is intentionally larger than the other tabs and lifts
/// above the bar so the primary action of the app stays unmistakable. When
/// the scanner tab is active, a subtle scanning-line animation runs inside
/// the button to mirror the live camera viewfinder.
class NutriLensNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final String mealsLabel;
  final String productsLabel;
  final String scannerLabel;
  final String favoritesLabel;
  final String profileLabel;

  const NutriLensNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.mealsLabel,
    required this.productsLabel,
    required this.scannerLabel,
    required this.favoritesLabel,
    required this.profileLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 96,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            // The bar floats clear of the screen edges instead of sitting
            // welded to them: it is what turns the chrome from a system
            // fixture into a soft object the content scrolls underneath.
            // A hairline border is deliberately absent — the shadow does the
            // separating, and a border on top of it reads as a seam.
            Positioned(
              left: 12,
              right: 12,
              bottom: 8,
              top: 16,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.cozy.floating,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: colors.textPrimary.withValues(alpha: 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                // Clip + transparent Material so a tab's ripple is both
                // visible (the bar's own fill is opaque and would otherwise
                // hide it) and contained by the rounded corners.
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: Colors.transparent,
                  child: Row(
                    children: [
                      Expanded(
                        child: _SideTab(
                          icon: Icons.view_agenda_outlined,
                          selectedIcon: Icons.view_agenda,
                          label: mealsLabel,
                          selected: currentIndex == 0,
                          onTap: () => onTap(0),
                        ),
                      ),
                      Expanded(
                        child: _SideTab(
                          icon: Icons.inventory_2_outlined,
                          selectedIcon: Icons.inventory_2,
                          label: productsLabel,
                          selected: currentIndex == 1,
                          onTap: () => onTap(1),
                        ),
                      ),
                      // Reserve space for the centered scanner button.
                      const SizedBox(width: 80),
                      Expanded(
                        child: _SideTab(
                          icon: Icons.favorite_outline,
                          selectedIcon: Icons.favorite,
                          label: favoritesLabel,
                          selected: currentIndex == 3,
                          onTap: () => onTap(3),
                        ),
                      ),
                      Expanded(
                        child: _SideTab(
                          icon: Icons.person_outline,
                          selectedIcon: Icons.person,
                          label: profileLabel,
                          selected: currentIndex == 4,
                          onTap: () => onTap(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Center scanner button (lifts above the bar)
            Positioned(
              bottom: 30,
              child: _ScannerButton(
                active: currentIndex == 2,
                label: scannerLabel,
                onTap: () => onTap(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideTab extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SideTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.primary : colors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? selectedIcon : icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                  fontFamilyFallback: const ['Roboto', 'sans-serif'],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerButton extends StatefulWidget {
  final bool active;
  final String label;
  final VoidCallback onTap;

  const _ScannerButton({
    required this.active,
    required this.label,
    required this.onTap,
  });

  @override
  State<_ScannerButton> createState() => _ScannerButtonState();
}

class _ScannerButtonState extends State<_ScannerButton>
    with TickerProviderStateMixin {
  late final AnimationController _scanController;
  late final AnimationController _pulseController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(_ScannerButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _syncAnimations();
  }

  /// Both controllers used to `repeat()` unconditionally from initState and
  /// never stop. The nav bar lives in the app shell, so that meant two
  /// controllers repainting this button forever on every screen — including
  /// while the user sits on an unrelated tab — for an effect that is only
  /// meaningful on the scanner tab. Run them only while the scanner is
  /// selected, and not at all under reduced-motion.
  void _syncAnimations() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final shouldRun = widget.active && !reduceMotion;

    if (shouldRun) {
      if (!_scanController.isAnimating) _scanController.repeat(reverse: true);
      if (!_pulseController.isAnimating) _pulseController.repeat();
    } else {
      _scanController.stop();
      _pulseController.stop();
      // Park the scan line mid-travel so the idle button still reads as a
      // viewfinder rather than a line stuck against one edge.
      _scanController.value = 0.5;
      _pulseController.value = 0;
    }
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  void dispose() {
    _scanController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      selected: widget.active,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? 0.92 : 1,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _scanController,
                      _pulseController,
                    ]),
                    builder: (context, _) {
                      final pulse = math.sin(
                        _pulseController.value * math.pi * 2,
                      );
                      final glow = (0.18 + 0.12 * (pulse + 1) / 2).clamp(
                        0.18,
                        0.30,
                      );
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer pulse ring (always running, subtler when inactive)
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.primary.withValues(
                                alpha: widget.active ? glow : 0.12,
                              ),
                            ),
                          ),
                          // Scanner button core
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: colors.primaryGradient,
                              boxShadow: [
                                BoxShadow(
                                  color: colors.primary.withValues(alpha: 0.40),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                          ),
                          // Viewfinder corners + scanning line — gives the
                          // "tarama yapıyor" feel without blocking the icon.
                          SizedBox(
                            width: 60,
                            height: 60,
                            child: ClipOval(
                              child: CustomPaint(
                                painter: _ViewfinderPainter(
                                  scan: _scanController.value,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  active: widget.active,
                                ),
                              ),
                            ),
                          ),
                          Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 30,
                            color: Colors.white,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: widget.active ? FontWeight.w800 : FontWeight.w600,
                  color: widget.active ? colors.primary : colors.textSecondary,
                  fontFamilyFallback: const ['Roboto', 'sans-serif'],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  final double scan; // 0..1
  final Color color;
  final bool active;

  _ViewfinderPainter({
    required this.scan,
    required this.color,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final corner = Paint()
      ..color = color.withValues(alpha: active ? 1.0 : 0.55)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cornerLen = size.width * 0.20;
    final inset = size.width * 0.22;

    // Four L-shaped viewfinder corners
    void drawCorner(Offset origin, double dx, double dy) {
      canvas.drawLine(origin, origin.translate(cornerLen * dx, 0), corner);
      canvas.drawLine(origin, origin.translate(0, cornerLen * dy), corner);
    }

    drawCorner(Offset(inset, inset), 1, 1);
    drawCorner(Offset(size.width - inset, inset), -1, 1);
    drawCorner(Offset(inset, size.height - inset), 1, -1);
    drawCorner(Offset(size.width - inset, size.height - inset), -1, -1);

    // Animated scan line — y oscillates between insets
    final top = inset;
    final bottom = size.height - inset;
    final y = top + (bottom - top) * scan;
    final scanPaint = Paint()
      ..color = color.withValues(alpha: active ? 0.90 : 0.45)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(inset + 2, y),
      Offset(size.width - inset - 2, y),
      scanPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ViewfinderPainter oldDelegate) {
    return oldDelegate.scan != scan ||
        oldDelegate.active != active ||
        oldDelegate.color != color;
  }
}
