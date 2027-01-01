import '../../../l10n/generated/app_localizations.dart';
import '../domain/breathing_method.dart';
import 'providers/breathing_provider.dart';

BreathingReminderCopy breathingReminderCopy(AppLocalizations l10n) =>
    (title: l10n.breathingReminderTitle, body: l10n.breathingReminderBody);

String breathingMethodName(AppLocalizations l10n, BreathingMethod method) =>
    switch (method) {
      BreathingMethod.even => l10n.breathingMethodEven,
      BreathingMethod.longExhale => l10n.breathingMethodLongExhale,
      BreathingMethod.box => l10n.breathingMethodBox,
      BreathingMethod.fourSevenEight => l10n.breathingMethodFourSevenEight,
      BreathingMethod.oneOneTwo => l10n.breathingMethodOneOneTwo,
    };

/// "4-7-8 sn · 4 tur". The pattern is isolated left-to-right, or Arabic
/// would show it backwards.
String breathingRhythmLabel(AppLocalizations l10n, BreathingRhythm rhythm) =>
    l10n.breathingRhythm('\u2066${rhythm.pattern}\u2069', rhythm.rounds);

String breathPhaseLabel(AppLocalizations l10n, BreathPhase phase) =>
    switch (phase) {
      BreathPhase.inhale => l10n.breathingInhale,
      BreathPhase.holdFull || BreathPhase.holdEmpty => l10n.breathingHold,
      BreathPhase.exhale => l10n.breathingExhale,
    };
