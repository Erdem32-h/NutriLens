/// How many days ahead reminders are armed. Every app launch re-arms them,
/// so they stop a week after the last one.
const breathingReminderDays = 7;

/// The chosen time ([minuteOfDay]) on each coming day. Today's is left out
/// once it has passed or the goal is met.
///
/// Built with the `DateTime` constructor, never `add(Duration(days: 1))`, so
/// a clock change does not move the hour.
List<DateTime> breathingReminderTimes({
  required DateTime now,
  required int minuteOfDay,
  required bool goalMet,
}) => [
  for (var i = goalMet ? 1 : 0; i < breathingReminderDays; i++)
    DateTime(now.year, now.month, now.day + i, 0, minuteOfDay),
].where((at) => at.isAfter(now)).toList();
