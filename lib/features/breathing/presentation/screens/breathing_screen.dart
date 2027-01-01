import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../data/breathing_settings_store.dart';
import '../../domain/breathing_method.dart';
import '../breathing_copy.dart';
import '../providers/breathing_provider.dart';

/// Pick a method, set the daily goal and the reminder.
class BreathingScreen extends ConsumerWidget {
  const BreathingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final settings = ref.watch(breathingSettingsProvider);
    final sets = ref.watch(breathingTodayProvider).value ?? 0;
    final controller = ref.read(breathingControllerProvider);
    final copy = breathingReminderCopy(l10n);
    final reminderTime = TimeOfDay(
      hour: settings.reminderMinute ~/ 60,
      minute: settings.reminderMinute % 60,
    );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.breathingTitle),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          32 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Center(
            child: Text(
              l10n.breathingProgress(sets, settings.goal),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final method in BreathingMethod.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MethodTile(
                method: method,
                easy: settings.easy,
                selected: method == settings.method,
                onTap: () => controller.setMethod(method),
              ),
            ),
          if (settings.method.easy != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.breathingEasy),
              subtitle: Text(l10n.breathingEasyBody),
              value: settings.easy,
              onChanged: controller.setEasy,
            ),
          const SizedBox(height: 8),
          AppButton(
            label: l10n.start,
            icon: Icons.play_arrow_rounded,
            onPressed: () => context.pushNamed(RouteNames.breathingSession),
          ),
          const SizedBox(height: 28),
          Text(
            l10n.waterDailyGoal,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: l10n.waterDecreaseGoal,
                onPressed: settings.goal > kMinBreathingGoal
                    ? () => controller.setGoal(settings.goal - 1, copy)
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Text(
                  '${settings.goal}',
                  key: const ValueKey('breathing-goal'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: colors.textPrimary),
                ),
              ),
              IconButton(
                tooltip: l10n.waterIncreaseGoal,
                onPressed: settings.goal < kMaxBreathingGoal
                    ? () => controller.setGoal(settings.goal + 1, copy)
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.breathingReminderSwitch),
            value: settings.reminderEnabled,
            onChanged: (on) async {
              final messenger = ScaffoldMessenger.of(context);
              if (!await controller.setReminderEnabled(on, copy)) {
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.waterPermissionDenied)),
                );
              }
            },
          ),
          if (settings.reminderEnabled)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: Text(l10n.breathingReminderTime),
              trailing: Text(
                reminderTime.format(context),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: reminderTime,
                  // Languages that show 24-hour times need the picker told so:
                  // on a phone set to 12 hours it rejects a typed 21.
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      alwaysUse24HourFormat:
                          MediaQuery.alwaysUse24HourFormatOf(context) ||
                          hourFormat(
                                of: MaterialLocalizations.of(
                                  context,
                                ).timeOfDayFormat(),
                              ) !=
                              HourFormat.h,
                    ),
                    child: child!,
                  ),
                );
                if (picked == null) return;
                await controller.setReminderMinute(
                  picked.hour * 60 + picked.minute,
                  copy,
                );
              },
            ),
          const SizedBox(height: 16),
          Text(
            l10n.breathingSafetyBody,
            style: TextStyle(fontSize: 12.5, color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final BreathingMethod method;
  final bool easy;
  final bool selected;
  final VoidCallback onTap;

  const _MethodTile({
    required this.method,
    required this.easy,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.lilac;
    final name = breathingMethodName(l10n, method);
    final rhythm = breathingRhythmLabel(l10n, method.rhythm(easy: easy));

    return Semantics(
      selected: selected,
      child: AppTapCard(
        key: ValueKey('breathing-method-${method.name}'),
        onTap: onTap,
        semanticLabel: '$name, $rhythm',
        borderRadius: BorderRadius.circular(24),
        decoration: cozyCardDecoration(
          context,
        ).copyWith(color: selected ? tint.surface : null),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? tint.ink : colors.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rhythm,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: selected
                            ? colors.cozy.bodyOnTint
                            : colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
