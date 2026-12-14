import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../history/data/datasources/scan_history_local_datasource.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../core/widgets/cozy_tile.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _selectMode = false;
  final Set<String> _selected = {};

  void _toggleSelectMode() {
    setState(() {
      _selectMode = !_selectMode;
      if (!_selectMode) _selected.clear();
    });
  }

  void _onToggleSelection(String barcode) {
    setState(() {
      if (_selected.contains(barcode)) {
        _selected.remove(barcode);
      } else if (_selected.length < 2) {
        _selected.add(barcode);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.compareMaxTwo)));
      }
    });
  }

  void _goCompare() {
    if (_selected.length != 2) return;
    final list = _selected.toList();
    final a = list[0];
    final b = list[1];
    setState(() {
      _selectMode = false;
      _selected.clear();
    });
    context.push('/compare', extra: {'a': a, 'b': b});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          CozyHeader(
            title: l10n.favorites,
            subtitle: l10n.favoritesSubtitle,
            action: CozyHeaderAction(
              icon: _selectMode ? Icons.close : Icons.compare_arrows_rounded,
              tooltip: l10n.compare,
              onPressed: _toggleSelectMode,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Material(
              color: colors.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                key: const Key('favorites_shopping_list_entry'),
                borderRadius: BorderRadius.circular(18),
                onTap: () => context.pushNamed(RouteNames.shoppingList),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.shopping_basket_rounded,
                          size: 20,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.shoppingList,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              l10n.shoppingListSubtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: colors.primary,
            unselectedLabelColor: colors.textMuted,
            indicatorColor: colors.primary,
            // The default 1px full-width divider under a TabBar is the one
            // hard rule left on the screen; the tab labels already separate
            // themselves from the list below by spacing alone.
            dividerColor: Colors.transparent,
            tabs: [
              Tab(text: l10n.favorites),
              Tab(text: l10n.blacklist),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _FavoritesTab(
                  selectMode: _selectMode,
                  selected: _selected,
                  onToggle: _onToggleSelection,
                ),
                _BlacklistTab(),
              ],
            ),
          ),
          if (_selectMode)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.compare_arrows_rounded),
                    label: Text('${l10n.compare} (${_selected.length}/2)'),
                    onPressed: _selected.length == 2 ? _goCompare : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Favorites Tab ─────────────────────────────────────────────────────────────

class _FavoritesTab extends ConsumerWidget {
  final bool selectMode;
  final Set<String> selected;
  final void Function(String barcode) onToggle;

  const _FavoritesTab({
    required this.selectMode,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final favoritesAsync = ref.watch(favoritesProvider);

    return favoritesAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: context.colors.primary),
      ),
      error: (e, s) => Center(
        child: Text(
          l10n.favoritesLoadError,
          style: TextStyle(color: context.colors.textMuted),
        ),
      ),
      data: (favorites) {
        if (favorites.isEmpty) return _buildEmpty(context, l10n);
        return _buildList(context, favorites);
      },
    );
  }

  Widget _buildEmpty(BuildContext context, dynamic l10n) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: cozyCircleDecoration(context),
            child: Icon(
              Icons.favorite_rounded,
              size: 44,
              color: context.colors.textMuted,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.noFavoritesYet,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.addFavoritesHint,
            style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<ScanHistoryWithProduct> favorites,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      itemCount: favorites.length,
      separatorBuilder: (ctx, i) => const SizedBox(height: 12),
      itemBuilder: (ctx, index) => _FavoriteTile(
        item: favorites[index],
        selectMode: selectMode,
        isSelected: selected.contains(favorites[index].barcode),
        onToggleSelect: onToggle,
      ),
    );
  }
}

// ── Blacklist Tab ─────────────────────────────────────────────────────────────

class _BlacklistTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final blacklistAsync = ref.watch(blacklistProvider);

    return blacklistAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(color: context.colors.primary),
      ),
      error: (e, s) => Center(
        child: Text(
          l10n.noBlacklist,
          style: TextStyle(color: context.colors.textMuted),
        ),
      ),
      data: (items) {
        if (items.isEmpty) return _buildEmpty(context, l10n);
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          itemCount: items.length,
          separatorBuilder: (ctx, i) => const SizedBox(height: 12),
          itemBuilder: (ctx, index) => _BlacklistTile(item: items[index]),
        );
      },
    );
  }

  Widget _buildEmpty(BuildContext context, dynamic l10n) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: cozyCircleDecoration(context),
            child: Icon(Icons.block, size: 44, color: context.colors.textMuted),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.noBlacklist,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Favorite Tile ─────────────────────────────────────────────────────────────

