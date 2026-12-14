import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/session/guest_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../counterfeit/data/services/past_scan_counterfeit_checker.dart';
import '../../../counterfeit/presentation/providers/counterfeit_provider.dart';
import '../../data/datasources/scan_history_local_datasource.dart';
import '../providers/history_provider.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../config/router/route_names.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final historyAsync = ref.watch(scanHistoryProvider);
    final counterfeitAlerts =
        ref.watch(pastScanCounterfeitAlertsProvider).asData?.value ?? const [];

    return Scaffold(
      backgroundColor: context.colors.background,
      // The header is part of the page rather than an AppBar so it can carry
      // a subtitle and the colour wash; it sits above the async switch so
      // the screen keeps its identity while the list is still loading.
      body: Column(
        children: [
          CozyHeader(title: l10n.scanHistory, subtitle: l10n.historySubtitle),
          if (counterfeitAlerts.isNotEmpty)
            _PastScanCounterfeitBanner(match: counterfeitAlerts.first),
          Expanded(
            child: historyAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: context.colors.primary),
              ),
              error: (error, _) => Center(
                child: Text(
                  l10n.historyLoadError,
                  style: TextStyle(color: context.colors.textMuted),
                ),
              ),
              data: (history) {
                if (history.isEmpty) {
                  return _buildEmpty(context, ref, l10n);
                }
                return _buildList(context, history);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, WidgetRef ref, dynamic l10n) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: cozyCircleDecoration(context),
            child: Icon(
              Icons.history_rounded,
              size: 44,
              color: context.colors.textMuted,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.noHistoryYet,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.productsWillAppearHere,
            style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          // This screen had no route to the camera at all: it told the user
          // products would show up here and left them to work out how.
          // Opens the scanner in barcode mode — that is what fills this list.
          AppButton(
            label: l10n.noHistoryScanCta,
            icon: Icons.qr_code_scanner_rounded,
            expand: false,
            onPressed: () {
              ref.read(pendingScannerModeProvider.notifier).state = 0;
              context.goNamed(RouteNames.scanner);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<ScanHistoryWithProduct> history,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      itemCount: history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = history[index];
        return _HistoryTile(item: item);
      },
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  static final _dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'tr');

  final ScanHistoryWithProduct item;

  const _HistoryTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAiFood = item.barcode.startsWith('ai_');
    final displayName = item.productName ?? item.barcode;
    final subtitle = isAiFood
        ? context.l10n.aiEstimate
        : (item.brands ?? item.barcode);
    final effectiveScore = item.effectiveHpScore;

    return AppTapCard(
      onLongPress: () => _showContextMenu(context, ref),
      onTap: () => context.push('/product/${item.barcode}'),
      semanticLabel: item.productName,
      borderRadius: BorderRadius.circular(24),
      decoration: cozyCardDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Product image or placeholder
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: context.colors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: isAiFood
                  ? Icon(
                      Icons.smart_toy_rounded,
                      color: context.colors.primary,
                      size: 28,
                    )
                  : item.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 160,
                        memCacheHeight: 160,
                        errorWidget: (_, _, _) => Icon(
                          Icons.inventory_2_outlined,
                          color: context.colors.textMuted,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.inventory_2_outlined,
                      color: context.colors.textMuted,
                    ),
            ),
            const SizedBox(width: 12),

            // Product info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _dateFormat.format(item.scannedAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: context.colors.textMuted.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),

            // HP Score badge (0-100)
            if (effectiveScore != null) ...[
              const SizedBox(width: 8),
              Builder(
                builder: (context) {
                  final gauge = ScoreConstants.hpToGauge(effectiveScore);
                  final color = context.colors.gaugeColor(gauge);
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${ScoreConstants.displayHp(effectiveScore)}/100',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  );
                },
              ),
            ],

            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: context.colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: context.colors.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Delete
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: context.colors.error,
                ),
                title: Text(
                  l10n.delete,
                  style: TextStyle(color: context.colors.error),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _handleDelete(context, ref);
                },
              ),

              // Add to Favorites
              ListTile(
                leading: const Icon(
                  Icons.favorite_rounded,
                  color: Color(0xFFE91E63),
                ),
                title: Text(l10n.addToFavorites),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _handleAddToFavorites(context, ref);
                },
              ),

              // Edit
              ListTile(
                leading: Icon(
                  Icons.edit_rounded,
                  color: context.colors.primary,
                ),
                title: Text(l10n.edit),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _handleEdit(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleDelete(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    deleteScanFromHistory(ref, item.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.deletedFromHistory),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleAddToFavorites(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = context.l10n;

    // Check if already in favorites
    final isFav = await ref.read(isFavoriteProvider(item.barcode).future);
    if (!context.mounted) return;

    if (isFav) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.alreadyInFavorites),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (!await ref.requireAuthOr(context, feature: l10n.featureFavorites)) {
      return;
    }
    if (!context.mounted) return;

    final success = await addToFavorites(ref, barcode: item.barcode);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? l10n.addedToFavorites : l10n.saveFailed),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleEdit(BuildContext context) {
    context.push('/product/${item.barcode}/edit');
  }
}

class _PastScanCounterfeitBanner extends ConsumerWidget {
  final PastScanCounterfeitMatch match;

  const _PastScanCounterfeitBanner({required this.match});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final productLabel = match.productName ?? match.counterfeit.productName;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: cozyCardDecoration(
          context,
        ).copyWith(color: colors.error.withValues(alpha: 0.12)),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.error),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: () => context.push('/product/${match.barcode}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.pastScanCounterfeitTitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: colors.error,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.pastScanCounterfeitBody(
                        productLabel,
                        match.counterfeit.brandName,
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 18, color: colors.textMuted),
              onPressed: () async {
                await ref
                    .read(pastScanCounterfeitCheckerProvider)
                    ?.dismiss(match.alertKey);
                ref.invalidate(pastScanCounterfeitAlertsProvider);
              },
            ),
          ],
        ),
      ),
    );
  }
}
