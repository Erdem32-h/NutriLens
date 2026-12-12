import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../domain/weight_progress.dart';
import '../weight_actions.dart';

/// [weightKg] null → the user picked the remove action.
typedef WeightDialogResult = ({double? weightKg});

/// Asks for one weight. Null when dismissed.
Future<WeightDialogResult?> showWeightDialog(
  BuildContext context, {
  required String title,
  required String label,
  double? initialKg,
  String? removeLabel,
}) {
  final initialText = initialKg == null ? '' : formatKg(context, initialKg);
  return showDialog<WeightDialogResult>(
    context: context,
    builder: (_) => _WeightDialog(
      title: title,
      label: label,
      initialText: initialText,
      removeLabel: removeLabel,
    ),
  );
}

class _WeightDialog extends StatefulWidget {
  final String title;
  final String label;
  final String initialText;
  final String? removeLabel;

  const _WeightDialog({
    required this.title,
    required this.label,
    required this.initialText,
    required this.removeLabel,
  });

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialText)
    // Preselected, so typing replaces the previous weight outright.
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialText.length,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, (weightKg: parseWeightKg(_controller.text)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final removeLabel = widget.removeLabel;
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('weightField'),
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            // At most three digits and one decimal, in either separator.
            FilteringTextInputFormatter.allow(
              RegExp(r'^[0-9٠-٩]{0,3}([.,٫][0-9٠-٩]?)?'),
            ),
          ],
          decoration: InputDecoration(labelText: widget.label),
          validator: (value) => parseWeightKg(value ?? '') == null
              ? l10n.metricsRangeError(
                  kMinWeightKg.round(),
                  kMaxWeightKg.round(),
                )
              : null,
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        if (removeLabel != null)
          TextButton(
            onPressed: () => Navigator.pop(context, (weightKg: null)),
            child: Text(removeLabel),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.keepData),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(MaterialLocalizations.of(context).saveButtonLabel),
        ),
      ],
    );
  }
}
