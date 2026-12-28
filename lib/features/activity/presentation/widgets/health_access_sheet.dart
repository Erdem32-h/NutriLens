import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../providers/activity_provider.dart';

/// Says what will be read before the system permission sheet opens. True when
/// the user wants to go on.
Future<bool> showHealthAccessSheet(BuildContext context) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      // Above the shell's ad banner and nav bar.
      useRootNavigator: true,
      backgroundColor: context.colors.surfaceCard,
      showDragHandle: true,
      builder: (_) => const _HealthAccessSheet(),
    ) ??
    false;

/// Explains, asks, and says so when something stayed off.
Future<void> askForHealthAccess(
  BuildContext context,
  WidgetRef ref, {
  required bool connected,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final isAndroid = Theme.of(context).platform == TargetPlatform.android;
  final controller = ref.read(activityControllerProvider);
  final service = ref.read(healthDataServiceProvider);

  if (!await showHealthAccessSheet(context)) return;
  var ok = true;
  if (connected) {
    await controller.addAccess();
  } else {
    ok = await controller.connect();
  }
  // After two refusals Android no longer opens its own sheet, so the way to
  // the settings has to be said here.
  final message = isAndroid && await service.hasMissingAccess()
      ? l10n.healthPermissionHint
      : ok
      ? null
      : l10n.activityConnectFailed;
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _HealthAccessSheet extends StatelessWidget {
  const _HealthAccessSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final muted = TextStyle(fontSize: 13, color: colors.textMuted);
    // App Store 2.5.1: the source has to be named in the app.
    final source = Theme.of(context).platform == TargetPlatform.android
        ? 'Health Connect'
        : 'Apple Health';

    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 22, color: colors.cozy.sky.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 15, color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.healthAccessTitle,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            Text(source, style: muted),
            const SizedBox(height: 8),
            row(Icons.directions_walk_rounded, l10n.healthAccessActivity),
            row(Icons.bedtime_outlined, l10n.healthAccessSleep),
            row(Icons.favorite_border_rounded, l10n.healthAccessHeart),
            row(Icons.directions_run_rounded, l10n.healthAccessWorkouts),
            const SizedBox(height: 8),
            Text(l10n.healthAccessPrivacy, style: muted),
            const SizedBox(height: 20),
            AppButton(
              key: const ValueKey('health-access-continue'),
              label: l10n.continueText,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cameraRationaleNotNow),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
