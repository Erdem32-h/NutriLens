import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import 'privacy_switch_tile.dart';

/// Switch that lets the user stop the app from recording funnel events.
///
/// Phrased as an opt-*in* ("share usage data", on by default) rather than as
/// an opt-out checkbox, so the switch position matches the plain meaning of
/// the label — on means data is being sent.
///
/// Deliberately not itself instrumented: firing an analytics event to record
/// that someone just asked to stop being recorded is the one thing this
/// control must never do.
class AnalyticsOptOutTile extends ConsumerStatefulWidget {
  const AnalyticsOptOutTile({super.key});

  @override
  ConsumerState<AnalyticsOptOutTile> createState() =>
      _AnalyticsOptOutTileState();
}

class _AnalyticsOptOutTileState extends ConsumerState<AnalyticsOptOutTile> {
  /// The preference is read straight from SharedPreferences rather than
  /// watched, so nothing rebuilds this on its own — local state after an
  /// awaited write is what moves the switch.
  Future<void> _setSharing(bool sharing) async {
    await ref.read(analyticsServiceProvider).setOptedOut(!sharing);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sharing = !ref.read(analyticsServiceProvider).isOptedOut;

    return PrivacySwitchTile(
      icon: Icons.insights_rounded,
      title: l10n.analyticsSharing,
      description: l10n.analyticsSharingDescription,
      value: sharing,
      onChanged: _setSharing,
    );
  }
}
