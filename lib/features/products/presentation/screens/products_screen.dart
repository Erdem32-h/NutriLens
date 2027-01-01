import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../favorites/presentation/widgets/favorites_tab.dart';
import '../../../history/presentation/widgets/history_tab.dart';
import '../../../scanner/presentation/widgets/scan_button.dart';

/// Sections of the products tab, in display order.
enum ProductsSection { history, favorites, blacklist }

/// Everything about barcoded products: scanned, liked and blocked ones.
class ProductsScreen extends StatefulWidget {
  final ProductsSection initial;

  const ProductsScreen({super.key, this.initial = ProductsSection.history});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late ProductsSection _section = widget.initial;

  bool _selectMode = false;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: ProductsSection.values.length,
      initialIndex: widget.initial.index,
      vsync: this,
    )..addListener(_onSectionChanged);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  /// Comparing picks from the favourites list, so leaving it ends the
  /// selection instead of leaving its button over another list.
  void _onSectionChanged() {
    final section = ProductsSection.values[_tabs.index];
    if (section == _section) return;
    setState(() {
      _section = section;
      _selectMode = false;
      _selected.clear();
    });
  }

  void _toggleSelectMode() {
    setState(() {
      _selectMode = !_selectMode;
      _selected.clear();
    });
  }

  void _onToggleSelection(String barcode) {
    if (!_selected.contains(barcode) && _selected.length == 2) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.compareMaxTwo)));
      return;
    }
    setState(() {
      if (!_selected.remove(barcode)) _selected.add(barcode);
    });
  }

  void _goCompare() {
    final [a, b] = _selected.toList();
    _toggleSelectMode();
    context.push('/compare', extra: {'a': a, 'b': b});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      // The compare button takes this corner while picking.
      floatingActionButton: _selectMode
          ? null
          : ScanButton(mode: 0, heroTag: 'products'),
      body: Column(
        children: [
          CozyHeader(
            title: l10n.productsTitle,
            subtitle: l10n.historySubtitle,
            action: _section == ProductsSection.favorites
                ? CozyHeaderAction(
                    icon: _selectMode
                        ? Icons.close
                        : Icons.compare_arrows_rounded,
                    tooltip: l10n.compare,
                    onPressed: _toggleSelectMode,
                  )
                : null,
          ),
          TabBar(
            controller: _tabs,
            labelColor: colors.primary,
            unselectedLabelColor: colors.textMuted,
            indicatorColor: colors.primary,
            // The default 1px full-width divider under a TabBar is the one
            // hard rule left on the screen; the tab labels already separate
            // themselves from the list below by spacing alone.
            dividerColor: Colors.transparent,
            tabs: [
              Tab(text: l10n.history),
              Tab(text: l10n.favorites),
              Tab(text: l10n.blacklist),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                const HistoryTab(),
                FavoritesTab(
                  selectMode: _selectMode,
                  selected: _selected,
                  onToggle: _onToggleSelection,
                ),
                const BlacklistTab(),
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
