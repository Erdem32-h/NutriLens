import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

import '../../../core/extensions/l10n_extension.dart';
import '../domain/entities/meal_entry_entity.dart';
import '../domain/services/meal_defaults.dart';

/// Localized label for a [MealType].
String mealTypeLabel(AppLocalizations l10n, MealType type) => switch (type) {
  MealType.breakfast => l10n.mealTypeBreakfast,
  MealType.lunch => l10n.mealTypeLunch,
  MealType.dinner => l10n.mealTypeDinner,
  MealType.snack => l10n.mealTypeSnack,
};

/// Display name for a meal: user-authored names are shown verbatim, but
/// app-generated defaults are re-localized to the active language (so a
/// meal saved as "Akşam Yemeği" shows "Dinner" once the app is switched
/// to English, and vice-versa).
String displayMealName(AppLocalizations l10n, MealEntryEntity meal) {
  if (meal.mealName.trim().isEmpty || isDefaultMealName(meal.mealName)) {
    return mealTypeLabel(l10n, meal.mealType);
  }
  return meal.mealName;
}

/// What tells one past meal from another in a short list. Most photographed
/// meals keep the default name, so "Breakfast" alone would make them all look
/// the same: those are described by their first ingredients instead.
String quickMealLabel(AppLocalizations l10n, MealEntryEntity meal) {
  final name = displayMealName(l10n, meal);
  if (name == meal.mealName && !isDefaultMealName(name)) return name;
  final ingredients = (meal.ingredientsText ?? '')
      .split(RegExp(r'[,،、\n]'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .take(3)
      .join(', ');
  return ingredients.isEmpty ? name : ingredients;
}

/// Display brand/source: app-generated defaults ("Ev yapımı"/"Homemade" and
/// "Hazır Gıda"/"Ready-made") are re-localized to the active language; custom
/// user-typed sources are shown as-is.
String displayMealBrand(AppLocalizations l10n, String brand) {
  final trimmed = brand.trim();
  if (isReadyMadeBrand(trimmed)) return l10n.mealBrandReadyMade;
  if (trimmed.isEmpty || isHomemadeBrand(trimmed)) {
    return l10n.mealBrandHomemade;
  }
  return brand;
}

/// "Today", "Yesterday", or the weekday and date of [day]; the year only when
/// it is not this one.
String dayLabel(BuildContext context, DateTime day, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final l10n = context.l10n;
  if (DateUtils.isSameDay(day, today)) return l10n.todayTitle;
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  if (DateUtils.isSameDay(day, yesterday)) return l10n.feedYesterday;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final format = day.year == today.year
      ? DateFormat.MMMMEEEEd(locale)
      : DateFormat.yMMMMEEEEd(locale);
  return format.format(day);
}
