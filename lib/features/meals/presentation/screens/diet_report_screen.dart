import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/pdf_image_document.dart';
import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../../water/domain/water_day.dart' show waterDayKey;
import '../../../weight/domain/weight_entry.dart';
import '../../../weight/presentation/providers/weight_provider.dart';
import '../../domain/diet_report.dart';
import '../providers/diet_report_provider.dart';
import '../widgets/diet_report_page.dart';

const _periods = [7, 14, 30];

/// Shows the logged meals as the pages of a PDF and shares them.
class DietReportScreen extends ConsumerStatefulWidget {
  const DietReportScreen({super.key});

  @override
  ConsumerState<DietReportScreen> createState() => _DietReportScreenState();
}

class _DietReportScreenState extends ConsumerState<DietReportScreen> {
  // The longest one: it covers the time between two appointments.
  int _periodDays = _periods.last;

  // Off until asked for: the app promises that body data stays on the phone.
  bool _includeBody = false;
  bool _sharing = false;

  DietReportBody? _body(DietReport report) {
    final metrics = ref.watch(userMetricsProvider).value;
    if (!_includeBody || metrics == null) return null;
    final weights =
        ref.watch(weightEntriesProvider).value ?? const <WeightEntry>[];
    return (
      age: metrics.ageAt(report.to),
      heightCm: metrics.heightCm,
      weightKg: metrics.weightKg,
      targetKg: metrics.targetWeightKg,
      changeKg: weightChangeIn(report, weights),
    );
  }

  Future<void> _share(
    BuildContext buttonContext,
    DietReport report,
    List<Widget> pages,
  ) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.shareFailed;
    final service = ref.read(shareServiceProvider);
    final analytics = ref.read(analyticsServiceProvider);
    final includeBody = _includeBody;
    final button = buttonContext.findRenderObject()! as RenderBox;
    final origin = button.localToGlobal(Offset.zero) & button.size;
    try {
      final images = <PdfPageImage>[];
      for (final page in pages) {
        if (!mounted) return;
        images.add(await service.capturePdfPage(context, page));
      }
      if (!mounted) return;
      final shared = await service.sharePdf(
        pages: images,
        fileName: 'nutrilens_${waterDayKey(report.to)}.pdf',
        origin: origin,
      );
      if (shared) {
        analytics.track(
          FunnelEvents.dietReportShared,
          props: {
            'days': report.periodDays,
            'logged_days': report.days.length,
            'body': includeBody,
          },
        );
      }
    } catch (e, stack) {
      debugPrint('[DietReport] share failed: $e\n$stack');
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final loading = ref.watch(dietReportProvider(_periodDays));
    final report = loading.value;
    final pages = report == null || report.days.isEmpty
        ? const <Widget>[]
        : dietReportPages(report, body: _body(report));

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.dietReportTitle),
        backgroundColor: Colors.transparent,
      ),
      bottomNavigationBar: pages.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Builder(
                builder: (buttonContext) => FilledButton.icon(
                  onPressed: _sharing
                      ? null
                      : () => _share(buttonContext, report!, pages),
                  icon: _sharing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ios_share_rounded),
                  label: Text(l10n.dietReportShare),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final days in _periods)
                ChoiceChip(
                  label: Text(l10n.dietReportPeriod(days)),
                  selected: days == _periodDays,
                  onSelected: _sharing
                      ? null
                      : (_) => setState(() => _periodDays = days),
                ),
            ],
          ),
          if (ref.watch(userMetricsProvider).value != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.dietReportIncludeBody),
              value: _includeBody,
              onChanged: _sharing
                  ? null
                  : (value) => setState(() => _includeBody = value),
            ),
          const SizedBox(height: 8),
          Text(
            l10n.dietReportPrivacy,
            style: TextStyle(fontSize: 12, color: colors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (loading.hasError && report == null)
            _Message(l10n.mealsLoadError)
          else if (report == null)
            const Center(child: CircularProgressIndicator())
          else if (pages.isEmpty)
            _Message(l10n.calorieChartEmptyPeriod)
          else
            for (final page in pages)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.border),
                  ),
                  child: FittedBox(fit: BoxFit.fitWidth, child: page),
                ),
              ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;

  const _Message(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: context.colors.textSecondary),
    ),
  );
}
