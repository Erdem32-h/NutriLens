import 'package:flutter/foundation.dart';

/// A single funnel data point, queued on-device before being flushed to
/// Supabase in batches.
///
/// Deliberately dumb: no device hash, no user id, no app version. Those are
/// identical for every event in a batch, so [AnalyticsService] stamps them
/// once at flush time instead of copying them onto every queued row.
@immutable
class AnalyticsEvent {
  const AnalyticsEvent({
    required this.name,
    required this.sessionId,
    required this.occurredAt,
    this.props = const {},
  });

  /// Must satisfy `^[a-z][a-z0-9_]{2,63}$` — the server drops anything else.
  /// Use the constants in [FunnelEvents] rather than string literals.
  final String name;

  /// Groups the events of one app launch. Lets a query ask "of the sessions
  /// that opened the scanner, how many reached a product page" without
  /// conflating two separate launches by the same device.
  final String sessionId;

  /// Client clock at the moment the event happened, not the moment it was
  /// uploaded — an offline batch can be flushed hours later.
  final DateTime occurredAt;

  /// Small, non-identifying context. Never put user text, emails, or raw
  /// barcodes here; see [FunnelEvents] for what each event carries.
  final Map<String, Object?> props;

  Map<String, Object?> toJson() => {
    'event': name,
    'session_id': sessionId,
    'occurred_at': occurredAt.toUtc().toIso8601String(),
    'props': props,
  };

  static AnalyticsEvent? tryFromJson(Map<String, Object?> json) {
    final name = json['event'];
    final sessionId = json['session_id'];
    final occurredAt = DateTime.tryParse(json['occurred_at'] as String? ?? '');
    if (name is! String || sessionId is! String || occurredAt == null) {
      return null;
    }
    final props = json['props'];
    return AnalyticsEvent(
      name: name,
      sessionId: sessionId,
      occurredAt: occurredAt,
      props: props is Map<String, Object?> ? props : const {},
    );
  }
}

/// The funnel vocabulary, in the order a healthy first session hits it.
///
/// These names are load-bearing: `analytics_funnel_steps` in the migration
/// maps them onto ordered steps. Renaming one here without updating that
/// view silently drops a step out of every report.
abstract final class FunnelEvents {
  // --- Launch ---------------------------------------------------------
  /// props: `first_launch` (bool), `session_state` (loggedOut|guest|authenticated)
  static const appOpened = 'app_opened';

  // --- Onboarding -----------------------------------------------------
  static const onboardingShown = 'onboarding_shown';

  /// props: `page` (int) — how far they got before leaving.
  static const onboardingPageViewed = 'onboarding_page_viewed';
  static const onboardingCompleted = 'onboarding_completed';
  static const onboardingSkipped = 'onboarding_skipped';

  /// They left onboarding without either finishing it or asking for login.
  ///
  /// Fills the blind spot that made the biggest leak in the funnel
  /// unreadable: 46 of 116 devices that saw page 0 in the week to 2026-08-07
  /// produced nothing after the launch burst. Nothing fires while someone
  /// sits on an onboarding page, so "closed it in two seconds" and "read it
  /// for a minute and gave up" were indistinguishable — the first is store
  /// browsing, the second is a copy problem, and they need opposite fixes.
  ///
  /// props: `page` (int), `seconds` (int, time on the screen),
  /// `reason` (background — app sent to background | disposed — navigated
  /// away without completing).
  static const onboardingAbandoned = 'onboarding_abandoned';

  // --- Entering a session ---------------------------------------------
  //
  // Everything in this block carries `method` (email|google|apple). Without
  // it the funnel only ever saw the email form: Google and Apple sign-in go
  // through [SocialLoginButtons], which reported nothing at all, so 65 of
  // the first 77 accounts existed in `auth.users` with no funnel event
  // behind them and registration read as zero.
  static const authScreenShown = 'auth_screen_shown';
  static const guestStarted = 'guest_started';

  /// A guest was offered an account at a value moment (not at a locked
  /// feature — those go through `GuestGateExtension.requireAuthOr`).
  /// props: `trigger` (meal_saved)
  static const registerPromptShown = 'register_prompt_shown';
  static const registerPromptAccepted = 'register_prompt_accepted';
  static const registerPromptDismissed = 'register_prompt_dismissed';

