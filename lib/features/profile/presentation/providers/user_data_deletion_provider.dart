import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../data/services/account_deletion_service.dart';
import '../../data/services/user_data_deletion_service.dart';

final userDataDeletionServiceProvider = Provider<UserDataDeletionService>((
  ref,
) {
  final client = ref.watch(supabaseClientProvider);
  return UserDataDeletionService(
    db: ref.watch(appDatabaseProvider),
    remoteStore: SupabaseRemoteUserDataStore(client),
    preferences: ref.watch(sharedPreferencesProvider),
    currentUserId: () => client.auth.currentUser?.id,
    cancelWaterReminders: ref
        .watch(notificationServiceProvider)
        .cancelWaterReminders,
    cancelRamadanNotifications: ref
        .watch(notificationServiceProvider)
        .cancelRamadanNotifications,
    cancelFastingNotifications: ref
        .watch(notificationServiceProvider)
        .cancelFastingTarget,
    cancelWeightReminders: ref
        .watch(notificationServiceProvider)
        .cancelWeightReminders,
    cancelBreathingReminders: ref
        .watch(notificationServiceProvider)
        .cancelBreathingReminders,
    cancelRetentionNotifications: ref
        .watch(notificationServiceProvider)
        .cancelRetentionNotifications,
  );
});

final accountDeletionServiceProvider = Provider<AccountDeletionService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AccountDeletionService(
    userDataCleaner: ref.watch(userDataDeletionServiceProvider),
    accountStore: SupabaseRemoteAccountDeletionStore(
      client,
      ref.watch(sharedPreferencesProvider),
    ),
    authSession: SupabaseAuthSessionTerminator(client),
    preferences: ref.watch(sharedPreferencesProvider),
  );
});
