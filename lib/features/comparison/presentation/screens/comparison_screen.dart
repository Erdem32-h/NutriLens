import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/constants/product_categories.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../../core/widgets/premium_blur_gate.dart';
import '../../../product/domain/entities/product_entity.dart';
import '../../../../core/constants/app_links.dart';
import '../../../../core/services/share_service.dart';
import '../../../share/domain/share_caption.dart';
import '../../../share/presentation/widgets/comparison_share_card.dart';
import '../../../profile/presentation/providers/health_filters_provider.dart';
import '../../../profile/presentation/providers/personal_priorities_provider.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../profile/presentation/widgets/personal_fit_section.dart';
import '../../domain/product_comparison.dart';
import '../providers/comparison_provider.dart';
import '../widgets/product_picker_sheet.dart';

const int _kMaxCompareProducts = 4;

class ComparisonScreen extends ConsumerStatefulWidget {
  final String barcodeA;
  final String barcodeB;

  const ComparisonScreen({
    super.key,
    required this.barcodeA,
    required this.barcodeB,
  });

  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen> {
  late List<String> _barcodes;

  @override
  void initState() {
    super.initState();
    _barcodes = [widget.barcodeA, widget.barcodeB];
  }

  Future<void> _addProduct() async {
    if (_barcodes.length >= _kMaxCompareProducts) return;
    if (!ref.read(isPremiumProvider)) {
      context.push('/paywall');
      return;
    }
    final picked = await ProductPickerSheet.show(
      context,
      excludeBarcodes: _barcodes.toSet(),
    );
    if (picked == null || !mounted || _barcodes.contains(picked)) return;
    setState(() => _barcodes = [..._barcodes, picked]);
  }

  void _removeProduct(int index) {
    if (_barcodes.length <= 2 || index < 0 || index >= _barcodes.length) return;
    setState(() {
      _barcodes = [
        for (var i = 0; i < _barcodes.length; i++)
          if (i != index) _barcodes[i],
      ];
    });
  }

  PersonalFit _fitOf(WidgetRef ref, ProductEntity p) {
    final filters = ref.watch(healthFiltersProvider);
    return PersonalFitCalculator.evaluate(
      per100g: p.nutriments,
      priorities: ref.watch(personalPrioritiesProvider),
      ingredientsText: p.ingredientsText,
      additivesTags: p.additivesTags,
      isBeverage: ProductCategories.beverages.contains(p.category),
      activeAllergens: filters.allergens,
      activeDiets: filters.diets,
      activeOils: filters.oils,
      activeChemicals: filters.chemicals,
      thresholds: ref.watch(personalThresholdsProvider),
    );
  }

  /// Why a product got "✕", one conflict per line; null when there is none.
  String? _conflictNote(AppLocalizations l10n, PersonalFit fit) {
    if (fit.level != FitLevel.notSuitable) return null;
    return fit.reasons
        .map((r) => fitConflictText(l10n, r.filterNameKey ?? ''))
        .join('\n');
  }

  BetterSide _hpWinner(int? a, int? b) {
    if (a == null || b == null || a == b) return BetterSide.none;
    return a > b ? BetterSide.a : BetterSide.b;
  }

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    ({ProductEntity a, ProductEntity b}) pair,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final imageA = pair.a.imageUrl != null
          ? NetworkImage(pair.a.imageUrl!)
          : null;
      final imageB = pair.b.imageUrl != null
          ? NetworkImage(pair.b.imageUrl!)
          : null;
      // Preload network images so the off-screen capture paints them.
      if (imageA != null) await precacheImage(imageA, context);
      if (context.mounted && imageB != null) {
        await precacheImage(imageB, context);
      }
      if (!context.mounted) return;

      final hpA = pair.a.calculatedHpScore?.round();
      final hpB = pair.b.calculatedHpScore?.round();
      final better = _hpWinner(hpA, hpB);
      final nameA = pair.a.productName ?? pair.a.barcode;
      final nameB = pair.b.productName ?? pair.b.barcode;
      final winnerName = switch (better) {
        BetterSide.a => nameA,
        BetterSide.b => nameB,
        BetterSide.none => null,
      };

      final card = ComparisonShareCard(
        imageA: imageA,
        imageB: imageB,
        nameA: nameA,
        nameB: nameB,
        hpA: hpA,
        hpB: hpB,
        better: better,
        healthierLabel: l10n.shareHealthier,
        footer: l10n.shareCompared,
      );
      final caption = ShareCaption.forComparison(
        nameA: nameA,
        nameB: nameB,
        healthierName: winnerName,
        healthierLabel: l10n.shareHealthier,
        comparedLabel: l10n.shareCompared,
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
                'nutrilens_compare_${pair.a.barcode}_${pair.b.barcode}.png',
            caption: caption,
          );
      ref.read(analyticsServiceProvider).track(FunnelEvents.comparisonShared);
    } catch (e) {
      if (context.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isTwoProduct = _barcodes.length == 2;
    final pairAsync = isTwoProduct
        ? ref.watch(
            comparisonProvider((
              barcodeA: _barcodes[0],
              barcodeB: _barcodes[1],
            )),
          )
        : null;
    final multiAsync = !isTwoProduct
        ? ref.watch(multiComparisonProvider(_barcodes.join(',')))
        : null;

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        title: Text(l10n.compare),
        backgroundColor: Colors.transparent,
        actions: [
          if (_barcodes.length < _kMaxCompareProducts)
            IconButton(
              key: const Key('compare_add_product_btn'),
              tooltip: l10n.comparePickSecond,
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: _addProduct,
            ),
          if (pairAsync?.asData?.value != null)
            IconButton(
              tooltip: l10n.share,
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => _share(context, ref, pairAsync!.asData!.value),
            ),
        ],
      ),
      body: isTwoProduct
          ? pairAsync!.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: context.colors.primary),
              ),
              error: (e, s) {
                debugPrint('[Comparison] load error: $e');
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.compareLoadError,
                      style: TextStyle(color: context.colors.textMuted),
                    ),
                  ),
                );
              },
              data: (pair) {
                final rows = comparisonMetrics(pair.a, pair.b);
                final fitA = _fitOf(ref, pair.a);
                final fitB = _fitOf(ref, pair.b);
                final fitRow = personalFitRow(fitA, fitB);
                return CustomScrollView(
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _CompareHeaderDelegate(a: pair.a, b: pair.b),
                    ),
                    // Personal fit sits outside the premium gate: an allergen or
                    // diet conflict is safety information and is never paywalled.
                    if (fitRow != null)
                      SliverToBoxAdapter(
                        child: _ComparisonRowTile(
                          row: fitRow,
                          noteA: _conflictNote(l10n, fitA),
                          noteB: _conflictNote(l10n, fitB),
                        ),
                      ),
                    // Boxed (not a SliverList) so the whole metric breakdown can
                    // sit under a single PremiumBlurGate — the header above (photo,
                    // name, HP gauge) stays free as the teaser, the row-by-row
                    // comparison is the premium feature.
                    SliverToBoxAdapter(
                      child: PremiumBlurGate(
                        feature: 'comparison',
                        child: Column(
                          children: [
                            for (final row in rows)
                              _ComparisonRowTile(row: row),
                          ],
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                );
              },
            )
          : multiAsync!.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: context.colors.primary),
              ),
              error: (e, s) {
                debugPrint('[Comparison] multi load error: $e');
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.compareLoadError,
                      style: TextStyle(color: context.colors.textMuted),
                    ),
                  ),
                );
              },
              data: (products) {
                final rows = multiComparisonMetrics(products);
                final fits = [for (final p in products) _fitOf(ref, p)];
                final fitRow = multiPersonalFitRow(fits);
                final notes = [for (final f in fits) _conflictNote(l10n, f)];
                return CustomScrollView(
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _MultiCompareHeaderDelegate(
                        products: products,
                        onRemove: _removeProduct,
                      ),
                    ),
                    if (fitRow != null)
                      SliverToBoxAdapter(
                        child: _MultiComparisonRowTile(
                          row: fitRow,
                          notes: notes,
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: PremiumBlurGate(
                        feature: 'comparison',
                        child: Column(
                          children: [
                            for (final row in rows)
                              _MultiComparisonRowTile(row: row),
                          ],
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                );
              },
            ),
    );
  }
}

