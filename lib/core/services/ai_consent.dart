import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/router/root_navigator_key.dart';
import '../constants/legal_links.dart';
import '../extensions/l10n_extension.dart';
import '../providers/locale_provider.dart' show sharedPreferencesProvider;
import '../theme/app_colors.dart';

/// Whether the user agreed to their photos and meal texts being sent to the
/// third-party AI (App Store 5.1.2(i): say where the data goes and get explicit
/// permission before the first send). Off until they say yes; Profile > Privacy
/// turns it off again.
///
/// Bump the key when the data sent or the provider changes, so everyone is
/// asked again.
class AiConsentNotifier extends Notifier<bool> {
  static const _key = 'privacy.ai_consent_v1';

  Future<bool>? _asking;

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<void> set(bool granted) async {
    await ref.read(sharedPreferencesProvider).setBool(_key, granted);
    if (ref.mounted) state = granted;
  }

  /// True when the data may be sent; asks first if there is no answer yet.
  /// Requests that arrive while the dialog is open share its answer.
  Future<bool> ensure() async {
    if (state) return true;
    return _asking ??= _ask().whenComplete(() => _asking = null);
  }

  Future<bool> _ask() async {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return false;
    final granted = await showDialog<bool>(
      context: context,
      builder: (_) => const AiConsentDialog(),
    );
    if (granted != true) return false;
    await set(true);
    return true;
  }
}

final aiConsentProvider = NotifierProvider<AiConsentNotifier, bool>(
  AiConsentNotifier.new,
);

class AiConsentDialog extends StatelessWidget {
  const AiConsentDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return AlertDialog(
      backgroundColor: colors.surfaceCard,
      scrollable: true,
      icon: Icon(Icons.privacy_tip_outlined, color: colors.primary, size: 36),
      title: Text(
        l10n.aiConsentTitle,
        style: TextStyle(color: colors.textPrimary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.aiConsentBody,
            style: TextStyle(color: colors.textSecondary),
          ),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => launchUrl(
              Uri.parse(LegalLinks.privacyPolicy),
              mode: LaunchMode.externalApplication,
            ),
            child: Text(l10n.premiumPrivacyPolicy),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.aiConsentDecline),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.aiConsentAllow),
        ),
      ],
    );
  }
}
