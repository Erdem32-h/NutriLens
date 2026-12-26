import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/ai_consent.dart';
import 'privacy_switch_tile.dart';

/// Shows and withdraws the permission to send photos and meal texts to the AI.
/// Turning it on goes through the same dialog, so nobody agrees unread.
class AiConsentTile extends ConsumerWidget {
  const AiConsentTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final consent = ref.read(aiConsentProvider.notifier);
    return PrivacySwitchTile(
      icon: Icons.auto_awesome_rounded,
      title: l10n.aiConsentSetting,
      description: l10n.aiConsentSettingDescription,
      value: ref.watch(aiConsentProvider),
      onChanged: (on) => on ? consent.ensure() : consent.set(false),
    );
  }
}