  /// The register button was pressed. Fires BEFORE client-side validation,
  /// which is what separates it from [registerStarted]: the difference
  /// between the two counts people who tapped and bounced off a red field.
  /// Previously that population was invisible — 60 devices reached the form
  /// and 2 produced any event, with no way to tell "never tapped" from
  /// "tapped and could not get past validation".
  ///
  /// props: `method`
  static const registerSubmitTapped = 'register_submit_tapped';

  /// Client-side validation stopped a register submit. Names the fields,
  /// never their contents, so the gap between [registerSubmitTapped] and
  /// [registerStarted] can be split by cause (2026-10, Android: 61 taps,
  /// 9 starts, cause unknown).
  ///
  /// props: `method`, `fields` (comma-separated, screen order:
  /// name, email, password, confirm_password)
  static const registerValidationFailed = 'register_validation_failed';

  /// Client-side validation passed and the account request went out.
  /// props: `method`
  static const registerStarted = 'register_started';

  /// props: `method`, `awaiting_confirmation` (bool, email only)
  static const registerSucceeded = 'register_succeeded';

  /// props: `method`, `reason` (short machine code, never the raw error text)
  static const registerFailed = 'register_failed';

  /// The sign-in button was pressed. Fires BEFORE client-side validation,
  /// mirroring [registerSubmitTapped] so the two funnels stay comparable:
  /// the difference against [loginStarted] counts people who tapped and
  /// bounced off a red field.
  ///
  /// props: `method`
  static const loginSubmitTapped = 'login_submit_tapped';

  /// Client-side validation passed and the sign-in request went out.
  /// props: `method`
  static const loginStarted = 'login_started';

  /// props: `method`
  ///
  /// Social sign-in reports success here rather than through
  /// [registerSucceeded], because the client cannot tell a new account from
  /// a returning one — [UserEntity] carries no creation timestamp. The
  /// distinction is exact server-side: join `auth.users.created_at` against
  /// the event timestamp.
  static const loginSucceeded = 'login_succeeded';

  /// props: `method`, `reason`
  static const loginFailed = 'login_failed';

  // --- Scanning -------------------------------------------------------
  /// props: `source` (nav|meals|products|widget|deeplink)
  static const scannerOpened = 'scanner_opened';

  /// The camera preview is actually live. The gap between this and
  /// [scannerOpened] is where a permission wall or a black preview hides —
  /// both of which look identical to "user opened the scanner and left" in
  /// any server-side table.
  /// props: `mode`, `primed` (see [scanCameraFailed])
  static const scanCameraReady = 'scan_camera_ready';

  /// props: `reason` (permission_denied|unavailable|error), `mode`,
  /// `primed` (bool — false means this visit showed the camera rationale
  /// sheet first, i.e. the camera had never worked on this install).
  ///
  /// `primed` exists to measure that sheet. Over 7 days on 1.2.3+14,
  /// `permission_denied` hit 101 devices — 85 of them exactly once, at the
  /// first ask — and 62 never reached [scanCameraReady] afterwards, which is
  /// 18% of everyone who opened the scanner. Compare denial rates across
  /// `primed` to see whether explaining first actually moves that.
  static const scanCameraFailed = 'scan_camera_failed';

  /// props: `mode` (barcode|food), `input` (camera|gallery|manual) — no
  /// barcode value, that would turn the table into a per-device consumption
  /// profile.
  static const scanBarcodeDetected = 'scan_barcode_detected';

  /// The AI (food) shutter fired and produced a frame, or the user picked a
  /// meal photo from the gallery. Sits between
  /// [scanCameraReady] and the meal-analysis events: without it, a device
  /// that got the camera up but never tapped is indistinguishable from one
  /// that tapped and had analysis fail — both stall at `camera_ready`.
  /// props: `mode` (food), `source` (camera|gallery)
  static const scanPhotoCaptured = 'scan_photo_captured';

  /// props: `source` (local|off|api|community|ocr) — which link of the
  /// lookup chain answered.
  static const scanLookupSucceeded = 'scan_lookup_succeeded';

