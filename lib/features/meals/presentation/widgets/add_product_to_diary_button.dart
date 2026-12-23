import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../product/domain/entities/product_entity.dart';
import '../../domain/services/meal_quick_add.dart';
import '../meal_actions.dart';

/// Puts a scanned product into the diary, in the amount that was eaten.
class AddProductToDiaryButton extends StatelessWidget {
  final ProductEntity product;

  const AddProductToDiaryButton({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        // Above the shell's ad banner and nav bar.
        useRootNavigator: true,
        backgroundColor: context.colors.surfaceCard,
        showDragHandle: true,
        builder: (_) => _AmountSheet(product: product),
      ),
      icon: const Icon(Icons.restaurant_rounded, size: 18),
      label: Text(context.l10n.productAddToDiary),
    );
  }
}

class _AmountSheet extends ConsumerStatefulWidget {
  final ProductEntity product;

  const _AmountSheet({required this.product});

  @override
  ConsumerState<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends ConsumerState<_AmountSheet> {
  static const _presets = [30, 50, 100, 200];
  static const _max = 2000;

  final _controller = TextEditingController(text: '100');
  bool _saving = false;

  /// Null while the field holds something nobody could have eaten.
  int? get _amount {
    final value = int.tryParse(_controller.text);
    return value != null && value >= 1 && value <= _max ? value : null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(int amount) async {
    if (_saving) return;
    setState(() => _saving = true);
    final saved = await logQuickMeal(
      context: context,
      ref: ref,
      source: 'barcode',
      build: (id, userId, now) => mealFromProduct(
        widget.product,
        amount: amount,
        id: id,
        userId: userId,
        now: now,
      ),
    );
    if (!mounted) return;
    if (saved) {
      // Still "saving" while the page closes, so another tap adds nothing.
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final amount = _amount;
    final kcalPer100 = widget.product.nutriments.energyKcal ?? 0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.portionQuestion,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.productAmountField,
                errorText: amount == null ? l10n.productAmountInvalid : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final preset in _presets)
                  ChoiceChip(
                    checkmarkColor: colors.textPrimary,
                    label: Text('$preset'),
                    selected: amount == preset,
                    onSelected: (_) =>
                        setState(() => _controller.text = '$preset'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              amount == null
                  ? '– kcal'
                  : '${(kcalPer100 * amount / 100).round()} kcal',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: amount == null || _saving ? null : () => _save(amount),
              child: Text(l10n.productAddToDiary),
            ),
          ],
        ),
      ),
    );
  }
}
