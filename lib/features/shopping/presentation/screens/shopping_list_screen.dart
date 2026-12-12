import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/drift/app_database.dart';
import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/services/alternative_ranker.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../profile/presentation/screens/personal_priorities_screen.dart';
import '../../domain/shopping_category_matcher.dart';
import '../../domain/shopping_list_summary.dart';
import '../providers/shopping_list_provider.dart';

/// Smart Shopping List screen (Faz C — Akıllı Alışveriş v1).
///
/// Users can add free-text items ("süt", "ekmek") or scanned products from
/// Product Detail. Free-text items that match a canonical category offer the
/// top 3 personally ranked community products with one-tap swap.
class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  final TextEditingController _controller = TextEditingController();
  final Set<String> _expandedIds = {};

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submitFreeText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    final category = ShoppingCategoryMatcher.match(text);
    final activeList = ref.read(activeShoppingListProvider);
    final id = await ref
        .read(shoppingListDatasourceProvider)
        .addFreeText(text, category: category);
    await ref.read(shoppingItemListMapProvider.notifier).assign(id, activeList);
    ref
        .read(analyticsServiceProvider)
        .track(FunnelEvents.shoppingItemAdded, props: {'source': 'text'});
    if (category != null && mounted) {
      setState(() => _expandedIds.add(id));
    }
  }

  Future<void> _createNewList() async {
    if (!ref.read(isPremiumProvider)) {
      GoRouter.maybeOf(context)?.push('/paywall');
      return;
    }
    final name = await showDialog<String?>(
      context: context,
      builder: (_) => const _TextInputDialog(),
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(shoppingListsProvider.notifier).addList(name.trim());
    ref.read(activeShoppingListProvider.notifier).select(name.trim());
  }

  Future<void> _editWeeklyBudget(double? current) async {
    final locale = Localizations.localeOf(context).toString();
    final fmt = NumberFormat('#0.##', locale);
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => _PriceEditDialog(
        initialText: current != null ? fmt.format(current) : '',
        titleOverride: context.l10n.shoppingSetBudget,
        hintOverride: context.l10n.shoppingBudgetHint,
      ),
    );
    if (result == null) return;
    final parsed = double.tryParse(result.trim().replaceAll(',', '.'));
    await ref.read(weeklyBudgetProvider.notifier).setBudget(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final itemsAsync = ref.watch(shoppingListItemsProvider);
    final summaryAsync = ref.watch(shoppingListSummaryProvider);
    final lists = ref.watch(shoppingListsProvider);
    final activeList = ref.watch(activeShoppingListProvider);
    final weeklyBudget = ref.watch(weeklyBudgetProvider);
    final items = itemsAsync.asData?.value ?? const [];
    final hasChecked = items.any((e) => e.checked);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.shoppingList),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            key: const Key('shopping_budget_btn'),
            tooltip: l10n.shoppingSetBudget,
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => _editWeeklyBudget(weeklyBudget),
          ),
          if (hasChecked)
            TextButton(
              onPressed: () =>
                  ref.read(shoppingListDatasourceProvider).clearChecked(),
              child: Text(
                l10n.shoppingClearChecked,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Multi-list selector bar (Free: 1 list, Premium: unlimited lists)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final name in lists) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        name == kDefaultShoppingList
                            ? l10n.shoppingDefaultList
                            : name,
                      ),
                      selected: name == activeList,
                      onSelected: (_) => ref
                          .read(activeShoppingListProvider.notifier)
                          .select(name),
                    ),
                  ),
                ],
                ActionChip(
                  key: const Key('shopping_new_list_chip'),
                  avatar: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l10n.shoppingNewList),
                  onPressed: _createNewList,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Quick-add input bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('shopping_add_input'),
                    controller: _controller,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submitFreeText(),
                    decoration: InputDecoration(
                      hintText: l10n.shoppingAddHint,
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
                    key: const Key('shopping_add_btn'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: _submitFreeText,
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(Icons.add_rounded, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Summary card (unsuitable warning FIRST, then average HP Score + budget)
          if (summaryAsync.asData?.value case final summary?
              when summary.totalCount > 0 || weeklyBudget != null)
            _SummaryBanner(
              summary: summary,
              weeklyBudget: weeklyBudget,
              onEditBudget: () => _editWeeklyBudget(weeklyBudget),
            ),

          // List content
          Expanded(
            child: itemsAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: colors.primary),
              ),
              error: (e, _) => Center(
                child: Text('$e', style: TextStyle(color: colors.textMuted)),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shopping_basket_outlined,
                            size: 56,
                            color: colors.textMuted.withValues(alpha: 0.45),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.shoppingEmptyTitle,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.shoppingEmptySubtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: colors.textMuted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final item = rows[i];
                    final isExpanded = _expandedIds.contains(item.id);
                    return _ShoppingItemCard(
                      item: item,
                      expanded: isExpanded,
                      onPicked: () =>
                          setState(() => _expandedIds.remove(item.id)),
                      onToggleExpand: item.category != null
                          ? () => setState(() {
                              if (isExpanded) {
                                _expandedIds.remove(item.id);
                              } else {
                                _expandedIds.add(item.id);
                              }
                            })
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  final ShoppingListSummary summary;
  final double? weeklyBudget;
  final VoidCallback onEditBudget;

  const _SummaryBanner({
    required this.summary,
    this.weeklyBudget,
    required this.onEditBudget,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final fmt = NumberFormat(
      '#0.##',
      Localizations.localeOf(context).toString(),
    );
    final spent = summary.totalPriceTry ?? 0;
    final ratio = (weeklyBudget != null && weeklyBudget! > 0)
        ? (spent / weeklyBudget!).clamp(0.0, 1.0)
        : null;
    final barColor = (weeklyBudget != null && spent > weeklyBudget!)
        ? colors.error
        : (ratio != null && ratio >= 0.8)
        ? colors.warning
        : colors.success;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: [
          if (summary.unsuitableCount > 0) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: colors.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.shoppingUnsuitableWarning(summary.unsuitableCount),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (summary.averageHpScore != null ||
              summary.totalPriceTry != null ||
              weeklyBudget != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: cozyCardDecoration(
                context,
              ).copyWith(borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  if (summary.averageHpScore != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.shoppingAvgHpScore,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                        _HpPill(score: summary.averageHpScore!),
                      ],
                    ),
                  if (summary.averageHpScore != null &&
                      (summary.totalPriceTry != null || weeklyBudget != null))
                    const SizedBox(height: 6),
                  if (weeklyBudget != null) ...[
                    GestureDetector(
                      onTap: onEditBudget,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.shoppingWeeklyBudget,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            '₺${fmt.format(spent)} / ₺${fmt.format(weeklyBudget!)}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: spent > weeklyBudget!
                                  ? colors.error
                                  : colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio ?? 0,
                        minHeight: 6,
                        backgroundColor: colors.surfaceCard2,
                        valueColor: AlwaysStoppedAnimation(barColor),
                      ),
                    ),
                  ] else if (summary.totalPriceTry != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.shoppingTotalCost,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '₺${fmt.format(summary.totalPriceTry!)}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ShoppingItemCard extends ConsumerWidget {
  final ShoppingListItemRow item;
  final bool expanded;
  final VoidCallback? onToggleExpand;
  final VoidCallback onPicked;

  const _ShoppingItemCard({
    required this.item,
    required this.expanded,
    required this.onPicked,
    this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final ds = ref.read(shoppingListDatasourceProvider);
    final budgets = ref.watch(shoppingListBudgetsProvider).asData?.value;
    final budget = budgets?[item.id];
    final locale = Localizations.localeOf(context).toString();
    final priceFmt = NumberFormat('#0.##', locale);

    Future<void> editPrice() async {
      final result = await showDialog<String?>(
        context: context,
        builder: (_) => _PriceEditDialog(
          initialText: item.priceTry != null
              ? priceFmt.format(item.priceTry!)
              : '',
        ),
      );
      if (result == null) return;
      final parsed = double.tryParse(result.trim().replaceAll(',', '.'));
      await ds.updatePrice(item.id, parsed);
    }

    return Container(
      decoration: cozyCardDecoration(
        context,
      ).copyWith(borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
            child: Row(
              children: [
                Checkbox(
                  value: item.checked,
                  activeColor: colors.primary,
                  onChanged: (v) => ds.toggleChecked(item.id, v ?? false),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (item.barcode != null) {
                        context.push('/product/${item.barcode}');
                      } else {
                        onToggleExpand?.call();
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.freeText,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: item.checked
                                ? colors.textMuted
                                : colors.textPrimary,
                            decoration: item.checked
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (item.category != null &&
                            item.barcode == null &&
                            !expanded)
                          Text(
                            l10n.shoppingBestForYou,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: colors.primary,
                            ),
                          ),
                        if (budget != null &&
                            (budget.costPer10gProtein != null ||
                                budget.costPer10gFiber != null))
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              [
                                if (budget.costPer10gProtein != null)
                                  l10n.shoppingCostPer10gProtein(
                                    priceFmt.format(budget.costPer10gProtein!),
                                  ),
                                if (budget.costPer10gFiber != null)
                                  l10n.shoppingCostPer10gFiber(
                                    priceFmt.format(budget.costPer10gFiber!),
                                  ),
                              ].join(' · '),
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  key: Key('shopping_price_btn_${item.id}'),
                  onTap: editPrice,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceCard2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.priceTry != null
                          ? '₺${priceFmt.format(item.priceTry!)}'
                          : '+ ₺',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: item.priceTry != null
                            ? colors.textPrimary
                            : colors.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                if (item.hpScore != null) ...[
                  _HpPill(score: item.hpScore!),
                  const SizedBox(width: 4),
                ],
                if (onToggleExpand != null)
                  IconButton(
                    icon: Icon(
                      expanded
                          ? Icons.expand_less_rounded
                          : Icons.auto_awesome_rounded,
                      size: 20,
                      color: colors.primary,
                    ),
                    onPressed: onToggleExpand,
                  ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: colors.textMuted,
                  ),
                  onPressed: () => ds.delete(item.id),
                ),
              ],
            ),
          ),
          if (expanded && item.category != null)
            _CategorySuggestionsStrip(
              itemId: item.id,
              category: item.category!,
              onPicked: onPicked,
            ),
        ],
      ),
    );
  }
}

class _CategorySuggestionsStrip extends ConsumerWidget {
  final String itemId;
  final String category;
  final VoidCallback onPicked;

  const _CategorySuggestionsStrip({
    required this.itemId,
    required this.category,
    required this.onPicked,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recsAsync = ref.watch(categoryRecommendationsProvider(category));
    final colors = context.colors;
    final l10n = context.l10n;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: recsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: LinearProgressIndicator(),
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (recs) {
          if (recs.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(height: 12),
              Text(
                l10n.shoppingBestForYou,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              for (final r in recs) ...[
                _SuggestionRow(
                  ranked: r,
                  onOpen: () {
                    ref
                        .read(analyticsServiceProvider)
                        .track(
                          FunnelEvents.alternativeTapped,
                          props: {
                            'has_fit': r.fit.score != null,
                            'surface': 'shopping',
                          },
                        );
                    context.push('/product/${r.product.barcode}');
                  },
                  onPick: () async {
                    await ref
                        .read(shoppingListDatasourceProvider)
                        .bindToProduct(itemId, r.product);
                    ref
                        .read(analyticsServiceProvider)
                        .track(
                          FunnelEvents.alternativeSwapped,
                          props: {'category': category},
                        );
                    onPicked();
                  },
                ),
                const SizedBox(height: 6),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  final RankedAlternative ranked;
  final VoidCallback onOpen;
  final VoidCallback onPick;

  const _SuggestionRow({
    required this.ranked,
    required this.onOpen,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final p = ranked.product;
    final fit = ranked.fit;
    final highlight = ranked.highlightReason;
    final colors = context.colors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onOpen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.productName ?? p.barcode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (p.calculatedHpScore != null) ...[
                        _HpPill(score: p.calculatedHpScore!),
                        const SizedBox(width: 6),
                      ],
                      if (fit.score != null) ...[
                        Text(
                          '${fit.score}/100',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: fit.level == FitLevel.good
                                ? colors.success
                                : colors.warning,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (highlight?.criterion != null)
                        Flexible(
                          child: Text(
                            priorityTexts(l10n, highlight!.criterion!).$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onPick,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: colors.primary.withValues(alpha: 0.12),
              foregroundColor: colors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              l10n.shoppingSelectItem,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceEditDialog extends StatefulWidget {
  final String initialText;
  final String? titleOverride;
  final String? hintOverride;

  const _PriceEditDialog({
    required this.initialText,
    this.titleOverride,
    this.hintOverride,
  });

  @override
  State<_PriceEditDialog> createState() => _PriceEditDialogState();
}

class _PriceEditDialogState extends State<_PriceEditDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.titleOverride ?? l10n.shoppingSetPrice),
      content: TextField(
        key: const Key('shopping_price_input'),
        controller: _ctrl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          hintText: widget.hintOverride ?? l10n.shoppingPriceHint,
        ),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          key: const Key('shopping_price_save_btn'),
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: Text(l10n.saveChanges),
        ),
      ],
    );
  }
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog();

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.shoppingNewList),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: l10n.shoppingNewListHint),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: Text(l10n.saveChanges),
        ),
      ],
    );
  }
}

class _HpPill extends StatelessWidget {
  final double score;

  const _HpPill({required this.score});

  @override
  Widget build(BuildContext context) {
    final gauge = ScoreConstants.hpToGauge(score);
    final color = context.colors.gaugeColor(gauge);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        '${ScoreConstants.displayHp(score)}',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
