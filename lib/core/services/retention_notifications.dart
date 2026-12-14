/// Haftalık özet ve 7 gün sessizlik geri çağırma bildirim zamanları (saf tarih hesabı).
DateTime nextWeeklySummaryTime(DateTime now) {
  final daysUntilSunday = (DateTime.sunday - now.weekday) % 7;
  var candidate = DateTime(
    now.year,
    now.month,
    now.day,
    19,
    30,
  ).add(Duration(days: daysUntilSunday));
  if (!candidate.isAfter(now)) {
    candidate = candidate.add(const Duration(days: 7));
  }
  return candidate;
}

/// Son aktif açılıştan 7 gün sonra saat 18:00 yerel zaman (tek seferlik).
DateTime dormantReengageTime(DateTime now) {
  final targetDay = DateTime(
    now.year,
    now.month,
    now.day,
  ).add(const Duration(days: 7));
  return DateTime(targetDay.year, targetDay.month, targetDay.day, 18, 0);
}
