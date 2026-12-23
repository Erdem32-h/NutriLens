import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/services/ai_failure_kind.dart';
import '../../../../core/services/anthropic_ai_service.dart';
import '../../../../core/services/gemini_ai_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../product/domain/entities/nutriments_entity.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../scanner/presentation/widgets/meal_save_bar.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../../domain/services/meal_defaults.dart';
import '../../domain/services/meal_quick_add.dart';
import '../meal_actions.dart';
import '../meal_display.dart';

/// Sent with every typed meal. Without a note the server's prompt picks one
/// default portion on its own and may drop the amounts the user wrote. Part
/// of a Turkish model prompt, never shown to the user, so not localized.
const _amountsNote =
    'İçerikte yazılan miktarların tamamı yendi, toplamlarını hesapla. '
    'Miktarı yazılmayan yiyecekler için tek kişilik normal porsiyon kullan.';

/// Logs a meal from a few words instead of a photo.
class MealTextScreen extends ConsumerStatefulWidget {
  const MealTextScreen({super.key});

  @override
  ConsumerState<MealTextScreen> createState() => _MealTextScreenState();
}

class _MealTextScreenState extends ConsumerState<MealTextScreen> {
  final _controller = TextEditingController();
  late MealType _type = mealDefaultsFor(DateTime.now()).type;

  ({RecalcResult result, double? hpScore})? _estimate;
  String? _error;
  bool _calculating = false;
  bool _saving = false;

  bool get _canCalculate => !_calculating && _controller.text.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// An estimate only belongs to the text it was made from.
  void _onTextChanged(String _) => setState(() {
    _estimate = null;
    _error = null;
  });

  Future<void> _calculate() async {
    if (!_canCalculate) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _calculating = true;
      _estimate = null;
      _error = null;
    });
    final l10n = context.l10n;
    final text = _controller.text.trim();
    // Read before the first await: the user may leave while this runs.
    final ai = ref.read(geminiAiServiceProvider);
    final deviceId = ref.read(deviceIdServiceProvider);
    final calculator = ref.read(hpScoreCalculatorProvider);

    ({RecalcResult result, double? hpScore})? estimate;
    String? error;
    try {
      final result = await ai.recalculateMeal(
        ingredientsText: text,
        portionNote: _amountsNote,
        deviceHash: await deviceId.deviceHash(),
      );
      // Zero calories alone is fine (tea, water); zero grams means the text
      // held no food.
      if (result == null || result.portionGrams <= 0) {
        error = l10n.mealTextEmptyResult;
      } else {
        final score = await calculator.calculateMeal(
          portionNutriments: result.nutriments,
          portionGrams: result.portionGrams,
          ingredientsText: text,
        );
        estimate = (result: result, hpScore: score.hpScore);
      }
    } on GeminiServiceException catch (e) {
      debugPrint('[MealText] estimate failed: $e');
      error = AiFailureKind.of(e).message(l10n);
    } catch (e) {
      debugPrint('[MealText] estimate failed: $e');
      error = l10n.recalcFailedNutrition;
    }
    if (!mounted) return;
    setState(() {
      _calculating = false;
      _estimate = estimate;
      _error = error;
    });
  }

  Future<void> _save() async {
    final estimate = _estimate;
    if (estimate == null || _saving) return;
    setState(() => _saving = true);
    final saved = await logQuickMeal(
      context: context,
      ref: ref,
      source: 'text',
      build: (id, userId, now) => mealFromText(
        _controller.text,
        type: _type,
        nutriments: estimate.result.nutriments,
        portionGrams: estimate.result.portionGrams,
        hpScore: estimate.hpScore,
        id: id,
        userId: userId,
        now: now,
      ),
    );
    if (!mounted) return;
    if (saved) {
      // Still "saving" while the page closes, so another tap adds nothing.
      await Navigator.of(context).maybePop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final estimate = _estimate;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.mealTextTitle),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            // Read-only while calculating, so the estimate that comes back
            // always belongs to the text on screen.
            readOnly: _calculating || _saving,
            minLines: 2,
            maxLines: 5,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            onChanged: _onTextChanged,
            decoration: InputDecoration(
              hintText: l10n.mealTextHint,
              helperText: l10n.mealTextHelp,
              helperMaxLines: 2,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.mealTypeQuestion,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final type in MealType.values)
                ChoiceChip(
                  checkmarkColor: colors.textPrimary,
                  label: Text(mealTypeLabel(l10n, type)),
                  selected: _type == type,
                  onSelected: (_) => setState(() => _type = type),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _canCalculate ? _calculate : null,
            icon: _calculating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.calculate_outlined, size: 20),
            label: Text(l10n.mealTextCalculate),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: colors.error)),
          ],
          if (estimate != null) ...[
            const SizedBox(height: 20),
            _EstimateCard(
              nutriments: estimate.result.nutriments,
              portionGrams: estimate.result.portionGrams,
              hpScore: estimate.hpScore,
            ),
          ],
        ],
      ),
      bottomNavigationBar: estimate == null
          ? null
          : MealSaveBar(
              onSave: _save,
              saving: _saving,
              label: l10n.saveToMeals,
            ),
    );
  }
}

class _EstimateCard extends StatelessWidget {
  final NutrimentsEntity nutriments;
  final int portionGrams;
  final double? hpScore;

  const _EstimateCard({
    required this.nutriments,
    required this.portionGrams,
    required this.hpScore,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    String grams(double? value) => value == null ? '–' : '${value.round()} g';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cozyCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${(nutriments.energyKcal ?? 0).round()} kcal',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              '~$portionGrams g',
              if (hpScore != null)
                '${l10n.scoreLabel} ${ScoreConstants.displayHp(hpScore!)}/100',
            ].join(' · '),
            style: TextStyle(fontSize: 13, color: colors.textSecondary),
          ),
          const SizedBox(height: 12),
          for (final (label, value) in [
            (l10n.proteinLabel, nutriments.proteins),
            (l10n.carbohydrateLabel, nutriments.carbohydrates),
            (l10n.fatLabel, nutriments.fat),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: TextStyle(color: colors.textSecondary)),
                  Text(
                    grams(value),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            l10n.mealTextEstimateNote,
            style: TextStyle(fontSize: 12, color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
