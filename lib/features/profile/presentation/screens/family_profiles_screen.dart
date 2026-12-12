import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/health_filter_options.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../providers/family_profiles_provider.dart';
import '../widgets/filter_selection_view.dart';
import 'personal_priorities_screen.dart';

/// Manage additional adult family profiles (P3 — Family Food v1).
class FamilyProfilesScreen extends ConsumerWidget {
  const FamilyProfilesScreen({super.key});

  static const List<String> _commonAllergenIds = [
    'gluten',
    'lactose',
    'peanuts',
    'tree_nuts',
    'soy',
    'eggs',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final members = ref.watch(familyProfilesProvider);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.familyProfilesTitle),
        backgroundColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('family_add_member_btn'),
        onPressed: () async {
          final result = await showDialog<_NewMemberResult?>(
            context: context,
            builder: (_) =>
                const _AddMemberDialog(allergenIds: _commonAllergenIds),
          );
          if (result == null) return;
          await ref
              .read(familyProfilesProvider.notifier)
              .addMember(
                name: result.name,
                allergens: result.allergens,
                priorities: result.priorities,
              );
        },
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(l10n.familyAddMember),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.familyAdultOnlyNote,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (members.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
              child: Text(
                l10n.familyEmptyState,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: colors.textMuted,
                  height: 1.4,
                ),
              ),
            )
          else
            for (final m in members) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: cozyCardDecoration(
                  context,
                ).copyWith(borderRadius: BorderRadius.circular(18)),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: colors.primary.withValues(alpha: 0.14),
                      foregroundColor: colors.primary,
                      child: Text(
                        m.name.characters.first.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.familyMemberSummary(
                              m.allergens.length,
                              m.priorities.length,
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.textMuted,
                      ),
                      onPressed: () => ref
                          .read(familyProfilesProvider.notifier)
                          .removeMember(m.id),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _NewMemberResult {
  final String name;
  final List<String> allergens;
  final Set<FitCriterion> priorities;

  const _NewMemberResult({
    required this.name,
    required this.allergens,
    required this.priorities,
  });
}

class _AddMemberDialog extends StatefulWidget {
  final List<String> allergenIds;

  const _AddMemberDialog({required this.allergenIds});

  @override
  State<_AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<_AddMemberDialog> {
  final TextEditingController _nameCtrl = TextEditingController();
  final Set<String> _allergens = {};
  final Set<FitCriterion> _priorities = {};

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final allergenOpts = HealthFilterOptions.allergens
        .where((o) => widget.allergenIds.contains(o.id))
        .toList();

    return AlertDialog(
      title: Text(l10n.familyAddMember),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('family_member_name_input'),
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(hintText: l10n.familyNameHint),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.allergens,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final opt in allergenOpts)
                  FilterChip(
                    label: Text(filterOptionName(l10n, opt.nameKey)),
                    selected: _allergens.contains(opt.id),
                    onSelected: (v) => setState(() {
                      if (v) {
                        _allergens.add(opt.id);
                      } else {
                        _allergens.remove(opt.id);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.personalPriorities,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in FitCriterion.values)
                  FilterChip(
                    label: Text(priorityTexts(l10n, c).$1),
                    selected: _priorities.contains(c),
                    onSelected: (v) => setState(() {
                      if (v) {
                        _priorities.add(c);
                      } else {
                        _priorities.remove(c);
                      }
                    }),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          key: const Key('family_member_save_btn'),
          onPressed: () {
            if (_nameCtrl.text.trim().isEmpty) return;
            Navigator.pop(
              context,
              _NewMemberResult(
                name: _nameCtrl.text.trim(),
                allergens: _allergens.toList(),
                priorities: _priorities,
              ),
            );
          },
          child: Text(l10n.saveChanges),
        ),
      ],
    );
  }
}
