import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/analytics/failure_reason.dart';
import '../../../../core/constants/app_links.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/services/ai_failure_kind.dart';
import '../../../../core/services/anthropic_ai_service.dart';
import '../../../../core/services/gemini_ai_service.dart';
import '../../../../core/services/metrics_prompt_store.dart';
import '../../../../core/services/notification_prompt_store.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/register_prompt_store.dart';
import '../../../../core/services/review_prompt_store.dart';
import '../../../../core/services/share_service.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ocr_image_prep.dart';
import '../../../../core/widgets/premium_blur_gate.dart';
import '../../../../core/widgets/scanning_photo.dart';
import '../../../fasting/presentation/fasting_actions.dart';
import '../../../fasting/presentation/providers/fasting_provider.dart';
import '../providers/scanner_mode_provider.dart';
import '../../../auth/presentation/widgets/guest_register_sheet.dart';
import '../../../meals/data/services/meal_thumbnail_service.dart';
import '../../../meals/domain/entities/meal_entry_entity.dart';
import '../../../meals/domain/services/meal_defaults.dart';
import '../../../meals/presentation/meal_display.dart';
import '../../../meals/presentation/providers/meal_chart_provider.dart';
import '../../../meals/presentation/providers/meal_provider.dart';
import '../../../profile/presentation/widgets/personal_fit_section.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../product/domain/entities/nutriments_entity.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../product/presentation/widgets/bento_nutrition_grid.dart';
import '../../../product/presentation/widgets/editorial_nutrient_table.dart';
import '../../../product/presentation/widgets/health_score_bar.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../../profile/presentation/screens/metrics_wizard_screen.dart';
import '../../../share/domain/share_caption.dart';
import '../../../share/presentation/widgets/meal_share_card.dart';
import '../widgets/meal_save_bar.dart';

class FoodResultScreen extends ConsumerStatefulWidget {
  final Uint8List imageBytes;

  const FoodResultScreen({super.key, required this.imageBytes});

  @override
  ConsumerState<FoodResultScreen> createState() => _FoodResultScreenState();
}

class _FoodResultScreenState extends ConsumerState<FoodResultScreen> {
  late final DateTime _capturedAt;
  late final TextEditingController _mealNameController;
  late final TextEditingController _brandController;
  late final TextEditingController _ingredientsController;
  late final TextEditingController _portionNoteController;

  MealAnalysisResult? _result;
  bool _loading = true;
  String? _error;
  bool _serviceUnavailable = false;
  bool _quotaExhausted = false;
  bool _connectionLost = false;
  bool _saving = false;
  bool _saved = false;
  bool _discarded = false;
  bool _recalcLoading = false;

  /// User-tunable multiplier applied to portion grams + nutrition before
  /// the meal is saved. 1.0 = trust the AI estimate (default), 0.5 =
  /// "I ate half", 1.5 = "bigger portion", 2.0 = "I ate twice the
  /// estimate". Reset on a fresh _analyzeFood / _recalculateNutrition.
  double _portionMultiplier = 1.0;

  /// Prefill is deferred to [didChangeDependencies] so the default meal
  /// name/source render in the *active* locale (Localizations isn't ready
  /// inside initState).
  bool _defaultsPrefilled = false;

