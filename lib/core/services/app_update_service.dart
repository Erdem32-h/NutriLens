import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/supabase/supabase_config.dart';
import '../providers/locale_provider.dart';

const _dismissedUpdateVersionKey = 'dismissed_update_version';

class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
  });
}

/// Semver (`major.minor.patch`, `+build` yoksayılır) karşılaştırması.
bool isVersionOlder(String current, String minimum) {
  final curParts = _parseParts(current);
  final minParts = _parseParts(minimum);
  if (curParts == null || minParts == null) return false;
  for (var i = 0; i < 3; i++) {
    if (curParts[i] < minParts[i]) return true;
    if (curParts[i] > minParts[i]) return false;
  }
  return false;
}

List<int>? _parseParts(String raw) {
  final clean = raw.trim().split('+').first.split('-').first;
  if (clean.isEmpty) return null;
  final segments = clean.split('.');
  if (segments.isEmpty) return null;
  final out = <int>[0, 0, 0];
  for (var i = 0; i < 3 && i < segments.length; i++) {
    final parsed = int.tryParse(segments[i]);
    if (parsed == null) return null;
    out[i] = parsed;
  }
  return out;
}

Future<void> dismissSoftUpdate(WidgetRef ref, String version) async {
  try {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_dismissedUpdateVersionKey, version);
    ref.invalidate(softUpdateProvider);
  } catch (_) {}
}

final softUpdateProvider = FutureProvider<AppUpdateInfo?>((ref) async {
  if (!SupabaseConfig.isInitialized) return null;
  try {
    final row = await Supabase.instance.client
        .from('app_config')
        .select('value')
        .eq('key', 'min_recommended_version')
        .maybeSingle()
        .timeout(const Duration(seconds: 4));

    final rawMin = row?['value'];
    final minVersion = rawMin is String ? rawMin.trim() : null;
    if (minVersion == null || minVersion.isEmpty) return null;

    final info = await PackageInfo.fromPlatform();
    if (!isVersionOlder(info.version, minVersion)) return null;

    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getString(_dismissedUpdateVersionKey) == minVersion) {
      return null;
    }

    return AppUpdateInfo(
      currentVersion: info.version,
      latestVersion: minVersion,
    );
  } catch (e) {
    debugPrint('[AppUpdate] softUpdate check skipped: $e');
    return null;
  }
});