// ── Sticky two-product header ────────────────────────────────────────────────

class _CompareHeaderDelegate extends SliverPersistentHeaderDelegate {
  final ProductEntity a;
  final ProductEntity b;

  _CompareHeaderDelegate({required this.a, required this.b});

  static const double _height = 184;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    return Container(
      height: _height,
      color: colors.background,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Expanded(child: _HeaderCard(product: a)),
          const SizedBox(width: 12),
          Expanded(child: _HeaderCard(product: b)),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _CompareHeaderDelegate oldDelegate) {
    return oldDelegate.a.barcode != a.barcode ||
        oldDelegate.b.barcode != b.barcode;
  }
}

class _HeaderCard extends StatelessWidget {
  final ProductEntity product;

  const _HeaderCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gauge = ScoreConstants.hpToGauge(product.calculatedHpScore);
    final gaugeColor = colors.gaugeColor(gauge);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: cozyCardDecoration(
        context,
      ).copyWith(borderRadius: BorderRadius.circular(20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: product.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: product.imageUrl!,
                    height: 56,
                    width: 56,
                    fit: BoxFit.cover,
                    memCacheWidth: 168,
                    memCacheHeight: 168,
                    errorWidget: (ctx, e, s) => _imgPlaceholder(colors),
                  )
                : _imgPlaceholder(colors),
          ),
          const SizedBox(height: 6),
          Text(
            product.productName ?? product.barcode,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
              height: 1.2,
            ),
          ),
          if (product.brands != null && product.brands!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              product.brands!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: colors.textMuted),
            ),
          ],
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: gaugeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              product.calculatedHpScore == null
                  ? '—'
                  : '${ScoreConstants.displayHp(product.calculatedHpScore!)}/100',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: gaugeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imgPlaceholder(AppColorsExtension colors) {
    return Container(
      height: 56,
      width: 56,
      decoration: BoxDecoration(
        color: colors.surfaceCard2,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(Icons.image_outlined, size: 24, color: colors.textMuted),
    );
  }
}

