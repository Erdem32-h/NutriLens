import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/store_links.dart';
import '../extensions/l10n_extension.dart';
import '../services/app_update_service.dart';
import '../theme/app_colors.dart';
import '../widgets/cozy_tile.dart';

/// Eski sürümler için kapatılabilir, yumuşak güncelleme uyarısı.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(softUpdateProvider).asData?.value;
    if (update == null) return const SizedBox.shrink();

    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.peach;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
        child: Row(
          children: [
            Icon(Icons.system_update_rounded, color: tint.ink),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.updateBannerTitle(update.latestVersion),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.updateBannerBody,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.cozy.bodyOnTint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () {
                    final url = StoreLinks.appListingFor(
                      Theme.of(context).platform,
                    );
                    launchUrl(
                      Uri.parse(url),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  child: Text(l10n.updateBannerAction),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () =>
                      dismissSoftUpdate(ref, update.latestVersion),
                  child: Text(l10n.updateBannerLater),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
