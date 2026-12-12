# Weight Tracking Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Weight history, goal progress bar and an optional weekly reminder.
**Architecture:** New `lib/features/weight/` mirroring `features/water` (Drift datasource → providers/controller → card + screen). The datasource keeps `user_metrics.weight_kg` equal to the newest entry in one transaction.
**Tech Stack:** Flutter, Riverpod, Drift (schema 10), flutter_local_notifications. No new package.
**Spec:** `docs/superpowers/specs/2026-12-13-weight-tracking-design.md`

## Global Constraints
- 30–300 kg; one entry per local day; no weight value in analytics; copy in tr/en/es/pt/ar/zh.
- Execution: inline, in the working tree; commits only when the user asks.

## Review Focus
- "82,4" typed with a comma → 82.4 (Task 1).
- Goal changed mid-way, or changed from losing to gaining → bar restarts (Task 1).
- Editing an old entry must not change today's calorie target (Task 2).
- Guest with weights signs into an account that has its own → account rows win, guest rows removed (Task 2).
- App opened daily without logging → reminder still at most weekly (Task 1).

### Task 1: Pure rules
Files: `lib/features/weight/domain/{weight_entry,weight_progress}.dart`, `lib/core/services/calorie_target_calculator.dart`; tests `test/features/weight/weight_progress_test.dart`, `test/core/services/calorie_target_calculator_test.dart`.
Produces: `WeightEntry{day, weightKg, targetWeightKg?}`; `WeightProgress{startKg,currentKg,targetKg,fraction,doneKg,totalKg,reached}`; `weightProgress(List<WeightEntry> asc, double? target)`; `weightChange(entries, now, {days = 30}) → double?`; `parseWeightKg(String) → double?`; `weightReminderTimes({now, lastDay}) → List<DateTime>`; `isBelowHealthyRange({heightCm, weightKg}) → bool`.
- [ ] Failing tests → implement → pass.

### Task 2: Storage
Files: `weight_entries_table.dart`, `app_database.dart` (v10 + seed from `user_metrics`), `drift_schemas/`, `weight_local_datasource.dart`, guest migration, data deletion; tests for migration v10, datasource, guest migration, deletion.
Produces: `WeightLocalDataSource{getAll, log, edit, delete, recordMetrics, count, reassignOwner, deleteFor}`.
- [ ] Failing tests → implement → pass.

### Task 3: Controller, reminders, wiring
Files: `weight_provider.dart`, `weight_settings_store.dart`, `notification_service.dart` (ids 5000–5003, type `weight`), `analytics_event.dart`, `app_shell_screen.dart`, `auth_provider.dart`, `metrics_wizard_screen.dart`, `profile_screen.dart`.
- [ ] Failing controller/notification tests → implement → pass.

### Task 4: UI
Files: `weight_card.dart`, `weight_chart.dart`, `weight_entry_dialog.dart`, `weight_screen.dart`, router, meals screen, six `.arb` files.
- [ ] Widget tests (empty, goal, no goal, add, edit, delete, long locale at 360 dp) → implement → pass.

### Task 5: Verify
- [ ] `flutter analyze`, full `flutter test`, emulator screenshots in tr and ar.