  /// A guest scan was granted without the server authorising it: the
  /// device has never synced and the server was unreachable, so the one-off
  /// offline courtesy scan was spent. No props.
  ///
  /// Worth watching. The courtesy flag lives in app storage, so clearing app
  /// data refills it; the abuse is capped at one on-device barcode lookup per
  /// cycle (no server call, no model spend), but a count that climbs out of
  /// proportion to installs means someone is running the loop anyway.
  static const guestGoodwillScan = 'guest_goodwill_scan';

  /// props: `reason` (gallery_no_barcode|gallery_error — the picked photo had
  /// no readable barcode / could not be opened;
  /// not_found|network|limit|error|limit_network — the
  /// server-side scan-limit check itself failed, which blocks the scan and
  /// shows a "check your connection" snackbar), `detail` (machine code for
  /// the underlying cause on `limit_network`).
  static const scanLookupFailed = 'scan_lookup_failed';

  /// props: `has_score` (bool), `has_image` (bool), `is_complete` (bool —
  /// false when the page was shown with a note about missing facts)
  static const productViewed = 'product_viewed';

  // --- AI meal analysis (the food branch, default mode) ---------------
  // These split the widest blind spot in the funnel: the gap between the
  // camera coming up and a meal being saved. `scan_photo_captured` →
  // `meal_analysis_started` → succeeded|failed → `meal_added` turns a single
  // opaque drop-off into a diagnosable chain.

  /// The proxy meal-analysis call was issued. props: `retry` (bool)
  static const mealAnalysisStarted = 'meal_analysis_started';

  /// The model returned a usable result. props: `low_confidence` (bool),
  /// `packaged` (bool — a retail product shot in the food tab, where the
  /// meal estimate is meaningless and we steer them to barcode),
  /// `duration_ms`, `abandoned` (bool — see [mealAnalysisFailed]).
  ///
  /// Filter on `abandoned = false` when measuring the succeeded→meal_added
  /// conversion: an analysis the user walked away from succeeded technically
  /// but was never seen.
  static const mealAnalysisSucceeded = 'meal_analysis_succeeded';

  /// Analysis failed before a result. props: `reason`
  /// (quota — out of credit/rate-limited 429 | service — proxy down |
  /// otherwise a derived machine code: network, timeout, or the error type),
  /// `status` (HTTP status when the proxy answered), `abandoned` (bool — the
  /// screen was already disposed, i.e. the user backed out before the error
  /// surfaced; those never reached this table before 1.2.4), `duration_ms`.
  ///
  /// `duration_ms` spans on-device image prep plus the full round trip — the
  /// wait the user actually experiences, and the only measurement that can
  /// size the client timeout. The edge function's `execution_time_ms` cannot:
  /// it starts after the uploaded frame has arrived.
  static const mealAnalysisFailed = 'meal_analysis_failed';

  // --- Activation -----------------------------------------------------
  static const favoriteAdded = 'favorite_added';

  /// props: `reason` (guest|error) — the user asked to favourite something
  /// and the app refused. Guests are refused silently (favourites are a
  /// Supabase-backed, auth-only feature), which is a live candidate
  /// explanation for the zero-favourites number and is worth separating
  /// from "nobody ever tried".
  static const favoriteBlocked = 'favorite_blocked';
  static const mealAdded = 'meal_added';

  /// The local write after a successful analysis threw — distinct from the
  /// user simply never tapping save, which looks identical downstream
  /// without this (both are "succeeded but no meal_added"). props: `reason`
  /// (see [authFailureReason], reused here for any error type via its
  /// runtimeType fallback, not just auth).
  static const mealSaveFailed = 'meal_save_failed';
  static const mealEdited = 'meal_edited';
  static const productShared = 'product_shared';
  static const mealShared = 'meal_shared';

  /// The dietitian PDF left the app. props: `days` (period), `logged_days`,
  /// `body` (bool — age, height and weight included)
  static const dietReportShared = 'diet_report_shared';
  static const comparisonShared = 'comparison_shared';
  static const counterfeitShared = 'counterfeit_shared';

  // --- Water ----------------------------------------------------------
  /// Not funnel steps — engagement signal for the water counter.
  static const waterGlassAdded = 'water_glass_added';
  static const waterReminderEnabled = 'water_reminder_enabled';

