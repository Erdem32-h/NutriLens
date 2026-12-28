# Akışım Ekranı (Aşama 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Öğünler sekmesini son 30 günün akışına çevirmek; liste ve grafikleri "Öğün günlüğü" ekranına taşımak.

**Architecture:** `/meals` yolu kalır, `FeedScreen` açar. Eski içerik `/meals/log` altındaki `MealLogScreen`'e taşınır. Akış, mevcut provider'lardan saf bir fonksiyonla kurulur; yeni tablo, izin ve sunucu işi yok.

**Tech Stack:** Flutter, Riverpod, Drift (şema değişmez), GoRouter, ARB l10n.

**Spec:** `docs/superpowers/specs/2026-12-27-today-screen-design.md` ("Revizyon" bölümü geçerli)

## Global Constraints
- Altı dil birlikte: tr, en, es, pt, ar (RTL), zh.
- `/meals` yolu ve `RouteNames.meals` değişmez.
- Su kartı en üstte.
- Yakılan kalori yemek bütçesine eklenmez.
- Sağlık verisi sunucuya ve analitiğe yazılmaz.
- Kod `feat/feed-screen` dalında; 1.5.8 `main`den derlenir. `pubspec.lock` commit'e katılmaz.

## Review Focus
- Gece yarısı geçince dünün öğünü "Bugün" altında kalmamalı (Task 2 testi; resume'da yenileme Task 4).
- Yeni kullanıcı: hiç veri yokken boş durum metni görünür, hata yok (Task 4 testi).
- Su satırı var ama bardak 0 (ekleyip geri alınmış) → akışta su olayı yok (Task 2 testi).
- Dün başlayıp süren oruç bugünde görünür ve iki kez sayılmaz (Task 2 testi).
- Arapça ve 320 pt genişlikte şeritte taşma yok (Task 4 testi).

---

### Task 1: `meals_screen.dart` parçalarını ayır (davranış değişmez)

**Files:**
- Create: `lib/features/meals/presentation/widgets/meal_tile.dart`, `daily_target_summary.dart`, `calorie_insights.dart`
- Modify: `lib/features/meals/presentation/screens/meals_screen.dart`

**Interfaces:**
- Produces: `MealTile({required MealEntryEntity meal})`, `DailyTargetSummary()`, `CalorieInsights()`

- [ ] **Step 1:** Çalıştır: `flutter test test/features/meals` — Beklenen: tümü PASS (taban).
- [ ] **Step 2:** `_MealTile` (+`_Pill`), `_DailyTargetSummary`, `_CalorieInsights` sınıflarını yukarıdaki adlarla yeni dosyalara taşı.
- [ ] **Step 3:** Çalıştır: `flutter analyze` ve `flutter test test/features/meals` — Beklenen: temiz, tümü PASS.
- [ ] **Step 4:** Commit: `refactor(meals): split meals screen widgets`

### Task 2: Akış öğeleri

**Files:**
- Create: `lib/features/feed/domain/feed_item.dart`
- Test: `test/features/feed/feed_item_test.dart`

**Interfaces:**
- Produces:
```dart
sealed class FeedItem { DateTime get at; }
final class MealFeedItem extends FeedItem { final MealEntryEntity meal; }
final class WaterFeedItem extends FeedItem { final WaterDay water; }   // at = lastGlassAt
final class FastingFeedItem extends FeedItem { final FastingSession session; } // at = endedAt ?? startedAt; aktif oruçta now
typedef FeedDay = ({DateTime date, List<FeedItem> items});
const feedDayCount = 30; // bugün dahil
List<FeedDay> buildFeed({
  required DateTime now,
  required List<MealEntryEntity> meals,
  List<WaterDay> waterDays = const [],
  FastingSession? activeFast,
  List<FastingSession> fastHistory = const [],
});
```

- [ ] **Step 1: Başarısız testleri yaz** (`now = DateTime(2026, 12, 27, 15)`)
  - `günlere ayırır, yeniden eskiye`: öğünler 26'sı 23:59, 27'si 00:00 ve 13:05 → günler `[27, 26]`, 27'de `[13:05, 00:00]`
  - `30 günden eskisi yok`: 28 Kasım 00:00 var, 27 Kasım 23:59 yok
  - `boş gün listelenmez`: 27 ve 24'te öğün → iki gün
  - `bardak 0 ya da lastGlassAt null ise su yok`
  - `her günün suyu o güne tek satır`: 26 ve 27 için `glasses > 0` → her günde bir `WaterFeedItem`
  - `aktif oruç bugünde, tekrarlanmaz`: 26'sında başlayan, aynı `id` iki listede → bugünde 1 öğe
  - `biten oruç bittiği günde görünür`
- [ ] **Step 2:** `flutter test test/features/feed/feed_item_test.dart` — Beklenen: FAIL (dosya yok).
- [ ] **Step 3:** `buildFeed`'i yaz.
- [ ] **Step 4:** Aynı komut — Beklenen: PASS.
- [ ] **Step 5:** Commit: `feat(feed): build daily feed items`

### Task 3: Öğün günlüğü ekranı

**Files:**
- Create: `lib/features/meals/presentation/screens/meal_log_screen.dart`
- Modify: `lib/config/router/app_router.dart`, `route_names.dart` (`mealLog = 'mealLog'`), `lib/core/analytics/` (`FunnelEvents.mealLogOpened = 'meal_log_opened'`), `lib/l10n/app_*.arb`
- Test: `test/features/meals/presentation/meals_screen_chart_test.dart`, `test/features/meals/daily_target_summary_test.dart`

**Interfaces:**
- Consumes: Task 1 widget'ları
- Produces: `MealLogScreen()`; `/meals/log` (`parentNavigatorKey: _rootNavigatorKey`); l10n `mealLogTitle`

`mealLogTitle`: "Öğün günlüğü" · "Meal log" · "Diario de comidas" · "Diário de refeições" · "سجل الوجبات" · "饮食日记"

- [ ] **Step 1:** İki testte `MealsScreen` yerine `MealLogScreen` kullan; su kartıyla ilgili beklentileri sil (Task 4'e geçer). Ekle: `günlükte kilo kartı ve öğün listesi var` (`find.byType(WeightCard)`, `find.byType(MealTile)` birer adet).
- [ ] **Step 2:** `flutter test test/features/meals` — Beklenen: FAIL (`MealLogScreen` yok).
- [ ] **Step 3:** Ekranı yaz: `DailyTargetSummary`, `CalorieInsights`, `WeightCard`, `ActivityCard`, `WeeklySummaryCard`, `NutrientGuideEntryTile`, PDF girişi, `MealSyncBanner`, `MealTile` listesi, boş durum, aşağı çekerek yenileme, `mealCloudSyncProvider` izleme. Açılışta bir kez `meal_log_opened`.
- [ ] **Step 4:** `flutter gen-l10n`, `flutter test test/features/meals` — Beklenen: PASS.
- [ ] **Step 5:** Commit: `feat(meals): add meal log screen`

### Task 4: Akışım ekranı ve sekme adı

**Files:**
- Create: `lib/features/feed/presentation/screens/feed_screen.dart`, `widgets/feed_summary_strip.dart`, `widgets/feed_tile.dart`
- Modify: `lib/config/router/app_router.dart`, `lib/features/app_shell/app_shell_screen.dart`, `widgets/nutrilens_nav_bar.dart` (simge), `lib/l10n/app_*.arb`
- Delete: `lib/features/meals/presentation/screens/meals_screen.dart`
- Test: `test/features/feed/feed_screen_test.dart`

**Interfaces:**
- Consumes: `buildFeed`, `FeedDay`, `FeedItem`, `waterLocalDataSourceProvider.getRange`, `/meals/log`, `mealLogTitle`, `mealsProvider`, `waterTodayProvider`, `activeFastProvider`, `fastingHistoryProvider`, `todayCalorieTotalProvider`, `dailyCalorieTargetProvider`, `todayActivityProvider`, `activityConnectedProvider`, `activityControllerProvider`
- Produces: `feedProvider` (`FutureProvider<List<FeedDay>>`, `presentation/providers/feed_provider.dart`; su ve oruç değişince yenilenir), `FeedScreen()`, `FeedSummaryStrip()`, `FeedTile({required FeedItem item})`

| Anahtar | tr | en | es | pt | ar | zh |
|---|---|---|---|---|---|---|
| `feedTitle` | Akışım | My feed | Mi día | Meu dia | يومياتي | 我的动态 |
| `feedYesterday` | Dün | Yesterday | Ayer | Ontem | أمس | 昨天 |
| `feedEaten` | Yenen | Eaten | Consumido | Consumido | المتناول | 摄入 |
| `feedBurned` | Yakılan | Burned | Quemado | Queimado | المحروق | 消耗 |
| `feedEmpty` | Bugün henüz bir şey yok. İlk öğününü ya da bir bardak suyu ekle. | Nothing yet today. Add your first meal or a glass of water. | Aún no hay nada hoy. Añade tu primera comida o un vaso de agua. | Nada por hoje ainda. Adicione a primeira refeição ou um copo de água. | لا شيء اليوم بعد. أضف أول وجبة أو كوب ماء. | 今天还没有记录。添加第一餐或一杯水吧。 |

- [ ] **Step 1: Başarısız testleri yaz** (kurulum: `meals_screen_chart_test.dart`'taki `wrap`)
  - `su kartı en üstte`: `WaterCard` dy < `FeedSummaryStrip` dy
  - `dünkü öğün Dün başlığı altında`: bugün ve dün birer öğün → `find.byType(FeedTile)` iki adet, `Bugün` ve `Dün` başlıkları
  - `veri yokken boş durum`: `find.textContaining('Bugün henüz')` → `findsOneWidget`
  - `bağlı değilken yakılan yerine bağla`: `activity-connect-btn` anahtarı bulunur
  - `Arapça 320 pt taşmaz`: yüzey `Size(320, 800)`, `Locale('ar')`, `tester.takeException()` null
- [ ] **Step 2:** `flutter test test/features/feed` — Beklenen: FAIL.
- [ ] **Step 3:** Sıra: başlık (tarihle), `UpdateBanner`, `WaterCard`, `FeedSummaryStrip`, `QuickAddMealCard`, `RamadanOfferCard`, `RamadanCountdownCard`, `FastingCard`, gün başlıkları ("Bugün", "Dün", sonrası yerel tarih) ve altlarında `FeedTile`'lar (`SliverList`, tembel) ya da boş durum, Öğün günlüğü girişi. `FeedSummaryStrip` dokununca günlüğü açar. Öğün satırı dokun: ayrıntı, uzun bas: sil (`MealTile` ile aynı). Yenileme: `feedProvider`, `mealsProvider`, `todayCalorieTotalProvider`, `waterTodayProvider`, `todayActivityProvider`; `AppShell` `onResume`'a `mealsProvider` ve `todayCalorieTotalProvider` ekle.
- [ ] **Step 4:** Rotayı `FeedScreen`'e bağla, sekme etiketini `feedTitle` yap, `meals_screen.dart`'ı sil.
- [ ] **Step 5:** `flutter gen-l10n`, `flutter analyze`, `flutter test` — Beklenen: temiz, tümü PASS.
- [ ] **Step 6:** Emülatörde tr ve ar ekran görüntüsü; öğün ekle → akışta görün, günlükte görün.
- [ ] **Step 7:** Commit: `feat(feed): replace meals tab with daily feed`