class _FavoriteTile extends ConsumerWidget {
  static final _dateFormat = DateFormat('dd MMM yyyy', 'tr');

  final ScanHistoryWithProduct item;
  final bool selectMode;
  final bool isSelected;
  final void Function(String barcode) onToggleSelect;

  const _FavoriteTile({
    required this.item,
    this.selectMode = false,
    this.isSelected = false,
    required this.onToggleSelect,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAiFood = item.barcode.startsWith('ai_');
    final displayName = item.productName ?? item.barcode;
    final subtitle = isAiFood
        ? context.l10n.aiEstimate
        : (item.brands ?? item.barcode);
    final effectiveScore = item.effectiveHpScore;

    return AppTapCard(
      onLongPress: selectMode ? null : () => _showRemoveDialog(context, ref),
      onTap: selectMode
          ? () => onToggleSelect(item.barcode)
          : () => context.push('/product/${item.barcode}'),
      semanticLabel: item.productName,
      borderRadius: BorderRadius.circular(24),
      // Selection is the one state that still earns a border: without it,
      // "picked for comparison" would be carried by the checkmark alone.
      decoration: isSelected
          ? cozyCardDecoration(context).copyWith(
              border: Border.all(color: context.colors.primary, width: 2),
            )
          : cozyCardDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (selectMode) ...[
              Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isSelected
                    ? context.colors.primary
                    : context.colors.textMuted,
                size: 22,
              ),
              const SizedBox(width: 10),
            ],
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
                        errorWidget: (ctx, e, s) => Icon(
                          Icons.favorite_rounded,
                          color: context.colors.textMuted,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.favorite_rounded,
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

            // HP Score badge
            if (effectiveScore != null) ...[
              const SizedBox(width: 8),
              Builder(
                builder: (ctx) {
                  final gauge = ScoreConstants.hpToGauge(effectiveScore);
                  final color = ctx.colors.gaugeColor(gauge);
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

  void _showRemoveDialog(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: context.colors.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.favorite_border_rounded,
                  color: context.colors.error,
                ),
                title: Text(
                  l10n.removeFromFavorites,
                  style: TextStyle(color: context.colors.error),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final messenger = ScaffoldMessenger.of(context);
                  final success = await removeFromFavorites(ref, id: item.id);
                  if (!context.mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        success ? l10n.removedFromFavorites : l10n.saveFailed,
                      ),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Blacklist Tile ────────────────────────────────────────────────────────────

class _BlacklistTile extends ConsumerWidget {
  static final _dateFormat = DateFormat('dd MMM yyyy', 'tr');

  final ScanHistoryWithProduct item;

  const _BlacklistTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayName = item.productName ?? item.barcode;

    return AppTapCard(
      onLongPress: () => _showRemoveDialog(context, ref),
      onTap: () => context.push('/product/${item.barcode}'),
      semanticLabel: item.productName,
      borderRadius: BorderRadius.circular(24),
      // Blacklisted rows sit on the peach tint instead of the neutral card:
      // the old orange hairline was doing that job at a tenth the strength.
      decoration: cozyCardDecoration(
        context,
      ).copyWith(color: context.colors.cozy.peach.surface),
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
              child: item.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 160,
                        memCacheHeight: 160,
                        errorWidget: (ctx, e, s) => Icon(
                          Icons.block,
                          color: Colors.orange.withValues(alpha: 0.7),
                        ),
                      ),
                    )
                  : Icon(
                      Icons.block,
                      color: Colors.orange.withValues(alpha: 0.7),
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
                  if (item.brands != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.brands!,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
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

  void _showRemoveDialog(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: context.colors.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.block_outlined, color: Colors.orange),
                title: Text(
                  l10n.removeFromBlacklist,
                  style: const TextStyle(color: Colors.orange),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final messenger = ScaffoldMessenger.of(context);
                  final success = await removeFromBlacklist(
                    ref,
                    id: item.id,
                    barcode: item.barcode,
                  );
                  if (!context.mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        success ? l10n.removedFromFavorites : l10n.saveFailed,
                      ),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