// ── One metric row ───────────────────────────────────────────────────────────

class _ComparisonRowTile extends StatelessWidget {
  final ComparisonRow row;

  /// Optional explanation under each product's value.
  final String? noteA;
  final String? noteB;

  const _ComparisonRowTile({required this.row, this.noteA, this.noteB});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final unit = _unit(row.metric);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _valueCell(
                  context,
                  display: row.displayA,
                  unit: unit,
                  isBetter: row.betterSide == BetterSide.a,
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  _label(context, row.metric),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.textMuted,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: _valueCell(
                  context,
                  display: row.displayB,
                  unit: unit,
                  isBetter: row.betterSide == BetterSide.b,
                ),
              ),
            ],
          ),
          if (noteA != null || noteB != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _note(colors, noteA)),
                  const Spacer(flex: 4),
                  Expanded(flex: 3, child: _note(colors, noteB)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _note(AppColorsExtension colors, String? note) {
    if (note == null) return const SizedBox.shrink();
    return Text(
      note,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: colors.error,
      ),
    );
  }

  Widget _valueCell(
    BuildContext context, {
    required String display,
    required String unit,
    required bool isBetter,
  }) {
    final colors = context.colors;
    // Gauge 1 == best == green; reuse the theme's green for "better".
    final betterColor = colors.gaugeColor(1);
    final text = display == '—' ? display : '$display$unit';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isBetter
            ? betterColor.withValues(alpha: 0.12)
            : colors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isBetter) ...[
            Icon(Icons.check_circle, size: 14, color: betterColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isBetter ? FontWeight.w800 : FontWeight.w600,
                color: isBetter ? betterColor : colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _label(BuildContext c, ComparisonMetric m) {
    final l10n = c.l10n;
    return switch (m) {
      ComparisonMetric.hpScore => l10n.hpScoreLabel,
      ComparisonMetric.energy => l10n.energyValue,
      ComparisonMetric.fat => l10n.fatLabel,
      ComparisonMetric.saturatedFat => l10n.saturatedFatLabel,
      ComparisonMetric.sugar => l10n.sugarLabel,
      ComparisonMetric.salt => l10n.saltLabel,
      ComparisonMetric.protein => l10n.proteinLabel,
      ComparisonMetric.fiber => l10n.fiberLabel,
      ComparisonMetric.additives => l10n.additives,
      ComparisonMetric.nutriScore => l10n.nutriScoreLabel,
      ComparisonMetric.personalFit => l10n.personalFitTitle,
    };
  }

  String _unit(ComparisonMetric m) {
    return switch (m) {
      ComparisonMetric.energy => ' kcal',
      ComparisonMetric.fat ||
      ComparisonMetric.saturatedFat ||
      ComparisonMetric.sugar ||
      ComparisonMetric.salt ||
      ComparisonMetric.protein ||
      ComparisonMetric.fiber => ' g',
      _ => '',
    };
  }
}

// ── Multi-product (3..4) sticky header & metric rows ─────────────────────────

class _MultiCompareHeaderDelegate extends SliverPersistentHeaderDelegate {
  final List<ProductEntity> products;
  final ValueChanged<int> onRemove;

  _MultiCompareHeaderDelegate({required this.products, required this.onRemove});

  static const double _height = 176;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    return Container(
      height: _height,
      color: colors.background,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        children: [
          for (var i = 0; i < products.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: _HeaderCard(product: products[i])),
                  if (i >= 2)
                    Positioned(
                      top: 2,
                      right: 2,
                      child: InkWell(
                        key: Key('compare_remove_$i'),
                        onTap: () => onRemove(i),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: colors.surfaceCard2,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MultiCompareHeaderDelegate oldDelegate) {
    if (oldDelegate.products.length != products.length) return true;
    for (var i = 0; i < products.length; i++) {
      if (oldDelegate.products[i].barcode != products[i].barcode) return true;
    }
    return false;
  }
}

class _MultiComparisonRowTile extends StatelessWidget {
  final MultiComparisonRow row;
  final List<String?>? notes;

  const _MultiComparisonRowTile({required this.row, this.notes});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final betterColor = colors.gaugeColor(1);
    final unit = _multiUnit(row.metric);
    final hasNotes = notes != null && notes!.any((n) => n != null);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _multiLabel(context, row.metric),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: colors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (var i = 0; i < row.displays.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: row.winnerIndices.contains(i)
                          ? betterColor.withValues(alpha: 0.12)
                          : colors.surfaceCard,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (row.winnerIndices.contains(i)) ...[
                          Icon(
                            Icons.check_circle,
                            size: 12,
                            color: betterColor,
                          ),
                          const SizedBox(width: 2),
                        ],
                        Flexible(
                          child: Text(
                            row.displays[i] == '—'
                                ? '—'
                                : '${row.displays[i]}$unit',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: row.winnerIndices.contains(i)
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: row.winnerIndices.contains(i)
                                  ? betterColor
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (hasNotes)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < notes!.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: notes![i] == null
                          ? const SizedBox.shrink()
                          : Text(
                              notes![i]!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: colors.error,
                              ),
                            ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _multiLabel(BuildContext c, ComparisonMetric m) {
    final l10n = c.l10n;
    return switch (m) {
      ComparisonMetric.hpScore => l10n.hpScoreLabel,
      ComparisonMetric.energy => l10n.energyValue,
      ComparisonMetric.fat => l10n.fatLabel,
      ComparisonMetric.saturatedFat => l10n.saturatedFatLabel,
      ComparisonMetric.sugar => l10n.sugarLabel,
      ComparisonMetric.salt => l10n.saltLabel,
      ComparisonMetric.protein => l10n.proteinLabel,
      ComparisonMetric.fiber => l10n.fiberLabel,
      ComparisonMetric.additives => l10n.additives,
      ComparisonMetric.nutriScore => l10n.nutriScoreLabel,
      ComparisonMetric.personalFit => l10n.personalFitTitle,
    };
  }

  String _multiUnit(ComparisonMetric m) {
    return switch (m) {
      ComparisonMetric.energy => ' kcal',
      ComparisonMetric.fat ||
      ComparisonMetric.saturatedFat ||
      ComparisonMetric.sugar ||
      ComparisonMetric.salt ||
      ComparisonMetric.protein ||
      ComparisonMetric.fiber => ' g',
      _ => '',
    };
  }
}
