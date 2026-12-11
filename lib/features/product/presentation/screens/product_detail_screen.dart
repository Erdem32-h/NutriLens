import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/content_analysis_service.dart';
import '../../../../core/session/guest_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../counterfeit/presentation/widgets/counterfeit_warning_banner.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../comparison/presentation/widgets/product_picker_sheet.dart';
import '../../../profile/presentation/providers/health_filters_provider.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/entities/product_entity.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/constants/app_links.dart';
import '../../../../core/services/share_service.dart';
import '../../../share/domain/share_caption.dart';
import '../../../share/presentation/widgets/product_share_card.dart';
import '../providers/product_provider.dart';
import '../../../profile/presentation/widgets/personal_fit_section.dart';
import '../widgets/alternative_placeholder.dart';
import '../widgets/bento_nutrition_grid.dart';
import '../widgets/compare_hint_strip.dart';
import '../widgets/content_analysis_section.dart';
import '../widgets/editorial_header.dart';
import '../widgets/editorial_nutrient_table.dart';
import '../widgets/pill_tab_bar.dart';
import '../widgets/product_bento_summary.dart';
import '../widgets/report_product_button.dart';
import '../widgets/dietary_suitability_section.dart';
import '../widgets/score_breakdown_card.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/premium_blur_gate.dart';
import '../../../nutrient_guide/presentation/widgets/nutrient_guide_entry_tile.dart';
import '../widgets/digital_link_card.dart';
import '../../../../core/utils/gs1_digital_link.dart';

