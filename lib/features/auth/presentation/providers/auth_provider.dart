import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/services/health_safety_store.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/session/app_session.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(ref.watch(supabaseClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider));
});

final authStateProvider = StreamProvider<UserEntity?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

final currentUserProvider = Provider<UserEntity?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.maybeWhen(
    data: (user) => user,
    orElse: () => ref.watch(authRepositoryProvider).currentUser,
  );
});

class AuthNotifier extends AsyncNotifier<UserEntity?> {
  @override
  Future<UserEntity?> build() async {
    return ref.watch(authRepositoryProvider).currentUser;
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final result = await ref
        .read(authRepositoryProvider)
        .signInWithEmail(email: email, password: password);
    state = result.fold(
      (failure) => AsyncError(failure, StackTrace.current),
      (user) => AsyncData(user),
    );
    if (state.value != null) {
      final subscriptionService = ref.read(subscriptionServiceProvider);
      await subscriptionService.logIn(state.value!.id);
    }
  }

  /// Returns `null` on success, or the [Failure] so the caller can
  /// branch on its type (e.g. [AlreadyRegisteredFailure] gets a
  /// localized message + "go to login" action instead of a generic
  /// error snackbar).
  Future<Failure?> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AsyncLoading();
    final result = await ref
        .read(authRepositoryProvider)
        .signUpWithEmail(
          email: email,
          password: password,
          displayName: displayName,
        );
    state = result.fold(
      (failure) => AsyncError(failure, StackTrace.current),
      (user) => AsyncData(user),
    );
    return result.fold((failure) => failure, (_) => null);
  }

  /// Returns `null` once the browser flow has been handed off, or the
  /// [Failure] if it never got that far.
  ///
  /// Success here means "launched", not "signed in" — the session itself
  /// arrives later through a deep link, and the UI picks it up by listening
  /// to [authStateProvider]. The return value exists so the caller can
  /// report a failed launch against the provider that was attempted;
  /// reading it back off `state` instead would misattribute a stale error
  /// left behind by an earlier email attempt.
  Future<Failure?> signInWithGoogle() async {
    final result = await ref.read(authRepositoryProvider).signInWithGoogle();
    result.fold(
      (failure) => state = AsyncError(failure, StackTrace.current),
      (_) {},
    );
    return result.fold((failure) => failure, (_) => null);
  }

  /// See [signInWithGoogle] — same hand-off, same return contract.
  Future<Failure?> signInWithApple() async {
    final result = await ref.read(authRepositoryProvider).signInWithApple();
    result.fold(
      (failure) => state = AsyncError(failure, StackTrace.current),
      (_) {},
    );
    return result.fold((failure) => failure, (_) => null);
  }

  /// Returns `null` on success, or the [Failure] on failure.
  /// Does NOT touch `state` — the UI handles its own loading flag for
  /// this transient action (we don't want to flip the global auth state
  /// to loading/error just because the user typed a wrong email).
  Future<Failure?> sendPasswordResetEmail(String email) async {
    final result = await ref
        .read(authRepositoryProvider)
        .sendPasswordResetEmail(email);
    return result.fold((failure) => failure, (_) => null);
  }

  /// Returns `null` on success, or the [Failure] on failure.
  Future<Failure?> updatePassword(String newPassword) async {
    final result = await ref
        .read(authRepositoryProvider)
        .updatePassword(newPassword);
    return result.fold((failure) => failure, (_) => null);
  }

  Future<void> signOut() async {
    // Pending water reminders belong to the account that is leaving.
    try {
      await ref.read(notificationServiceProvider).cancelWaterReminders();
    } catch (e) {
      debugPrint('[Auth] water reminder cancel failed: $e');
    }
    // Same for pending Ramadan sahur/iftar notifications.
    try {
      await ref.read(notificationServiceProvider).cancelRamadanNotifications();
    } catch (e) {
      debugPrint('[Auth] ramadan notification cancel failed: $e');
    }
    // Same for a pending intermittent-fasting target notification.
    try {
      await ref.read(notificationServiceProvider).cancelFastingTarget();
    } catch (e) {
      debugPrint('[Auth] fasting notification cancel failed: $e');
    }
    // Same for pending weekly weigh-in reminders.
    try {
      await ref.read(notificationServiceProvider).cancelWeightReminders();
    } catch (e) {
      debugPrint('[Auth] weight reminder cancel failed: $e');
    }
    // Same for pending breathing reminders.
    try {
      await ref.read(notificationServiceProvider).cancelBreathingReminders();
    } catch (e) {
      debugPrint('[Auth] breathing reminder cancel failed: $e');
    }
    // Same for the weekly summary, which carries this account's counts.
    try {
      await ref
          .read(notificationServiceProvider)
          .cancelRetentionNotifications();
    } catch (e) {
      debugPrint('[Auth] retention notification cancel failed: $e');
    }
    // The adapted calorie target is stored per device but computed from this
    // account's weight and meals; the next account must not inherit it.
    try {
      await ref.read(adaptiveCalorieStoreProvider)?.clear();
      ref.invalidate(adaptedCalorieTargetProvider);
    } catch (e) {
      debugPrint('[Auth] adapted calorie target reset failed: $e');
    }
    // The health answer is stored per device too, but belongs to a person.
    try {
      await ref.read(healthSafetyProvider.notifier).clear();
    } catch (e) {
      debugPrint('[Auth] health answer reset failed: $e');
    }
    final subscriptionService = ref.read(subscriptionServiceProvider);
    await subscriptionService.logOut();
    await ref.read(authRepositoryProvider).signOut();
    // Also clear the guest flag — otherwise a logged-in user signing
    // out would not get back to the login screen if they had ever
    // tapped "continue as guest" earlier.
    await ref.read(appSessionControllerProvider).exitGuestMode();
    state = const AsyncData(null);
  }
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, UserEntity?>(
  AuthNotifier.new,
);
