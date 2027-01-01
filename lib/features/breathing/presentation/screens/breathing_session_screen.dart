import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/breathing_method.dart';
import '../breathing_copy.dart';
import '../providers/breathing_provider.dart';

enum _Stage { waiting, running, interrupted, done }

/// Guides one set of the chosen method. Only a set that runs to its end is
/// counted: closing the screen or leaving the app drops it.
class BreathingSessionScreen extends ConsumerStatefulWidget {
  const BreathingSessionScreen({super.key});

  @override
  ConsumerState<BreathingSessionScreen> createState() =>
      _BreathingSessionScreenState();
}

class _BreathingSessionScreenState extends ConsumerState<BreathingSessionScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  late final AppLifecycleListener _lifecycle;

  /// Kept, since `ref` can't be read in [dispose].
  late final Future<void> Function(bool on) _setAwake;
  late final BreathingRhythm _rhythm;
  late final String Function(BuildContext) _methodName;

  var _stage = _Stage.waiting;
  late BreathMoment _moment;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(breathingSettingsProvider);
    _rhythm = settings.method.rhythm(easy: settings.easy);
    _methodName = (context) =>
        breathingMethodName(context.l10n, settings.method);
    _moment = _rhythm.at(Duration.zero)!;
    _setAwake = ref.read(keepAwakeProvider);
    _lifecycle = AppLifecycleListener(onHide: _interrupt);
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker.dispose();
    unawaited(_keepAwake(false));
    super.dispose();
  }

  Future<void> _keepAwake(bool on) async {
    try {
      await _setAwake(on);
    } catch (e) {
      debugPrint('[Breathing] keep awake failed: $e');
    }
  }

  /// The first set ever waits for the safety note to be accepted.
  Future<void> _begin() async {
    final store = ref.read(breathingSettingsStoreProvider);
    if (!store.safetySeen) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(context.l10n.breathingSafetyTitle),
          content: Text(context.l10n.breathingSafetyBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.l10n.breathingSafetyAccept),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (accepted != true) {
        await Navigator.of(context).maybePop();
        return;
      }
      await store.markSafetySeen();
      if (!mounted) return;
    }
    _start();
  }

  void _start() {
    setState(() {
      _stage = _Stage.running;
      _moment = _rhythm.at(Duration.zero)!;
    });
    HapticFeedback.mediumImpact();
    unawaited(_keepAwake(true));
    _ticker.start();
  }

  void _stop(_Stage stage) {
    _ticker.stop();
    unawaited(_keepAwake(false));
    setState(() => _stage = stage);
  }

  void _interrupt() {
    if (_stage == _Stage.running) _stop(_Stage.interrupted);
  }

  void _onTick(Duration elapsed) {
    final next = _rhythm.at(elapsed);
    if (next == null) {
      unawaited(_finish());
      return;
    }
    if (next.phase != _moment.phase) HapticFeedback.mediumImpact();
    setState(() => _moment = next);
  }

  Future<void> _finish() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    _stop(_Stage.done);
    HapticFeedback.heavyImpact();
    try {
      await ref
          .read(breathingControllerProvider)
          .completeSet(breathingReminderCopy(l10n));
    } catch (e) {
      debugPrint('[Breathing] set save failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(_methodName(context)),
        backgroundColor: Colors.transparent,
        leading: const CloseButton(),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: switch (_stage) {
              _Stage.waiting ||
              _Stage.running => _Guide(moment: _moment, rounds: _rhythm.rounds),
              _Stage.interrupted => _Ended(
                icon: Icons.pause_circle_outline_rounded,
                title: context.l10n.breathingInterrupted,
                action: context.l10n.breathingRestart,
                onAction: _start,
              ),
              _Stage.done => _Ended(
                icon: Icons.check_circle_outline_rounded,
                title: context.l10n.breathingSetDone,
                detail: context.l10n.breathingProgress(
                  ref.watch(breathingTodayProvider).value ?? 0,
                  ref.watch(breathingSettingsProvider).goal,
                ),
                action: context.l10n.breathingAgain,
                onAction: _start,
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// The circle grows on the way in, rests while holding and shrinks on the
/// way out.
class _Guide extends StatelessWidget {
  final BreathMoment moment;
  final int rounds;

  const _Guide({required this.moment, required this.rounds});

  static const _size = 260.0;
  static const _smallest = 0.5;

  double get _scale {
    final eased = Curves.easeInOut.transform(moment.progress);
    return switch (moment.phase) {
      BreathPhase.inhale => _smallest + (1 - _smallest) * eased,
      BreathPhase.holdFull => 1,
      BreathPhase.exhale => 1 - (1 - _smallest) * eased,
      BreathPhase.holdEmpty => _smallest,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.lilac;
    return Column(
      children: [
        // Announced on every change, so the set works without looking.
        Semantics(
          liveRegion: true,
          child: Text(
            breathPhaseLabel(l10n, moment.phase),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 32),
        ExcludeSemantics(
          child: SizedBox.square(
            dimension: _size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  key: const ValueKey('breathing-circle'),
                  scale: MediaQuery.disableAnimationsOf(context) ? 1 : _scale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tint.surface,
                      border: Border.all(color: tint.ink, width: 3),
                    ),
                    child: const SizedBox.square(dimension: _size),
                  ),
                ),
                Text(
                  '${moment.secondsLeft}',
                  key: const ValueKey('breathing-countdown'),
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    color: tint.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          l10n.breathingRound(moment.round, rounds),
          style: TextStyle(fontSize: 16, color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _Ended extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? detail;
  final String action;
  final VoidCallback onAction;

  const _Ended({
    required this.icon,
    required this.title,
    this.detail,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        Icon(icon, size: 72, color: colors.cozy.lilac.ink),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
        ),
        if (detail case final detail?) ...[
          const SizedBox(height: 8),
          Text(
            detail,
            style: TextStyle(fontSize: 16, color: colors.textSecondary),
          ),
        ],
        const SizedBox(height: 28),
        AppButton(label: action, onPressed: onAction),
        const SizedBox(height: 12),
        AppButton(
          label: context.l10n.breathingFinish,
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}