  /// The full meal list opened. Before the trends tab this was the diary page.
  static const mealLogOpened = 'meal_log_opened';

  /// Trends tab opened.
  static const trendsOpened = 'trends_opened';

  /// Weight tracking. Never carries the weight itself — health data stays out
  /// of analytics. props: `source` (screen)
  static const weightLogged = 'weight_logged';
  static const weightReminderEnabled = 'weight_reminder_enabled';

  /// A breathing set finished. Never carries the method: each one is offered
  /// for a purpose such as stress or sleep, which is health data.
  static const breathingSetCompleted = 'breathing_set_completed';
  static const breathingReminderEnabled = 'breathing_reminder_enabled';

  /// A reminder notification was tapped. props: `type` (water | meal |
  /// ramadan | fasting | weight | breathing | other). The only signal that a reminder brought
  /// someone back.
  static const notificationOpened = 'notification_opened';

  // --- Ramadan ----------------------------------------------------------
  static const ramadanOfferShown = 'ramadan_offer_shown';
  static const ramadanOfferDismissed = 'ramadan_offer_dismissed';

  /// props: `location_source` (city|gps)
  static const ramadanEnabled = 'ramadan_enabled';
  static const ramadanDayMarked = 'ramadan_day_marked';
  static const ramadanSummaryShared = 'ramadan_summary_shared';

  // --- Intermittent fasting --------------------------------------------
  /// props: `protocol` (16:8|18:6|20:4|OMAD)
  static const ifFastStarted = 'if_fast_started';

  /// props: `completed` (bool), `minutes` (int, actual duration),
  /// `source` (button|meal_save)
  static const ifFastEnded = 'if_fast_ended';

  /// props: `protocol`
  static const ifProtocolChanged = 'if_protocol_changed';
  static const ifHistoryPaywallTapped = 'if_history_paywall_tapped';

  // --- Monetization ---------------------------------------------------
  /// props: `trigger` (scan_limit|profile|feature_gate)
  static const paywallShown = 'paywall_shown';

  // --- Kişisel kalori hedefi ------------------------------------------
  /// İlk öğün kaydından sonra ölçü sihirbazı açıldı.
  static const metricsPromptShown = 'metrics_prompt_shown';

  /// Fired when the OS in-app-review sheet is requested. The OS decides
  /// whether it actually renders (both platforms throttle this
  /// independently of the app), so this event measures asks, not shows.
  static const reviewPromptRequested = 'review_prompt_requested';

  /// props: `step` (sex|body|target|activity)
  static const metricsStepCompleted = 'metrics_step_completed';

  /// props: `target_kcal`, `activity`
  static const metricsCompleted = 'metrics_completed';

  /// props: `step` — hangi adımda bırakıldı. Formun nerede kaybettiğini
  /// ölçmeden adım sayısını tartışmak kör uçuş.
  static const metricsDismissed = 'metrics_dismissed';

  // ── Personal fit (Kişisel Uygunluk, Faz A) ──────────────────────────────

  /// A nutrition priority was switched on or off in My Priorities.
  /// props: `criterion` (FitCriterion name), `selected` (bool), `count`
  /// (priorities selected after the change).
  static const prioritiesSet = 'priorities_set';

  /// The personal fit card (or its pick-priorities prompt) was shown; once
  /// per screen. props: `level` (good|caution|notSuitable|prompt),
  /// `surface` (product|meal).
  static const personalFitShown = 'personal_fit_shown';

  /// The pick-priorities prompt was tapped. props: `surface`.
  static const prioritiesCtaTapped = 'priorities_cta_tapped';

  // ── Smart Shopping (Akıllı Alışveriş, Faz C) ────────────────────────────

  /// A ranked alternative card was tapped from Product Detail or Shopping List.
  /// props: `has_fit` (bool), `surface` (product|shopping).
  static const alternativeTapped = 'alternative_tapped';

  /// An item was added to the shopping list.
  /// props: `source` (barcode|text).
  static const shoppingItemAdded = 'shopping_item_added';

  /// User swapped a shopping list item with a suggested healthier alternative.
  /// props: `category` (String?).
  static const alternativeSwapped = 'alternative_swapped';
}
