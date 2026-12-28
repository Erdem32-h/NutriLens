import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../activity/presentation/widgets/activity_row.dart';
import '../../../meals/presentation/widgets/daily_target_summary.dart';

/// Today at a glance: eaten against the target, then steps and burned
/// calories, which never change the target.
class TodayCard extends StatelessWidget {
  const TodayCard({super.key});

  @override
  Widget build(BuildContext context) => DailyTargetSummary(
    onTap: () => context.goNamed(RouteNames.trends),
    footer: const ActivityRow(),
  );
}
