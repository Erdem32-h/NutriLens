/// Haftalık özet ve 7 gün sessizlik geri çağırma bildirim zamanları (saf tarih hesabı).
DateTime nextWeeklySummaryTime(DateTime now) {
  final daysUntilSunday = (DateTime.sunday - now.weekday) % 7;
  // Calendar days, not Duration: keeps 19:30 across a DST change.
  DateTime at(int days) =>
      DateTime(now.year, now.month, now.day + days, 19, 30);
  final candidate = at(daysUntilSunday);
  return candidate.isAfter(now) ? candidate : at(daysUntilSunday + 7);
}

/// [summaryAt] (Pazar) özetinin anlattığı haftanın Pazartesi 00:00'ı.
DateTime weeklySummaryWeekStart(DateTime summaryAt) =>
    DateTime(summaryAt.year, summaryAt.month, summaryAt.day - 6);

/// Son aktif açılıştan 7 gün sonra saat 18:00 yerel zaman (tek seferlik).
DateTime dormantReengageTime(DateTime now) {
  final targetDay = DateTime(
    now.year,
    now.month,
    now.day,
  ).add(const Duration(days: 7));
  return DateTime(targetDay.year, targetDay.month, targetDay.day, 18, 0);
}