  @override
  void initState() {
    super.initState();
    _capturedAt = DateTime.now();
    _mealNameController = TextEditingController();
    _brandController = TextEditingController();
    _ingredientsController = TextEditingController();
    _portionNoteController = TextEditingController();
    _analyzeFood();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_defaultsPrefilled) return;
    _defaultsPrefilled = true;
    final defaults = mealDefaultsFor(_capturedAt);
    final l10n = context.l10n;
    _mealNameController.text = mealTypeLabel(l10n, defaults.type);
    _brandController.text = l10n.mealBrandHomemade;
  }

  @override
  void dispose() {
    _mealNameController.dispose();
    _brandController.dispose();
    _ingredientsController.dispose();
    _portionNoteController.dispose();
    super.dispose();
  }

  Future<void> _analyzeFood({bool retry = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _serviceUnavailable = false;
      _quotaExhausted = false;
      _connectionLost = false;
    });

    final analytics = ref.read(analyticsServiceProvider);
    // Capture Riverpod dependencies before any await so backing out during
    // on-device image prep never touches `ref` on a disposed element
    // (Sentry NUTRILENS-J).
    final languageCode = ref.read(localeProvider).languageCode;
    final deviceIdService = ref.read(deviceIdServiceProvider);
    final geminiAiService = ref.read(geminiAiServiceProvider);
    analytics.track(FunnelEvents.mealAnalysisStarted, props: {'retry': retry});
    // What the user actually waits through: on-device image prep (1-3 s of
    // isolate CPU) plus the full round trip. The edge function's own
    // execution_time_ms excludes the upload of the frame, so it cannot be
    // used to size the client timeout — this can.
    final elapsed = Stopwatch()..start();

    try {
      final prepared = await prepareMealAnalysisImage(widget.imageBytes);
      // User backed out during local image prep — skip the network call.
      if (!mounted) return;
      // Everyone — guests included — now goes through the server-side
      // OpenRouter proxy (key never on the client). The device hash lets the
      // edge function rate-limit anon (guest) callers without a user JWT.
      // Label OCR (ingredients/nutrition) now uses the same OpenRouter path.
      final deviceHash = await deviceIdService.deviceHash();
      final result = await geminiAiService.analyzeMeal(
        prepared.base64,
        languageCode: languageCode,
        deviceHash: deviceHash,
      );
      // Same ordering rule as the catch blocks below: an analysis slow enough
      // for the user to walk away still succeeded, and it is precisely the
      // long tail this duration histogram has to see. `abandoned` keeps those
      // out of the succeeded→meal_added conversion, which only makes sense
      // for users who were still looking at the screen.
      analytics.track(
        FunnelEvents.mealAnalysisSucceeded,
        props: {
          'low_confidence': result.confidence < 0.6,
          'packaged': result.isPackagedProduct,
          'not_food': result.isNotFood,
          'duration_ms': elapsed.elapsedMilliseconds,
          'abandoned': !mounted,
        },
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _ingredientsController.text = result.ingredientsText ?? '';
        _loading = false;
      });
      // Non-homemade food (packaged product, restaurant, or takeout/delivery)
      // → default the source label to "Hazır Gıda" instead of "Ev yapımı",
      // unless the user already changed it.
      final l10n = context.l10n;
      if (result.foodSource != MealFoodSource.homemade &&
          _brandController.text.trim() == l10n.mealBrandHomemade) {
        _brandController.text = l10n.mealBrandReadyMade;
      }
      // Packaged retail product photographed in the AI tab → the meal
      // estimate is meaningless for it (wrong name + harsh score). Steer the
      // user to barcode scanning, but let them analyze anyway if they insist.
      if (result.isPackagedProduct && !result.isNotFood) {
        _showPackagedProductDialog();
      }
    } on GeminiServiceException catch (e, st) {
      debugPrint('[FoodResult] proxy meal analysis failed: $e');
      unawaited(Sentry.captureException(e, stackTrace: st));
      // `network` = no status survived the transport retries, i.e. no HTTP
      // reply ever came back: the request never reached the proxy, so the
      // service is not what failed.
      final kind = AiFailureKind.of(e);
      // Tracked BEFORE the mounted guard. The guard used to sit above this
      // call, so a user who backed out of a slow analysis took the failure
      // event with them — which is why meal_analysis_failed had never once
      // been recorded despite a 35% started→succeeded gap. `abandoned`
      // separates "user gave up waiting" from "error shown on screen".
      analytics.track(
        FunnelEvents.mealAnalysisFailed,
        props: {
          'reason': kind.name,
          if (e.statusCode != null) 'status': e.statusCode,
          'abandoned': !mounted,
          'duration_ms': elapsed.elapsedMilliseconds,
        },
      );
      if (!mounted) return;
      setState(() {
        _serviceUnavailable = kind != AiFailureKind.network;
        _connectionLost = kind == AiFailureKind.network;
        // Proxy maps OpenRouter out-of-credit/rate-limit to HTTP 429.
        _quotaExhausted = kind == AiFailureKind.quota;
        _error = e.toString();
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('[FoodResult] analysis error: $e');
      unawaited(Sentry.captureException(e, stackTrace: st));
      // Same ordering rule as above. The reason is derived rather than
      // hardcoded to 'error' so an on-device image-prep failure stops looking
      // identical to a dead socket.
      analytics.track(
        FunnelEvents.mealAnalysisFailed,
        props: {
          'reason': authFailureReason(e),
          'abandoned': !mounted,
          'duration_ms': elapsed.elapsedMilliseconds,
        },
      );
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  /// Packaged product detected by the meal model. Offer to switch to barcode
  /// scanning (accurate score path) or analyze the photo as a meal anyway.
  void _showPackagedProductDialog() {
    final l10n = context.l10n;
    final colors = context.colors;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surfaceCard,
        icon: Icon(Icons.inventory_2_outlined, color: colors.primary, size: 36),
        title: Text(
          l10n.aiPackagedTitle,
          style: TextStyle(color: colors.textPrimary),
        ),
        content: Text(
          l10n.aiPackagedBody,
          style: TextStyle(color: colors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              l10n.aiAnalyzeAnyway,
              style: TextStyle(color: colors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              // Ask the scanner to come back up in barcode mode, then leave
              // this screen — the scanner consumes the request on resume.
              ref.read(pendingScannerModeProvider.notifier).state = 0;
              context.pop();
            },
            child: Text(
              l10n.scanBarcodeTitle,
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _recalculateNutrition() async {
    final text = _ingredientsController.text.trim();
    final portionNote = _portionNoteController.text.trim();
    if (_recalcLoading || _result == null) return;
    if (text.isEmpty && portionNote.isEmpty) return;
    setState(() => _recalcLoading = true);
    try {
      final ingredients = text.isEmpty
          ? (_result!.ingredientsText ?? '')
          : text;
      final note = portionNote.isEmpty ? null : portionNote;
      // Proxy for everyone (guests included), same as _analyzeFood.
      // `ref` is only read before the first await, as there (NUTRILENS-J).
      final geminiAiService = ref.read(geminiAiServiceProvider);
      final deviceHash = await ref.read(deviceIdServiceProvider).deviceHash();
      if (!mounted) return;
      final recalc = await geminiAiService.recalculateMeal(
        ingredientsText: ingredients,
        portionNote: note,
        deviceHash: deviceHash,
      );
      if (!mounted) return;
      if (recalc != null) {
        setState(() {
          _result = MealAnalysisResult(
            foodName: _result!.foodName,
            // Prefer the model's new portion estimate; fall back to old.
            portionGrams: recalc.portionGrams > 0
                ? recalc.portionGrams
                : _result!.portionGrams,
            ingredientsText: text.isEmpty ? _result!.ingredientsText : text,
            nutriments: recalc.nutriments,
            confidence: _result!.confidence,
            description: _result!.description,
            rawJson: _result!.rawJson,
            foodSource: _result!.foodSource,
          );
          // Fresh estimate → discard any portion adjustment the user
          // had applied to the previous values. The new portion_note
          // they may have just typed is already baked into the
          // recalc result, so 1× is the right starting point.
          _portionMultiplier = 1.0;
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.recalcFailedNutrition)),
          );
        }
      }
    } on GeminiServiceException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.recalcFailed)));
      }
    } finally {
      if (mounted) setState(() => _recalcLoading = false);
    }
  }

  /// Returns true when the guest accepted — the sheet has already routed to
  /// /register, so the caller must not pop. Own try/catch: the meal is saved
  /// by now and a failure here must never read as a save error.
  Future<bool> _offerAccountToGuest() async {
    try {
      final store = ref.read(registerPromptStoreProvider);
      if (!ref.read(isGuestProvider) || !store.shouldPrompt) return false;
      await store.markShown();
      if (!mounted) return false;
      final analytics = ref.read(analyticsServiceProvider);
      analytics.track(
        FunnelEvents.registerPromptShown,
        props: {'trigger': 'meal_saved'},
      );
      final accepted = await GuestRegisterSheet.showMealSaved(context);
      analytics.track(
        accepted
            ? FunnelEvents.registerPromptAccepted
            : FunnelEvents.registerPromptDismissed,
      );
      return accepted;
    } catch (e) {
      debugPrint('[FoodResult] register prompt failed: $e');
      return false;
    }
  }

  /// [auto] is true when the back gesture saved the meal (see PopScope).
  /// It is tracked as its own source so the activation funnel does not
  /// count a reflexive back as a deliberate save, and it skips the
  /// full-screen prompts (metrics wizard, store review, notification
  /// permission, guest account offer) a user who is leaving should not see.
  Future<void> _saveMeal({bool auto = false}) async {
    if (_result == null || _result!.isNotFood || _saving) return;

    // Set before the fast check so a second tap during its awaits is ignored;
    // every early return below resets it via the finally.
    setState(() => _saving = true);

    try {
      // Saving a meal breaks a running fast: read it fresh (not a watched
      // value) and let the user back out before anything is written.
      final activeFast = await ref.read(activeFastProvider.future);
      if (activeFast != null) {
        if (!mounted) return;
        final elapsed = activeFast.elapsed(ref.read(fastingClockProvider)());
        if (!await confirmMealDuringFast(context, elapsed)) return;
        if (!mounted) return;
        await ref.read(fastingControllerProvider).end(source: 'meal_save');
        if (!mounted) return;
      }

      // Guests get the kGuestUserId sentinel so meals land in local
      // Drift the same as authenticated users — no auth check needed.
      final userId = ref.read(effectiveUserIdProvider);
      if (userId == null) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.saveFailedAuth)));
        }
        return;
      }

      const uuid = Uuid();
      final mealId = uuid.v4();
      final defaults = mealDefaultsFor(_capturedAt);
      final thumbnailPath = await const MealThumbnailService().saveThumbnail(
        mealId: mealId,
        imageBytes: widget.imageBytes,
      );

      // Apply the user-chosen portion multiplier (½× / 1× / 1½× / 2×)
      // to both the macros and the kcal total before persistence. HP
      // Score is calculated on the original per-portion nutrition (it
      // measures food quality, not quantity), so scaling there would
      // distort the result — we score before scaling.
      final scaledNutriments = _result!.nutriments.scaled(_portionMultiplier);
      final calculator = ref.read(hpScoreCalculatorProvider);
      final hpResult = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: _result!.nutriments,
        ingredientsText: _result!.ingredientsText,
      );

      final meal = MealEntryEntity(
        id: mealId,
        userId: userId,
        photoThumbnailPath: thumbnailPath,
        mealName: _mealNameController.text.trim().isEmpty
            ? defaults.name
            : _mealNameController.text.trim(),
        brand: _brandController.text.trim().isEmpty
            ? defaults.brand
            : _brandController.text.trim(),
        mealType: defaults.type,
        capturedAt: _capturedAt,
        ingredientsText: _ingredientsController.text.trim().isNotEmpty
            ? _ingredientsController.text.trim()
            : _result!.ingredientsText,
        nutriments: scaledNutriments,
        calories: scaledNutriments.energyKcal ?? 0,
        hpScore: hpResult.hpScore,
        confidence: _result!.confidence,
        portionGrams: (_result!.portionGrams * _portionMultiplier).round(),
        aiRawJson: _result!.rawJson,
      );

      await ref.read(mealLocalDataSourceProvider).saveMeal(meal);
      _saved = true;
      // Tracked after the local write, which is the authoritative one — the
      // premium cloud push below is best-effort and must not decide whether
      // this counts as activation.
      ref
          .read(analyticsServiceProvider)
          .track(
            FunnelEvents.mealAdded,
            props: {'source': auto ? 'auto_back' : 'food_scan'},
          );
      // Premium users get a cloud backup; free users stay local-only.
      // Best-effort, fire-and-forget — the local save above is authoritative.
      if (ref.read(isPremiumProvider)) {
        unawaited(ref.read(mealSyncServiceProvider).pushMeal(meal));
      }
      ref.invalidate(mealsProvider);
      ref.invalidate(calorieChartDataProvider);
      ref.invalidate(todayCalorieTotalProvider);
      // Home-screen widget reflects today's kcal — refresh on save so the
      // user sees the new total without waiting for the OS scheduler.
      unawaited(ref.read(homeWidgetServiceProvider).refresh(userId: userId));

      if (!mounted) return;

      // İlk öğün kaydından sonra kişisel kalori hedefi sihirbazını sun —
      // yalnızca metrics kaydı YOKSA ve MetricsPromptStore.shouldPrompt()
      // true dönüyorsa (kullanıcı daha önce reddetmemiş/tamamlamamışsa).
      // `await` sonrası her `context`/`ref` kullanımından önce `mounted`
      // kontrolü şart (bkz. commit accf979: dispose sonrası ref erişimi
      // hatası) — bu yüzden hem sihirbaz push'undan önce hem de sonrasında
      // ayrı ayrı kontrol ediliyor.
      //
      // Kendi try/catch'inde: öğün bu noktada ZATEN kaydedildi ve
      // meal_added gönderildi (yukarıda) — bu bloktaki bir hata (ör.
      // Drift/SharedPreferences okuması) dışarıdaki catch'e sızıp
      // kullanıcıya "kayıt başarısız" göstermemeli ve aşağıdaki
      // context.pop()'u engellememeli. Aksi halde kullanıcı zaten
      // kaydedilmiş bir öğünü tekrar kaydetmeye çalışır ve yinelenen kayıt
      // oluşur (code review bulgusu — kaydın başarısı kayıt-sonrası bir yan
      // etkinin başarısına bağlı olmamalı).
      var metricsWizardShown = false;
      try {
        final promptStore = ref.read(metricsPromptStoreProvider);
        final metrics = await ref
            .read(userMetricsLocalDataSourceProvider)
            .get(userId);
        if (!mounted) return;

        if (!auto && metrics == null && await promptStore.shouldPrompt()) {
          if (!mounted) return;
          ref
              .read(analyticsServiceProvider)
              .track(FunnelEvents.metricsPromptShown);
          metricsWizardShown = true;
          // rootNavigator: same reason as the profile entry point — the
          // wizard needs the whole screen, not what is left over above the
          // shell's ad banner and nav bar.
          await Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const MetricsWizardScreen()),
          );
        }
      } catch (e) {
        debugPrint('[FoodResult] metrics prompt trigger failed: $e');
      }

      // Store review ask — own try/catch for the same reason as the
      // metrics prompt above: the meal is already saved, a failure here
      // must never surface as a save error.
      try {
        final shouldPrompt = await ref
            .read(reviewPromptStoreProvider)
            .recordMealSavedAndShouldPrompt();
        if (!auto && shouldPrompt) {
          final inAppReview = InAppReview.instance;
          // Only consume the one-shot flag when the ask actually went out —
          // if the OS review API isn't available yet (e.g. no Play Store
          // signed-in session), retry on the next meal save instead of
          // forfeiting the request forever.
          if (await inAppReview.isAvailable()) {
            ref
                .read(analyticsServiceProvider)
                .track(FunnelEvents.reviewPromptRequested);
            await inAppReview.requestReview();
            await ref.read(reviewPromptStoreProvider).markRequested();
          }
        }
      } catch (e) {
        debugPrint('[FoodResult] review prompt trigger failed: $e');
      }

      // Daily meal reminder — own try/catch, same non-blocking contract.
      // First meal ever: ask OS permission once. Every meal: skip today's
      // reminder and arm tomorrow's (mealLoggedToday: true).
      try {
        final notifPromptStore = ref.read(notificationPromptStoreProvider);
        if (!auto && await notifPromptStore.shouldPrompt()) {
          await notifPromptStore.markAsked();
          await ref.read(notificationServiceProvider).requestPermission();
        }
        if (!mounted) return;
        await ref
            .read(notificationServiceProvider)
            .rescheduleDailyReminder(
              mealLoggedToday: true,
              title: context.l10n.mealReminderTitle,
              body: context.l10n.mealReminderBody,
            );
      } catch (e) {
        debugPrint('[FoodResult] daily reminder trigger failed: $e');
      }
      if (!mounted) return;

      // Guest value moment: offer an account once, but never stacked on top
      // of the full-screen metrics wizard this same save already opened.
      if (!auto && !metricsWizardShown && await _offerAccountToGuest()) {
        return;
      }
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final savedMsg = context.l10n.mealSavedToast;
      context.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(savedMsg),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } catch (e) {
      debugPrint('[FoodResult] save error: $e');
      ref
          .read(analyticsServiceProvider)
          .track(
            FunnelEvents.mealSaveFailed,
            props: {'reason': authFailureReason(e)},
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _shareMeal() async {
    final result = _result;
    if (result == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final image = MemoryImage(widget.imageBytes);
      await precacheImage(image, context);
      if (!mounted) return;

      final n = result.nutriments.scaled(_portionMultiplier);
      final cals = (n.energyKcal ?? 0).round();
      final card = MealShareCard(
        image: image,
        foodName: result.foodName,
        calories: cals,
        protein: (n.proteins ?? 0).round(),
        carbs: (n.carbohydrates ?? 0).round(),
        fat: (n.fat ?? 0).round(),
        portionGrams: (result.portionGrams * _portionMultiplier).round(),
        footer: l10n.shareCalculatedWith,
      );
      final caption = ShareCaption.forMeal(
        foodName: result.foodName,
        calories: cals,
        calculatedLabel: l10n.shareCalculatedWith,
        storeUrl: AppLinks.shareStoreUrl,
      );

      await ref
          .read(shareServiceProvider)
          .captureAndShare(
            context: context,
            card: card,
            logicalSize: const Size(360, 360),
            pixelRatio: 3.0,
            fileName:
                'nutrilens_meal_${DateTime.now().millisecondsSinceEpoch}.png',
            caption: caption,
          );
      ref.read(analyticsServiceProvider).track(FunnelEvents.mealShared);
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  /// A finished analysis that is actually a meal. A non-food photo (vacuum
  /// hose, desk, blurry frame) gets no save bar and no share button, so it
  /// can never end up in the meal log.
  bool get _hasMeal =>
      !_loading && _error == null && _result != null && !_result!.isNotFood;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return PopScope(
      canPop: !_hasMeal || _saved || _discarded || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !_hasMeal || _saved || _discarded || _saving) return;
        unawaited(_saveMeal(auto: true));
      },
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          title: Text(l10n.aiAnalysisResult),
          backgroundColor: Colors.transparent,
          actions: [
            if (_hasMeal) ...[
              IconButton(
                tooltip: l10n.cancel,
                icon: const Icon(Icons.close_rounded),
                onPressed: _saving
                    ? null
                    : () {
                        setState(() => _discarded = true);
                        context.pop();
                      },
              ),
              IconButton(
                tooltip: l10n.share,
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: _shareMeal,
              ),
            ],
          ],
        ),
        body: _loading
            ? _buildLoading(l10n, colors)
            : _error != null
            ? _buildError(l10n, colors)
            : _result!.isNotFood
            ? _buildNotFood(l10n, colors)
            : _buildResult(l10n, colors),
        // Sticky save CTA. It used to be the last widget of a long scroll —
        // below the photo, the name/brand fields, the macro grid, the portion
        // chips, the HP-Score bar and the description — so on a phone it sat
        // roughly a screen and a half below the fold. The result page reads as
        // a report, and a reader with no visible next step leaves: in the
        // funnel 22 devices reached `meal_analysis_succeeded` over 7 days and
        // exactly 1 reached `meal_added`. As a `bottomNavigationBar` the
        // Scaffold lays the body out above it, so the action is on screen from
        // the first frame and nothing gets covered.
        bottomNavigationBar: _hasMeal
            ? MealSaveBar(
                onSave: _saveMeal,
                saving: _saving,
                label: l10n.saveToMeals,
              )
            : null,
      ),
    );
  }

  /// Loading view: shows the captured photo with a scanning-line animation
  /// sweeping vertically — gives the user concrete visual feedback that
  /// the image is being processed instead of a generic spinner.
  Widget _buildLoading(AppLocalizations l10n, AppColorsExtension colors) {
    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ScanningPhoto(image: MemoryImage(widget.imageBytes)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          CircularProgressIndicator(color: colors.primary),
          const SizedBox(height: 16),
          Text(
            l10n.aiAnalyzing,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildError(AppLocalizations l10n, AppColorsExtension colors) {
    final isServiceDown = _serviceUnavailable;
    final iconColor = isServiceDown || _connectionLost
        ? colors.warning
        : colors.error;
    final icon = _connectionLost
        ? Icons.wifi_off_rounded
        : isServiceDown
        ? Icons.cloud_off_rounded
        : Icons.error_outline_rounded;
    final message = _quotaExhausted
        ? l10n.aiQuotaExhausted
        : _connectionLost
        ? l10n.aiNetworkError
        : isServiceDown
        ? l10n.aiServiceUnavailableNoFallback
        : l10n.aiFailed;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: iconColor),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _analyzeFood(retry: true),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.retry),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.pop(),
              child: Text(l10n.aiRetake),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotFood(AppLocalizations l10n, AppColorsExtension colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.memory(
                widget.imageBytes,
                fit: BoxFit.cover,
                cacheWidth: 1080,
              ),
            ),
          ),
          const SizedBox(height: 32),
          Icon(Icons.no_food_outlined, size: 64, color: colors.warning),
          const SizedBox(height: 16),
          Text(
            l10n.aiNotFoodTitle,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.aiNotFoodBody,
            style: TextStyle(fontSize: 15, color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.camera_alt_rounded),
            label: Text(l10n.aiRetake),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(AppLocalizations l10n, AppColorsExtension colors) {
    final result = _result!;
    final confidencePercent = (result.confidence * 100).toInt();
    // All UI below renders the SCALED nutrients so the BentoGrid,
    // EditorialTable and HP-Score bar update live as the user picks a
    // portion-multiplier chip. Save path applies the same factor (see
    // _saveMeal).
    final nutriments = result.nutriments.scaled(_portionMultiplier);
    final hpScore = _estimateHpScore(result.nutriments);
    final scaledPortion = (result.portionGrams * _portionMultiplier).round();

    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.memory(
                  widget.imageBytes,
                  fit: BoxFit.cover,
                  cacheWidth: 1080,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                result.foodName,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _mealNameController,
                    decoration: InputDecoration(
                      labelText: l10n.mealNameLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _brandController,
                    decoration: InputDecoration(
                      labelText: l10n.mealSourceLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildBadge(
                    '${l10n.aiEstimatedPortion}: ~${scaledPortion}g',
                    colors,
                  ),
                  _buildBadge(
                    '${l10n.aiConfidence}: %$confidencePercent',
                    colors,
                    isWarning: result.confidence < 0.6,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              l10n.aiConfidenceHint,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.35,
                color: colors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _PortionMultiplierSelector(
              value: _portionMultiplier,
              onChanged: (v) => setState(() => _portionMultiplier = v),
              colors: colors,
            ),
          ),
          if (result.confidence < 0.6) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: colors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.aiLowConfidence,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          HealthScoreBar(hpScore: hpScore),
          const SizedBox(height: 8),
          // Rated per 100 g of the AI's own (unscaled) portion; additives are
          // left out because a photo estimate never reports E-codes.
          PersonalFitSection(
            surface: PersonalFitSurface.meal,
            per100g: result.portionGrams > 0
                ? result.nutriments.scaled(100 / result.portionGrams)
                : const NutrimentsEntity(),
            ingredientsText: result.ingredientsText,
            excludedCriteria: const {FitCriterion.avoidAdditives},
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                BentoNutritionGrid(
                  nutriments: nutriments,
                  dailyCalories: ref.watch(dailyCalorieTargetProvider),
                ),
                const SizedBox(height: 16),
                PremiumBlurGate(
                  feature: 'nutrient_detail',
                  child: EditorialNutrientTable(
                    nutriments: nutriments,
                    basisLabel: l10n.nutritionBasisGrams(scaledPortion),
                    personalDailyCalories: ref.watch(
                      personalDailyCaloriesProvider,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.estimatedContent,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _ingredientsController,
                  maxLines: null,
                  minLines: 3,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: colors.textSecondary,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.editIngredientsHint,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.portionNoteLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _portionNoteController,
                  maxLines: 2,
                  minLines: 1,
                  textInputAction: TextInputAction.done,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: colors.textSecondary,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.portionNoteHint,
                    hintStyle: TextStyle(
                      color: colors.textMuted,
                      fontSize: 12.5,
                    ),
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _recalcLoading ? null : _recalculateNutrition,
                    icon: _recalcLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(l10n.recalculate),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.recalcHint,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: colors.textMuted,
                    height: 1.4,
                  ),
                ),
                if (result.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    result.description,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Save lives in the sticky bar now (see [_buildSaveBar]); only the
          // secondary escape stays at the end of the content.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.camera_alt_rounded),
                label: Text(l10n.aiRetake),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildBadge(
    String text,
    AppColorsExtension colors, {
    bool isWarning = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isWarning
            ? colors.warning.withValues(alpha: 0.12)
            : colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isWarning ? colors.warning : colors.primary,
        ),
      ),
    );
  }

  double _estimateHpScore(NutrimentsEntity n) {
    final sugarRisk =
        ((n.sugars ?? 0) / ScoreConstants.sugarMaxRef).clamp(0.0, 1.0) * 100;
    final saltRisk =
        ((n.salt ?? 0) / ScoreConstants.saltMaxRef).clamp(0.0, 1.0) * 100;
    final satFatRisk =
        ((n.saturatedFat ?? 0) / ScoreConstants.saturatedFatMaxRef).clamp(
          0.0,
          1.0,
        ) *
        100;
    final riskFactor =
        sugarRisk * ScoreConstants.sugarWeight +
        saltRisk * ScoreConstants.saltWeight +
        satFatRisk * ScoreConstants.saturatedFatWeight;

    final fiberBonus =
        ((n.fiber ?? 0) / ScoreConstants.fiberExcellent).clamp(0.0, 1.0) * 100;
    final proteinBonus =
        ((n.proteins ?? 0) / ScoreConstants.proteinExcellent).clamp(0.0, 1.0) *
        100;
    const naturalnessBonus = ScoreConstants.novaUnknownNaturalness;
    final nutriFactor =
        fiberBonus * ScoreConstants.fiberWeight +
        proteinBonus * ScoreConstants.proteinWeight +
        naturalnessBonus * ScoreConstants.naturalnessWeight;

    return (100 -
            riskFactor * ScoreConstants.riskWeight +
            nutriFactor * ScoreConstants.nutriWeight)
        .clamp(0.0, 100.0);
  }
}

/// Four-chip portion selector shown below the AI's portion badge.
/// Lets the user say "AI guessed roughly right, but I ate
/// half / 1.5× / twice as much" without having to write a free-form
/// portion note. The multiplier scales both the visible nutrition
/// preview and the values that ultimately land in the meal_entries
/// row. 1× is the default; the chip with the matching value renders
/// filled with the brand gradient.
class _PortionMultiplierSelector extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final AppColorsExtension colors;

  const _PortionMultiplierSelector({
    required this.value,
    required this.onChanged,
    required this.colors,
  });

  static const _options = <_PortionOption>[
    _PortionOption(value: 0.5, emoji: '🥄', sub: '½'),
    _PortionOption(value: 1.0, emoji: '🍽', sub: '1×'),
    _PortionOption(value: 1.5, emoji: '🍴', sub: '1½×'),
    _PortionOption(value: 2.0, emoji: '🍛', sub: '2×'),
  ];

  String _label(BuildContext context, double value) {
    final l10n = context.l10n;
    if (value <= 0.5) return l10n.portionLittle;
    if (value <= 1.0) return l10n.portionNormal;
    if (value <= 1.5) return l10n.portionLots;
    return l10n.portionTwoServings;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.portionQuestion,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final opt in _options) ...[
              Expanded(child: _chip(context, opt)),
              if (opt != _options.last) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }

  Widget _chip(BuildContext context, _PortionOption opt) {
    final selected = (value - opt.value).abs() < 0.001;
    return GestureDetector(
      onTap: () => onChanged(opt.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: selected ? colors.primaryGradient : null,
          color: selected ? null : colors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? Colors.transparent : colors.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(opt.emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 2),
            Text(
              _label(context, opt.value),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.black : colors.textPrimary,
              ),
            ),
            Text(
              opt.sub,
              style: TextStyle(
                fontSize: 10,
                color: selected
                    ? Colors.black.withValues(alpha: 0.6)
                    : colors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortionOption {
  final double value;
  final String emoji;
  final String sub;
  const _PortionOption({
    required this.value,
    required this.emoji,
    required this.sub,
  });
}