/// Categories rated with the FSA drink thresholds in the personal fit card.
const _beverageCategories = {'gazli_icecek', 'meyve_suyu', 'su'};

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String barcode;

  /// Set when the product was opened from a GS1 Digital Link QR.
  final Gs1DigitalLink? digitalLink;

  const ProductDetailScreen({
    super.key,
    required this.barcode,
    this.digitalLink,
  });

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _selectedTab = 0;
  bool _hasRedirected = false;
  bool _historyAdded = false;

  /// [reason] separates the three ways a scan fails to become a product
  /// page: the lookup chain threw, it found nothing, or it found a record too
  /// thin to render. All three dump the user into a data-entry form instead
  /// of the result they scanned for, and all three are invisible in
  /// `scan_history` — which only ever gets a row on the success path.
  void _redirectToEdit({required String reason}) {
    if (_hasRedirected) return;
    _hasRedirected = true;
    ref
        .read(analyticsServiceProvider)
        .track(FunnelEvents.scanLookupFailed, props: {'reason': reason});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.pushReplacement('/product/${widget.barcode}/edit');
    });
  }

  /// Pick a second product (favorites + history) and open the side-by-side
  /// comparison screen against the current product.
  Future<void> _startCompare(ProductEntity product) async {
    final picked = await ProductPickerSheet.show(
      context,
      excludeBarcode: product.barcode,
    );
    if (picked == null || !mounted) return;
    context.push('/compare', extra: {'a': product.barcode, 'b': picked});
  }

  Future<void> _shareProduct(ProductEntity product) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      ImageProvider? image;
      if (product.imageUrl != null) {
        image = NetworkImage(product.imageUrl!);
        // Off-screen capture can't wait on a network fetch — preload first.
        await precacheImage(image, context);
      }
      if (!mounted) return;

      final hp = product.calculatedHpScore;
      final n = product.nutriments;
      final chips = <String>[
        if (n.sugars != null) '${l10n.sugarLabel}: ${n.sugars!.round()}g',
        '${l10n.additives}: ${product.additivesTags.length}',
        if (product.novaGroup != null) 'NOVA ${product.novaGroup}',
      ];
      final name = product.productName ?? product.barcode;

      final card = ProductShareCard(
        image: image,
        name: name,
        brand: product.brands ?? '',
        hpScore: hp?.round(),
        chips: chips.take(3).toList(),
        footer: l10n.shareScannedWith,
      );
      final caption = ShareCaption.forProduct(
        name: name,
        hpScoreText: hp == null
            ? null
            : '${l10n.hpScoreLabel} ${hp.round()}/100',
        scannedLabel: l10n.shareScannedWith,
        storeUrl: AppLinks.shareStoreUrl,
      );

      await ref
          .read(shareServiceProvider)
          .captureAndShare(
            context: context,
            card: card,
            logicalSize: const Size(360, 360),
            pixelRatio: 3.0,
            fileName: 'nutrilens_${product.barcode}.png',
            caption: caption,
          );
      ref.read(analyticsServiceProvider).track(FunnelEvents.productShared);
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productByBarcodeProvider(widget.barcode));
    final isFavoriteAsync = ref.watch(isFavoriteProvider(widget.barcode));
    final isBlacklistedAsync = ref.watch(isBlacklistedProvider(widget.barcode));
    final l10n = context.l10n;

    final productLoaded = productAsync.hasValue && productAsync.value != null;

    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.productDetail),
        backgroundColor: Colors.transparent,
        actions: productLoaded
            ? [
                _CircleActionChip(
                  tooltip: l10n.share,
                  icon: Icons.ios_share_rounded,
                  onPressed: () => _shareProduct(productAsync.value!),
                ),
                const SizedBox(width: 6),
                // Favorite toggle
                isFavoriteAsync.when(
                  loading: () => const SizedBox(
                    width: 40,
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  error: (e, s) => const SizedBox.shrink(),
                  data: (isFav) => _CircleActionChip(
                    tooltip: isFav
                        ? l10n.removeFromFavorites
                        : l10n.addToFavorites,
                    icon: isFav ? Icons.favorite : Icons.favorite_border,
                    iconColor: isFav ? Colors.redAccent : null,
                    onPressed: () async {
                      if (!await ref.requireAuthOr(
                        context,
                        feature: l10n.featureFavorites,
                      )) {
                        return;
                      }
                      if (!context.mounted) return;
                      final messenger = ScaffoldMessenger.of(context);
                      if (isFav) {
                        await removeFavoriteByBarcode(
                          ref,
                          barcode: widget.barcode,
                        );
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(l10n.removedFromFavorites)),
                          );
                        }
                      } else {
                        await addToFavorites(ref, barcode: widget.barcode);
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(l10n.addedToFavorites)),
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: 6),
                // Overflow menu: Blacklist + Report
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: SizedBox(
                    width: 38,
                    height: 38,
                    child: Material(
                      color: colors.cozy.floating,
                      shape: const CircleBorder(),
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).showMenuTooltip,
                        icon: Icon(
                          Icons.more_horiz_rounded,
                          color: colors.textPrimary,
                          size: 19,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        onSelected: (value) async {
                          if (value == 'blacklist') {
                            final isBlocked = isBlacklistedAsync.value ?? false;
                            if (!await ref.requireAuthOr(
                              context,
                              feature: l10n.featureBlacklist,
                            )) {
                              return;
                            }
                            if (isBlocked) {
                              await removeBlacklistByBarcode(
                                ref,
                                barcode: widget.barcode,
                              );
                            } else {
                              await addToBlacklist(
                                ref,
                                barcode: widget.barcode,
                              );
                            }
                          } else if (value == 'report') {
                            await ReportProductButton.runReportFlow(
                              context: context,
                              canProceed: () => ref.requireAuthOr(
                                context,
                                feature: l10n.reportProduct,
                              ),
                              onReport: () {
                                final userId = ref
                                    .read(supabaseClientProvider)
                                    .auth
                                    .currentUser
                                    ?.id;
                                if (userId == null) {
                                  throw StateError(
                                    'report without a signed-in user',
                                  );
                                }
                                return ref
                                    .read(communityProductSourceProvider)
                                    .reportByBarcode(
                                      barcode: widget.barcode,
                                      userId: userId,
                                    );
                              },
                            );
                          }
                        },
                        itemBuilder: (ctx) {
                          final isBlocked = isBlacklistedAsync.value ?? false;
                          return [
                            PopupMenuItem<String>(
                              value: 'blacklist',
                              child: Row(
                                children: [
                                  Icon(
                                    isBlocked
                                        ? Icons.block
                                        : Icons.block_outlined,
                                    size: 20,
                                    color: isBlocked
                                        ? Colors.orange
                                        : colors.textPrimary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    isBlocked
                                        ? l10n.removeFromBlacklist
                                        : l10n.addToBlacklist,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'report',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.flag_outlined,
                                    size: 20,
                                    color: colors.textPrimary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(l10n.reportProduct),
                                ],
                              ),
                            ),
                          ];
                        },
                      ),
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: productAsync.when(
        loading: () {
          debugPrint('[ProductDetail] barcode=${widget.barcode} → loading');
          return _buildShimmer(context);
        },
        error: (error, stack) {
          debugPrint(
            '[ProductDetail] barcode=${widget.barcode} → ERROR: $error',
          );
          debugPrint('[ProductDetail] stack: $stack');
          // On error, redirect to edit screen so user can enter data manually
          _redirectToEdit(reason: 'lookup_error');
          return _buildShimmer(context);
        },
        data: (product) {
          // If the provider is loading new data (refreshing/refresh after save),
          // show shimmer and don't redirect yet.
          if (productAsync.isLoading) {
            debugPrint(
              '[ProductDetail] barcode=${widget.barcode} → isLoading (refreshing)',
            );
            return _buildShimmer(context);
          }

          // Product not found anywhere -> redirect to edit (creation mode)
          if (product == null) {
            debugPrint(
              '[ProductDetail] barcode=${widget.barcode} → null, redirect to edit',
            );
            _redirectToEdit(reason: 'not_found');
            return _buildShimmer(context);
          }

          debugPrint(
            '[ProductDetail] barcode=${widget.barcode} → found: '
            'name=${product.productName}, brands=${product.brands}, '
            'ingredients=${product.ingredientsText != null}, '
            'energyKcal=${product.nutriments.energyKcal}, '
            'hasEssentialData=${product.hasEssentialData}',
          );

          // Product missing essential data -> redirect to edit to fill gaps
          if (!product.hasEssentialData) {
            debugPrint(
              '[ProductDetail] → missing essential data, redirect to edit',
            );
            _redirectToEdit(reason: 'incomplete_data');
            return _buildShimmer(context);
          }

          // Product found with complete data -> add to history and show
          if (!_historyAdded) {
            _historyAdded = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              addScanToHistory(
                ref,
                barcode: product.barcode,
                hpScore: product.calculatedHpScore,
              );
              // Shares the _historyAdded guard so it fires exactly once per
              // visit, and sits alongside the history write so the funnel's
              // definition of "viewed" matches what the history table records.
              ref
                  .read(analyticsServiceProvider)
                  .track(
                    FunnelEvents.productViewed,
                    props: {
                      'has_score': product.calculatedHpScore != null,
                      'has_image': product.imageUrl != null,
                    },
                  );
            });
          }

          debugPrint('[ProductDetail] → rendering product detail');
          return _buildProductDetail(product);
        },
      ),
    );
  }

  Widget _buildProductDetail(ProductEntity product) {
    final colors = context.colors;
    final gaugeLevel = ScoreConstants.hpToGauge(product.calculatedHpScore);
    final washColor = switch (gaugeLevel) {
      1 || 2 => colors.cozy.mint.surface,
      3 => colors.cozy.peach.surface,
      _ => colors.cozy.rose.surface,
    };

    return SingleChildScrollView(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [washColor, washColor.withValues(alpha: 0)],
            stops: const [0.0, 0.28],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            EditorialHeader(
              product: product,
              isCommunity: product.isCommunity,
              onEditPressed: () {
                context.push('/product/${widget.barcode}/edit');
              },
            ),
            // Tarım Bakanlığı counterfeit warning (highest priority)
            CounterfeitWarningBanner(
              barcode: widget.barcode,
              brand: product.brands,
            ),
            if (widget.digitalLink != null)
              DigitalLinkCard(link: widget.digitalLink!),
            _buildBlacklistedBanner(),
            _buildFilterWarningBanner(product),
            PillTabBar(
              selectedIndex: _selectedTab,
              onTabChanged: (i) => setState(() => _selectedTab = i),
            ),
            const CompareHintStrip(),
            const SizedBox(height: 16),
            if (_selectedTab == 0) ..._buildHealthTab(product),
            if (_selectedTab == 1) ..._buildNutritionTab(product),
            if (_selectedTab == 2) ..._buildAlternativeTab(product),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  /// Shows a banner when this product is in the user's blacklist.
  Widget _buildBlacklistedBanner() {
    final isBlacklistedAsync = ref.watch(isBlacklistedProvider(widget.barcode));

    return isBlacklistedAsync.maybeWhen(
      data: (isBlocked) {
        if (!isBlocked) return const SizedBox.shrink();
        final l10n = context.l10n;
        final colors = context.colors;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.block, color: Colors.orange, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.blacklistedWarning,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  /// Shows a prominent banner when the product triggers the user's personal
  /// health filters (allergens, diets, oils, chemicals).
  Widget _buildFilterWarningBanner(ProductEntity product) {
    final filters = ref.watch(healthFiltersProvider);
    final hasAnyFilter =
        filters.allergens.isNotEmpty ||
        filters.diets.isNotEmpty ||
        filters.oils.isNotEmpty ||
        filters.chemicals.isNotEmpty;

    if (!hasAnyFilter) return const SizedBox.shrink();

    final warnings = ContentAnalysisService.analyzeIngredients(
      product: product,
      activeAllergens: filters.allergens,
      activeDiets: filters.diets,
      activeOils: filters.oils,
      activeChemicals: filters.chemicals,
    );

    // Only show personal filter warnings (containsFilteredItem), not general ones
    final filterWarnings = warnings
        .where((w) => w.messageKey == 'containsFilteredItem')
        .toList();

    if (filterWarnings.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.error.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.error, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.personalFilterWarning,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.error,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    filterWarnings
                        .map((w) => _resolveFilterName(l10n, w))
                        .join(', '),
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.error.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _resolveFilterName(dynamic l10n, ContentWarning warning) {
    if (warning.placeholderKey == null) return '';
    return switch (warning.placeholderKey) {
      'filterGluten' => l10n.filterGluten,
      'filterLactose' => l10n.filterLactose,
      'filterPeanut' => l10n.filterPeanut,
      'filterSoy' => l10n.filterSoy,
      'filterEgg' => l10n.filterEgg,
      'filterFish' => l10n.filterFish,
      'filterVegan' => l10n.filterVegan,
      'filterVegetarian' => l10n.filterVegetarian,
      'filterHalal' => l10n.filterHalal,
      'filterPalmOil' => l10n.filterPalmOil,
      'filterTransFat' => l10n.filterTransFat,
      'filterCanola' => l10n.filterCanola,
      'filterMsg' => l10n.filterMsg,
      'filterAspartame' => l10n.filterAspartame,
      'filterHfcs' => l10n.filterHfcs,
      'filterNitrite' => l10n.filterNitrite,
      'filterColorant' => l10n.filterColorant,
      _ => warning.placeholderKey!,
    };
  }

  List<Widget> _buildHealthTab(ProductEntity product) {
    return [
      PersonalFitSection(
        per100g: product.nutriments,
        ingredientsText: product.ingredientsText,
        additivesTags: product.additivesTags,
        isBeverage: _beverageCategories.contains(product.category),
      ),
      const SizedBox(height: 8),
      ProductBentoSummary(product: product),
      const SizedBox(height: 12),
      ScoreBreakdownCard(product: product),
      const SizedBox(height: 8),
      DietarySuitabilitySection(product: product),
      const SizedBox(height: 8),
      ContentAnalysisSection(product: product),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${context.l10n.barcode}: ${product.barcode}',
            style: TextStyle(fontSize: 12, color: context.colors.textMuted),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildNutritionTab(ProductEntity product) {
    return [
      if (product.ingredientsText != null &&
          product.ingredientsText!.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.ingredientsTextLabel,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.ingredientsText!,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: context.colors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
      BentoNutritionGrid(
        nutriments: product.nutriments,
        dailyCalories: ref.watch(dailyCalorieTargetProvider),
      ),
      const SizedBox(height: 16),
      PremiumBlurGate(
        feature: 'nutrient_detail',
        child: EditorialNutrientTable(
          nutriments: product.nutriments,
          personalDailyCalories: ref.watch(personalDailyCaloriesProvider),
        ),
      ),
      // Outside the premium gate on purpose: the guide is free for everyone.
      const SizedBox(height: 8),
      const NutrientGuideEntryTile(),
    ];
  }

  List<Widget> _buildAlternativeTab(ProductEntity product) {
    final hpScore = product.calculatedHpScore ?? 0.0;
    final altAsync = ref.watch(
      alternativesProvider((
        barcode: product.barcode,
        hpScore: hpScore,
        category: product.category,
      )),
    );

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.compare_arrows_rounded, size: 18),
            label: Text(context.l10n.compare),
            onPressed: () => _startCompare(product),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        child: Text(
          context.l10n.compareCaption,
          style: TextStyle(fontSize: 12.5, color: context.colors.textMuted),
        ),
      ),
      // "Did you know?" tip card — always visible
      const AlternativePlaceholder(),
      // Actual alternatives from local cache
      altAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, s) => const SizedBox.shrink(),
        data: (alts) {
          if (alts.isEmpty) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text(
                context.l10n.noHealthierAlternative,
                style: TextStyle(fontSize: 13, color: context.colors.textMuted),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text(
                  context.l10n.alternatives,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(right: 24),
                    itemCount: alts.length,
                    separatorBuilder: (context, i) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => _AlternativeCard(product: alts[i]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ];
  }

  Widget _buildShimmer(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: context.colors.surfaceCard,
      highlightColor: context.colors.surfaceCard2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero image placeholder
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: context.colors.surfaceCard,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            const SizedBox(height: 16),
            Container(height: 20, color: context.colors.surfaceCard),
            const SizedBox(height: 8),
            Container(
              height: 14,
              width: 120,
              color: context.colors.surfaceCard,
            ),
            const SizedBox(height: 24),
            // Tab bar placeholder
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: context.colors.surfaceCard,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < 3; i++) ...[
              Container(
                height: 80,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: context.colors.surfaceCard,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small card showing an alternative product in the horizontal list.
class _AlternativeCard extends StatelessWidget {
  final ProductEntity product;

  const _AlternativeCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gauge = ScoreConstants.hpToGauge(product.calculatedHpScore);
    final gaugeColor = colors.gaugeColor(gauge);

    return AppTapCard(
      onTap: () => context.push('/product/${product.barcode}'),
      semanticLabel: product.productName,
      borderRadius: BorderRadius.circular(20),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        width: 130,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: product.imageUrl != null
                    ? Image.network(
                        product.imageUrl!,
                        height: 72,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, e, s) => _placeholder(colors),
                      )
                    : _placeholder(colors),
              ),
              const SizedBox(height: 8),
              // HP gauge badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: gaugeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  product.calculatedHpScore == null
                      ? '—'
                      : '${ScoreConstants.displayHp(product.calculatedHpScore!)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: gaugeColor,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // Product name
              Text(
                product.productName ?? product.barcode,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(AppColorsExtension colors) {
    return Container(
      height: 72,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceCard2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.image_outlined, size: 28, color: colors.textMuted),
    );
  }
}

class _CircleActionChip extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onPressed;

  const _CircleActionChip({
    required this.tooltip,
    required this.icon,
    this.iconColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.cozy.floating,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: iconColor ?? colors.textPrimary),
          ),
        ),
      ),
    );
  }
}
