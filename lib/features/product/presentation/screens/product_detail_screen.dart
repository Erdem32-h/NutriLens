import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../../core/session/guest_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../counterfeit/presentation/widgets/counterfeit_warning_banner.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../meals/presentation/widgets/add_product_to_diary_button.dart';
import '../../../comparison/presentation/widgets/product_picker_sheet.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/entities/product_entity.dart';
import '../../../../core/constants/product_categories.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/constants/app_links.dart';
import '../../../../core/services/alternative_ranker.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/services/share_service.dart';
import '../../../profile/presentation/screens/personal_priorities_screen.dart';
import '../../../share/domain/share_caption.dart';
import '../../../share/presentation/widgets/product_share_card.dart';
import '../providers/product_provider.dart';
import '../providers/product_snapshot_provider.dart';
import '../../../profile/presentation/widgets/family_fit_banner.dart';
import '../../../profile/presentation/widgets/personal_fit_section.dart';
import '../widgets/ingredient_change_banner.dart';
import '../widgets/missing_info_card.dart';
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
  /// page: the lookup chain threw, it found nothing, or it found a record with
  /// nothing in it to show. All three dump the user into a data-entry form instead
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

  /// Only an account can save the form, so guests hear that before they fill
  /// it in.
  Future<void> _completeInfo() async {
    if (!await ref.requireAuthOr(
      context,
      feature: context.l10n.featureProductInfo,
    )) {
      return;
    }
    if (!mounted) return;
    context.push('/product/${widget.barcode}/edit');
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
        if (product.additivesKnown)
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
                        await ref
                            .read(productSnapshotDatasourceProvider)
                            .delete(widget.barcode);
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(l10n.removedFromFavorites)),
                          );
                        }
                      } else {
                        await addToFavorites(ref, barcode: widget.barcode);
                        final loaded = productAsync.asData?.value;
                        if (loaded != null) {
                          await ref
                              .read(productSnapshotDatasourceProvider)
                              .saveFromProduct(loaded);
                        }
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

          // Nothing to show at all -> redirect to edit. A record with gaps is
          // shown as it is, with a note about what is missing.
          if (!product.hasDisplayableData) {
            debugPrint(
              '[ProductDetail] → nothing to display, redirect to edit',
            );
            _redirectToEdit(reason: 'incomplete_data');
            return _buildShimmer(context);
          }

          // Product found -> add to history and show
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
                      'is_complete': product.hasEssentialData,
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
              productName: product.productName,
            ),
            if (widget.digitalLink != null)
              DigitalLinkCard(link: widget.digitalLink!),
            _buildBlacklistedBanner(),
            MissingInfoCard(product: product, onComplete: _completeInfo),
            // Unknown calories would enter the diary as 0 kcal.
            if (product.nutriments.energyKcal != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: AddProductToDiaryButton(product: product),
                ),
              ),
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

  List<Widget> _buildHealthTab(ProductEntity product) {
    return [
      // Both say "suitable" when they find no conflict, which means nothing
      // without an ingredient list to look for allergens in.
      if (product.hasIngredients) ...[
        PersonalFitSection(
          surface: PersonalFitSurface.product,
          per100g: product.nutriments,
          ingredientsText: product.ingredientsText,
          additivesTags: product.additivesTags,
          isBeverage: ProductCategories.beverages.contains(product.category),
        ),
        FamilyFitBanner(product: product),
      ],
      IngredientChangeBanner(product: product),
      const SizedBox(height: 8),
      ProductBentoSummary(product: product),
      const SizedBox(height: 12),
      ScoreBreakdownCard(product: product),
      const SizedBox(height: 8),
      if (product.hasIngredients) ...[
        DietarySuitabilitySection(product: product),
        const SizedBox(height: 8),
      ],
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
    // Without a score nothing can be called healthier than this product.
    final hpScore = product.calculatedHpScore;
    final altAsync = hpScore == null
        ? null
        : ref.watch(
            alternativesProvider((
              barcode: product.barcode,
              hpScore: hpScore,
              category: product.category,
            )),
          );

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                label: Text(context.l10n.compare),
                onPressed: () => _startCompare(product),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('product_add_to_shopping_btn'),
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                label: Text(
                  context.l10n.addToShoppingList,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: () async {
                  await ref
                      .read(shoppingListDatasourceProvider)
                      .addProduct(product);
                  ref
                      .read(analyticsServiceProvider)
                      .track(
                        FunnelEvents.shoppingItemAdded,
                        props: {'source': 'barcode'},
                      );
                  if (!mounted) return;
                  final l10n = context.l10n;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.shoppingAddedToList),
                      action: SnackBarAction(
                        label: l10n.shoppingViewList,
                        onPressed: () =>
                            context.pushNamed(RouteNames.shoppingList),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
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
      ?altAsync?.when(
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
                  height: 184,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(right: 24),
                    itemCount: alts.length,
                    separatorBuilder: (context, i) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => _AlternativeCard(
                      ranked: alts[i],
                      onTap: () {
                        ref
                            .read(analyticsServiceProvider)
                            .track(
                              FunnelEvents.alternativeTapped,
                              props: {
                                'has_fit': alts[i].fit.score != null,
                                'surface': 'product',
                              },
                            );
                        context.push('/product/${alts[i].product.barcode}');
                      },
                    ),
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

/// Small card showing a personally ranked alternative product in the
/// horizontal list.
class _AlternativeCard extends StatelessWidget {
  final RankedAlternative ranked;
  final VoidCallback onTap;

  const _AlternativeCard({required this.ranked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final product = ranked.product;
    final fit = ranked.fit;
    final highlight = ranked.highlightReason;
    final colors = context.colors;
    final gauge = ScoreConstants.hpToGauge(product.calculatedHpScore);
    final gaugeColor = colors.gaugeColor(gauge);
    final fitColor = fit.level == FitLevel.good
        ? colors.success
        : colors.warning;

    return AppTapCard(
      onTap: onTap,
      semanticLabel: product.productName,
      borderRadius: BorderRadius.circular(20),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SizedBox(
        width: 140,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: product.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: product.imageUrl!,
                        height: 72,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        memCacheWidth: 420,
                        errorWidget: (ctx, e, s) => _placeholder(colors),
                      )
                    : _placeholder(colors),
              ),
              const SizedBox(height: 8),
              // HP gauge badge + optional personal fit pill
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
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
                  if (fit.score != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: fitColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            fit.level == FitLevel.good
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded,
                            size: 11,
                            color: fitColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${fit.score}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: fitColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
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
              if (highlight?.criterion != null) ...[
                const SizedBox(height: 3),
                Text(
                  priorityTexts(context.l10n, highlight!.criterion!).$1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: colors.success,
                  ),
                ),
              ],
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
