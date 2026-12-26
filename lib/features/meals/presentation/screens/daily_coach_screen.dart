import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/gemini_ai_service.dart'
    show AiConsentDeclinedException;
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../profile/presentation/providers/personal_priorities_provider.dart';
import '../../domain/weekly_nutrition_summary.dart';
import '../providers/meal_provider.dart';

class _CoachMessage {
  final bool fromUser;
  final String text;

  const _CoachMessage({required this.fromUser, required this.text});
}

/// Daily Nutrition Coach screen (P1 — Daily Coach).
///
/// Grounded strictly in the user's recorded NutriLens meals over the last
/// 7 days — never a generic chatbot. Premium-gated on send.
class DailyCoachScreen extends ConsumerStatefulWidget {
  const DailyCoachScreen({super.key});

  @override
  ConsumerState<DailyCoachScreen> createState() => _DailyCoachScreenState();
}

class _DailyCoachScreenState extends ConsumerState<DailyCoachScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final List<_CoachMessage> _messages = [];
  bool _loading = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  String _buildMealContextJson() {
    final meals = ref.read(mealsProvider).asData?.value ?? const [];
    final priorities = ref.read(personalPrioritiesProvider);
    final now = DateTime.now();
    final summary = WeeklyNutritionSummary.compute(
      meals,
      now: now,
      priorities: priorities,
    );
    final cutoff = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 6));
    final recent = meals
        .where((m) => !m.capturedAt.isBefore(cutoff))
        .take(20)
        .map(
          (m) => {
            'date': m.capturedAt.toIso8601String().substring(0, 10),
            'name': m.mealName,
            'kcal': m.calories.round(),
            'protein_g': m.nutriments.proteins?.round() ?? 0,
            'fiber_g': m.nutriments.fiber?.round() ?? 0,
            'sugar_g': m.nutriments.sugars?.round() ?? 0,
          },
        )
        .toList();

    return jsonEncode({
      'logged_days': summary?.loggedDays ?? 0,
      'is_sparse': summary?.isSparse ?? true,
      'priorities': priorities.map((c) => c.name).toList(),
      'avg_daily_kcal': summary?.avgDailyCalories.round() ?? 0,
      'avg_daily_protein_g': summary?.avgDailyProtein.round() ?? 0,
      'avg_daily_fiber_g': summary?.avgDailyFiber.round() ?? 0,
      'avg_daily_sugar_g': summary?.avgDailySugar.round() ?? 0,
      'recent_meals': recent,
    });
  }

  Future<void> _send(String raw) async {
    final question = raw.trim();
    if (question.isEmpty || _loading) return;
    if (!ref.read(isPremiumProvider)) {
      GoRouter.maybeOf(context)?.push('/paywall');
      return;
    }

    _inputCtrl.clear();
    setState(() {
      _messages.add(_CoachMessage(fromUser: true, text: question));
      _loading = true;
    });

    try {
      final lang = Localizations.localeOf(context).languageCode;
      final deviceHash = await ref.read(deviceIdServiceProvider).deviceHash();
      final reply = await ref
          .read(geminiAiServiceProvider)
          .askDailyCoach(
            question: question,
            mealContextJson: _buildMealContextJson(),
            languageCode: lang,
            deviceHash: deviceHash,
          );
      if (!mounted) return;
      setState(() {
        _messages.add(
          _CoachMessage(
            fromUser: false,
            text: reply ?? context.l10n.dailyCoachError,
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _CoachMessage(
            fromUser: false,
            text: e is AiConsentDeclinedException
                ? context.l10n.aiConsentRequired
                : context.l10n.dailyCoachError,
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final starters = [
      l10n.dailyCoachQToday,
      l10n.dailyCoachQFiber,
      l10n.dailyCoachQSugar,
      l10n.dailyCoachQProtein,
    ];

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.dailyCoachTitle),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      Text(
                        l10n.dailyCoachSubtitle,
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (final q in starters) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: colors.surfaceCard,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _send(q),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 16,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        q,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == _messages.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      final m = _messages[i];
                      return Align(
                        alignment: m.fromUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: const BoxConstraints(maxWidth: 300),
                          decoration: BoxDecoration(
                            color: m.fromUser
                                ? colors.primary
                                : colors.surfaceCard,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            m.text,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: m.fromUser
                                  ? Colors.white
                                  : colors.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('daily_coach_input'),
                      controller: _inputCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: l10n.dailyCoachInputHint,
                        filled: true,
                        fillColor: colors.surfaceCard,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      key: const Key('daily_coach_send_btn'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _send(_inputCtrl.text),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(Icons.send_rounded, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
