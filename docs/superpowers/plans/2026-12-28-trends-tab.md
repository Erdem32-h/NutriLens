# Trendler, Ürünler ve Akışım Düzeni Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Öğün günlüğü sayfasını dağıtmak: bugün Akışım'da, grafikler yeni Trendler sekmesinde, tam liste Tüm öğünler'de; Geçmiş ve Favoriler tek Ürünler sekmesinde.

**Architecture:** Önce yeni yerler kurulur, içerik oraya taşınır; eski sayfa boşalınca silinir. Dönem seçimi mevcut `caloriePeriodProvider` / `calorieOffsetProvider` ile kalır, su ve kilo da aynı dönemi okur. Yeni tablo, izin ve sunucu işi yok.

**Tech Stack:** Flutter, Riverpod 3, Drift (şema değişmez), GoRouter, ARB l10n.

**Spec:** `docs/superpowers/specs/2026-12-27-trends-tab-design.md`

## Global Constraints
- Altı dil birlikte: tr, en, es, pt, ar (sağdan sola), zh. Açık ve koyu tema; renkler yalnız `context.colors`.
- Sekme sırası: Akışım · Ürünler · Tara · Trendler · Profil. Açılış `/meals`.
- `/meals` ve `/meals/log` adresleri ve `meal_log_opened` olayı kalır.
- Su kartı Akışım'da en üstte.
- Yakılan kalori hedefe eklenmez; bunu söyleyen metin ve sağlık uyarısı (`metricsMedicalDisclaimer`) görünür kalır.
- Sağlık verisi analitiğe ve sunucuya yazılmaz.
- Dal `feat/feed-screen`. `pubspec.lock`, `CLAUDE.md`, `.claude/settings.json` commit'e katılmaz; dosyalar tek tek eklenir. Push yok.
- `flutter test` parçaları aynı anda çalıştırılmaz. ARB değişince `flutter gen-l10n`.

## Review Focus
- 100'den fazla öğünü olan kişi listenin sonuna kaydırır, sonra birini siler → eskiler yüklenir, liste başa dönmez (Task 6).
- Geçen yılın öğünü → gün başlığında yıl yazar (Task 6).
- Su eklenip geri alınmış gün (0 bardak) → su ortalamasını düşürmez (Task 2).
- Karşılaştırma seçimi açıkken başka bölüme geçilir → seçim kapanır, "Karşılaştır" düğmesi asılı kalmaz (Task 1).
- Sağlık bağlı ama adım okunamıyor → "–" yazar, 0 yazmaz (Task 4).

## Metinler
| Anahtar | tr | en | es | pt | ar | zh |
|---|---|---|---|---|---|---|
| `productsTitle` | Ürünler | Products | Productos | Produtos | المنتجات | 产品 |
| `trendsTitle` | Trendler | Trends | Tendencias | Tendências | الاتجاهات | 趋势 |
| `allMeals` | Tüm öğünler | All meals | Todas las comidas | Todas as refeições | كل الوجبات | 全部餐食 |
| `trendsWaterValue` | {value} bardak | {value} glasses | {value} vasos | {value} copos | {value} كوب | {value} 杯 |
| `trendsNoRecord` | Bu dönemde kayıt yok | No records in this period | Sin registros en este período | Sem registros neste período | لا توجد سجلات في هذه الفترة | 该时段暂无记录 |
| `trendsWeightChange` | Bu dönemde {change} kg | {change} kg this period | {change} kg en este período | {change} kg neste período | {change} كغ في هذه الفترة | 该时段 {change} 公斤 |

---

### Task 1: Ürünler ekranı

**Files:**
- Create: `lib/features/products/presentation/screens/products_screen.dart`
- Rename: `history/.../screens/history_screen.dart` → `history/presentation/widgets/history_tab.dart`; `favorites/.../screens/favorites_screen.dart` → `favorites/presentation/widgets/favorites_tab.dart`
- Modify: `lib/config/router/app_router.dart`, `route_names.dart`, `lib/features/app_shell/app_shell_screen.dart`, `widgets/nutrilens_nav_bar.dart`, `lib/l10n/app_*.arb`
- Test: `test/features/products/products_screen_test.dart`

**Interfaces:**
- Produces:
```dart
enum ProductsSection { history, favorites, blacklist }
ProductsScreen({ProductsSection initial = ProductsSection.history});
HistoryTab();                       // sahte ürün uyarısı + liste, Scaffold ve başlık yok
FavoritesTab({required bool selectMode, required Set<String> selected, required void Function(String) onToggle}); // üstünde alışveriş listesi girişi
BlacklistTab();
RouteNames.products // '/products', ?tab=favorites|blacklist
```

- [ ] **Step 1: Başarısız testleri yaz** (kurulum `feed_screen_test.dart`'taki `wrap` gibi; yalnız yönlendirme testi için saf `String? legacyProductsRedirect(String path)` `app_router.dart`'ta)
  - `Geçmiş ilk açılır`: `find.byType(HistoryTab)` bir adet; `Geçmiş`, `Favoriler`, `Kara Liste` sekme metinleri var
  - `initial: favorites favorilerle açılır` ve `favorites_shopping_list_entry` anahtarı görünür
  - `karşılaştırma yalnız Favoriler'de`: Geçmiş'te `find.byTooltip(l10n.compare)` yok, Favoriler'de var
  - `bölüm değişince seçim kapanır`: Favoriler'de karşılaştırmayı aç, Kara Liste'ye geç → `find.textContaining('(0/2)')` yok
  - `legacyProductsRedirect('/history') == '/products'`, `('/favorites') == '/products?tab=favorites'`, `('/meals') == null`
- [ ] **Step 2:** `flutter test test/features/products` — Beklenen: FAIL.
- [ ] **Step 3:** Ekranı yaz. Başlık `CozyHeader(productsTitle, historySubtitle)`; seçim durumu ve `_goCompare` `FavoritesScreen`'den buraya taşınır; `TabController` (3) dinleyicisi bölüm değişince seçimi temizler.
- [ ] **Step 4:** `/products` rotasını kabuğa ekle (`key: ValueKey(tab)`), `/history` ve `/favorites` `legacyProductsRedirect` ile yönlensin, `RouteNames.history` ve `RouteNames.favorites` silinsin. İkinci sekme Ürünler olur (`Icons.inventory_2_outlined` / `inventory_2`). **Ara durum:** dördüncü sekme Task 2'ye kadar `/products?tab=favorites` açar.
- [ ] **Step 5:** `flutter gen-l10n`, `flutter analyze`, `flutter test test/features/products test/features/history test/l10n_safety_strings_test.dart` — Beklenen: temiz, PASS.
- [ ] **Step 6:** Commit: `feat(products): merge history and favorites into one tab`

### Task 2: Trendler sekmesi

**Files:**
- Create: `lib/features/trends/presentation/screens/trends_screen.dart`, `widgets/trend_stat_card.dart`, `providers/trends_provider.dart`; `lib/features/water/domain/water_average.dart`
- Modify: `weight/domain/weight_progress.dart`, `meals/.../widgets/calorie_insights.dart`, `calorie_period_selector.dart`, `calorie_stacked_bar_chart.dart`, `macro_balance_card.dart`, `meals/domain/entities/calorie_chart_data.dart`, `services/calorie_chart_aggregator.dart`, `meal_log_screen.dart`, `analytics_event.dart`, router, kabuk, gezinme çubuğu, ARB
- Delete: `weight/presentation/widgets/weight_card.dart`; ARB `caloriePeriodDay`, `calorieCardTotal`
- Test: `test/features/trends/trends_domain_test.dart`, `trends_screen_test.dart`; değişen: `meals_screen_chart_test.dart`, `calorie_chart_widgets_test.dart`, `calorie_chart_aggregator_test.dart`, `weight_ui_test.dart`, `l10n_safety_strings_test.dart`

**Interfaces:**
- Consumes: `CalorieChartAggregator.rangeFor`, `waterLocalDataSourceProvider.getRange`, `weightEntriesProvider`, `userMetricsProvider`
- Produces:
```dart
double? averageGlasses(Iterable<WaterDay> days);            // yalnız glasses > 0 günler; yoksa null
double? weightChangeBetween(List<WeightEntry> entries, DateTime from, DateTime to); // to hariç; aralıkta 2'den az kayıt → null
final periodWaterAverageProvider = FutureProvider<double?>; // waterTodayProvider'ı da izler: su eklenince yenilenir
TrendStatCard({required CozyTint tint, required IconData icon, required String title, required String value, String? caption, required VoidCallback onTap});
TrendsScreen(); RouteNames.trends // '/trends'
FunnelEvents.trendsOpened = 'trends_opened'
```

- [ ] **Step 1: Başarısız hesap testlerini yaz**
  - `averageGlasses([4, 8, 0]) == 6`; `[0] → null`; `[] → null`
  - `weightChangeBetween`: 21 Ara 79,0 ve 27 Ara 78,4, aralık 21–28 Ara → `closeTo(-0.6, 0.001)`; aralıkta tek kayıt → null; 28 Ara kaydı aralığa girmez
- [ ] **Step 2:** `flutter test test/features/trends` — Beklenen: FAIL.
- [ ] **Step 3:** İki fonksiyonu ve `periodWaterAverageProvider`'ı yaz (`toDay` = dönem bitişinden bir önceki gün). Aynı komut — Beklenen: PASS.
- [ ] **Step 4: Başarısız ekran testlerini yaz** (`meals_screen_chart_test.dart`'taki grafik testleri buraya taşınır; "Gün" ile ilgili olanlar "Ay" ile yazılır)
  - `Gün seçeneği yok`: `find.text('Gün')` yok; `Hafta`, `Ay`, `Yıl` var
  - `ortalama boş günü saymaz`: aynı haftada iki güne 400 ve 800 kcal, `calorieOffsetProvider` = 1 ile geçen hafta → `600` ve `Günlük ortalama`
  - `Tüm öğünler boş dönemde de görünür`
  - `haftalık özet yalnız bu haftada`: Ay'da ve offset 1'de `WeeklySummaryCard` yok
  - `ölçü yoksa kilo kartı kurulumu açar`: `Kilonu takip et` görünür
  - `hiç öğün yokken Yemek Tara düğmesi var, su ve kilo kartı yine görünür`
  - `açılınca trends_opened bir kez` (`RecordingAnalytics`)
  - altı dil için `320x800, 1.4x yazıda taşma yok`: `tester.takeException()` null
- [ ] **Step 5:** `flutter test test/features/trends` — Beklenen: FAIL.
- [ ] **Step 6:** Ekranı yaz. Sıra: `CozyHeader(trendsTitle)`, dönem seçici, kalori kartı (ortalama, grafik, `allMeals ›` → `RouteNames.mealLog`), `MacroBalanceCard`, yan yana su ve kilo `TrendStatCard`, `WeeklySummaryCard` (yalnız `week` ve offset 0), PDF rapor, besin rehberi. Ortalama kalori kartına geçer, `MacroBalanceCard`'tan çıkar. Su değeri en çok bir ondalıkla (`#0.#`, uygulama dilinde), alt yazısı `calorieCardAverageDaily`; kilo değeri `metrics.weightKg`, alt yazısı `trendsWeightChange`. Su ortalaması yoksa değer `–`; ortalama ya da değişim yoksa alt yazı `trendsNoRecord`. Su → `RouteNames.water`; kilo → `RouteNames.weight`, ölçü yoksa `MetricsWizardScreen`. Aşağı çekince öğün, grafik, su ve kilo yenilenir.
- [ ] **Step 7:** `CaloriePeriod.day` değerini ve dallarını sil. `MealLogScreen`'den kilo, grafik, haftalık özet, PDF ve besin rehberini çıkar (taşındılar). Dördüncü sekme Trendler olur (`Icons.bar_chart_outlined` / `bar_chart`). `WeightCard` testlerinden ekleme ve hedef çubuğu olanlar `WeightScreen` üzerinden yazılır; `weightLogged` açıklamasından `card` kaynağı çıkar.
- [ ] **Step 8:** `flutter gen-l10n`, `flutter analyze`, `flutter test` — Beklenen: temiz, tümü PASS.
- [ ] **Step 9:** Commit: `feat(trends): add trends tab`

### Task 3: Su kartı tek satır

**Files:**
- Modify: `lib/features/water/presentation/widgets/water_glasses.dart`, `water_card.dart`
- Test: `test/features/water/water_card_test.dart`, `water_screen_test.dart`

**Interfaces:**
- Produces: `WaterGlassRow({required int glasses, required int goal})` — tam `goal` bardak, dokunulmaz, ekran okuyucuya kapalı (sayıyı kart yazısı söyler)

- [ ] **Step 1: Başarısız testleri yaz**
  - 10, 14 ve 20 hedefinde, 320 genişlikte: `water-glass-0` ile `water-glass-{goal-1}` aynı `dy`'de ve `takeException()` null
  - `hedef aşılınca satır uzamaz`: hedef 1, düğmeye iki kez dokun → `2 / 1 bardak` var, `water-glass-1` yok
  - `bardağa dokunmak saymaz`: `water-glass-0` dokun → hâlâ `0 / 10 bardak` (test yönlendiricisiz olduğu için kartın `onTap`'i yakalanır: `takeException()` tüketilir)
  - Bardağa dokunan mevcut testler `+1 bardak` düğmesine çevrilir; `son dolu bardağa dokunmak geri alır` ve `hedef aşılınca bir boş bardak daha` testleri `water_screen_test.dart`'a taşınır.
- [ ] **Step 2:** `flutter test test/features/water` — Beklenen: yeni testler FAIL.
- [ ] **Step 3:** `WaterGlassRow`'u `_Glass` ile yaz: bardak genişliği `min(22, (genişlik − boşluklar) / goal)`; "+" yalnız `glasses < goal` iken sıradaki bardakta. `WaterCard` bunu kullanır, `WaterGlasses` su ekranında aynen kalır.
- [ ] **Step 4:** Aynı komut — Beklenen: PASS.
- [ ] **Step 5:** Commit: `feat(water): keep feed water glasses on one row`

### Task 4: Bugün kartı

**Files:**
- Create: `lib/features/feed/presentation/widgets/today_card.dart`, `lib/features/activity/presentation/widgets/activity_row.dart`
- Modify: `meals/.../widgets/daily_target_summary.dart`, `feed_screen.dart`, `meal_log_screen.dart`, ARB
- Delete: `feed_summary_strip.dart`, `activity_card.dart`; ARB `feedEaten`, `feedBurned`
- Test: `test/features/feed/today_card_test.dart`, `test/features/activity/activity_row_test.dart` (eski `activity_card_test.dart` taşınır), `daily_target_summary_test.dart`, `feed_screen_test.dart`

**Interfaces:**
- Consumes: `RouteNames.trends`
- Produces: `DailyTargetSummary({VoidCallback? onTap, Widget? footer})`, `ActivityRow()`, `TodayCard()`

- [ ] **Step 1: Başarısız testleri yaz**
  - `ActivityRow` bağlı değil: `activity-connect-btn` ve `salt okuma` metni var; izin reddinde mesaj çıkar (mevcut test)
  - `ActivityRow` bağlı: `8.420`, `340 kcal` ve `Yemek bütçesine eklenmez, yalnızca bilgi amaçlıdır.` var; `dailyCalorieTargetProvider` değişmez (mevcut test)
  - `adım null ise –`: `DailyActivity(steps: null, activeCaloriesKcal: 340)` → `–` var, `0` yok
  - `bağlantıyı kes menüsü çalışır`: menü → `Bağlantıyı kes` → `activity-connect-btn` geri gelir
  - `halkaya dokununca Trendler açılır` (test yönlendiricisi)
  - `kalori okunamazsa hata metni ve adım satırı görünür`: `todayCalorieTotalProvider` hata verirken `mealsLoadError` metni ve `ActivityRow` var
  - `su kartı Bugün kartının üstünde`
- [ ] **Step 2:** `flutter test test/features/feed test/features/activity` — Beklenen: FAIL.
- [ ] **Step 3:** Kartı yaz: `TodayCard` = `DailyTargetSummary(onTap: → goNamed(trends), footer: ActivityRow())`. Karttaki `today-add-meal` düğmesi kalkar (kamera Task 5'te hemen altında), testleri silinir. Akışım'da şeridin yerine geçer. `MealLogScreen`'den hedef ve aktivite çıkar.
- [ ] **Step 4:** `flutter gen-l10n`, `flutter analyze`, `flutter test test/features test/store_compliance_test.dart` — Beklenen: PASS.
- [ ] **Step 5:** Commit: `feat(feed): show today's target and activity in one card`

### Task 5: "Ne yedin?" satırı

**Files:**
- Modify: `lib/features/meals/presentation/widgets/quick_add_meal_card.dart`, ARB (`quickAddTitle` silinir)
- Test: `test/features/meals/presentation/quick_add_meal_card_test.dart`, `quick_add_layout_test.dart`

- [ ] **Step 1: Başarısız testi yaz:** `kamera tarayıcıyı öğün modunda açar`: `quick-add-camera` anahtarına dokun → tarayıcı rotası açılır, `pendingScannerModeProvider == 1`
- [ ] **Step 2:** `flutter test test/features/meals/presentation` — Beklenen: FAIL.
- [ ] **Step 3:** Başlık ve çerçeveli düğme yerine tek satır: `quickAddTextAction` yazısı (dokun: `MealTextScreen`) ve sonda en az 48x48 kamera düğmesi (`tooltip: l10n.scanFood`). Son öğün çipleri aynen kalır.
- [ ] **Step 4:** Aynı komut — Beklenen: PASS (altı dilde küçük ekran testleri dahil).
- [ ] **Step 5:** Commit: `feat(meals): turn quick add into one row with camera`

### Task 6: Tüm öğünler

**Files:**
- Rename: `meals/.../screens/meal_log_screen.dart` → `all_meals_screen.dart`
- Create: `lib/features/meals/domain/services/meal_days.dart`, `lib/features/meals/presentation/providers/all_meals_provider.dart`
- Modify: `meals/presentation/meal_display.dart`, router, `analytics_event.dart` (yalnız açıklama), `feed_screen.dart` (alttaki kartın başlığı `allMeals`; kart Task 7'de kalkar), ARB (`mealLogTitle` silinir)
- Test: `test/features/meals/domain/meal_days_test.dart`, `test/features/meals/presentation/all_meals_screen_test.dart` (eski `meals_screen_chart_test.dart`'ta kalanlar buraya)

**Interfaces:**
- Produces:
```dart
typedef MealDay = ({DateTime date, List<MealEntryEntity> meals});
List<MealDay> groupMealsByDay(List<MealEntryEntity> meals);  // girdi ve çıktı yeniden eskiye
String dayLabel(BuildContext context, DateTime day, {DateTime? now}); // todayTitle · feedYesterday · "21 Aralık Pazartesi"; başka yılsa yıl da yazar
const allMealsPageSize = 100;
final allMealsLimitProvider = StateProvider.autoDispose<int>; // başlangıç allMealsPageSize
final allMealsProvider = FutureProvider.autoDispose<List<MealEntryEntity>>; // mealsProvider'ı izler, getMeals(limit:)
AllMealsScreen(); // RouteNames.mealLog, '/meals/log'
```

- [ ] **Step 1: Başarısız testleri yaz**
  - `groupMealsByDay`: 27 Ara 13:05, 27 Ara 00:00, 26 Ara 23:59 → günler `[27, 26]`, 27'de 2 öğün
  - `dayLabel` tr, `now` 28 Ara 2026: 28 → `Bugün`, 27 → `Dün`, 21 → `21 Aralık Pazartesi`, 23 Ara 2025 → `2025` içerir
  - `250 öğünün en eskisine kaydırılır`: `scrollUntilVisible` ile en eski öğün bulunur
  - `sayfa büyüdükten sonra silince liste başa dönmez`: sona yakınken bir öğün `mealLoggerProvider` ile silinir → kaydırma konumu sıfırlanmaz, silinen öğün yok
  - `boş durumda Yemek Tara düğmesi var`; `açılınca meal_log_opened bir kez`
- [ ] **Step 2:** `flutter test test/features/meals` — Beklenen: FAIL.
- [ ] **Step 3:** Ekranı yaz: `AppBar(allMeals)`, `MealSyncBanner`, gün başlıkları ve `MealTile`'lar (tembel liste), boş durum, aşağı çekerek yenileme. Sona 600 px kala ve gelen satır sayısı limite eşitse limit `allMealsPageSize` artar; `skipLoadingOnReload: true`.
- [ ] **Step 4:** `flutter gen-l10n`, `flutter analyze`, `flutter test test/features/meals` — Beklenen: PASS.
- [ ] **Step 5:** Commit: `feat(meals): list every meal grouped by day`

### Task 7: Akışım kayıtları gün kartlarında

**Files:**
- Modify: `lib/features/feed/domain/feed_item.dart`, `presentation/screens/feed_screen.dart`, `widgets/feed_tile.dart`, ARB (`mealLogSubtitle` silinir)
- Create: `lib/features/feed/presentation/widgets/feed_day_card.dart`
- Test: `test/features/feed/feed_item_test.dart`, `feed_screen_test.dart`

**Interfaces:**
- Consumes: `dayLabel`, `RouteNames.mealLog`, `allMeals`
- Produces: `double feedDayCalories(FeedDay day)`, `FeedDayCard({required FeedDay day})`; `FeedTile` artık kartsız satır

- [ ] **Step 1: Başarısız testleri yaz**
  - `feedDayCalories`: 400 + 320 kcal öğün ve su → `720`; yalnız su → `0`
  - `gün başına tek kart`: bugün 2 öğün, dün 1 öğün → 2 `FeedDayCard`, 3 `FeedTile`
  - `dün başlığında kalori`: dün 400 kcal → `400 kcal` başlık satırında; yalnız su olan günde kalori yazmaz
  - `bugün boşken Bugün başlığı ve Tüm öğünler görünür`; dokununca `/meals/log` açılır
  - `öğün satırı`: dokun ayrıntıyı açar, uzun bas silme sorusunu çıkarır, `Skor` görünür
  - `alttaki günlük kartı yok`: `find.byType(CozyTile)` yok
  - mevcut oruç, su, 30 gün, boş durum ve Arapça 320 pt testleri geçmeye devam eder
- [ ] **Step 2:** `flutter test test/features/feed` — Beklenen: FAIL.
- [ ] **Step 3:** Satır: yuvarlak renkli simge (öğün `cozy.peach`, su `cozy.sky`, oruç `cozy.lilac`), ad, alt yazı, sağda saat; satırlar arasında ince çizgi. Öğünün fotoğrafı varsa simge yerine küçük fotoğraf (bugünkü kart da gösteriyor, kaybolmasın). Alt yazı: kalori ve varsa HP skoru. Hiç kayıt yoksa `feedEmpty` ve `feed-scan-food`; yalnız bugün boşsa metin var, düğme yok.
- [ ] **Step 4:** `flutter gen-l10n`, `flutter analyze`, `flutter test` — Beklenen: temiz, tümü PASS.
- [ ] **Step 5:** Commit: `feat(feed): group records into day cards`

### Task 8: Ekranda doğrulama

- [ ] **Step 1:** `grep -rnE "MealLogScreen|HistoryScreen|FavoritesScreen|WeightCard|ActivityCard|FeedSummaryStrip|CaloriePeriod.day" lib test` — Beklenen: çıktı yok.
- [ ] **Step 2:** Emülatörde Akışım, Trendler, Tüm öğünler, Ürünler için ekran görüntüsü: tr açık, tr koyu, ar açık, küçük ekran (360x640 dp). Taşma, okunmayan yazı ve yanlış yön yok.
- [ ] **Step 3:** Emülatörde: öğün ekle → Akışım, Trendler ve Tüm öğünler'de görün; sil → üçünden de gitsin. Su ekle → Trendler'deki ortalama değişsin. Hedefi 20 yap → bardaklar tek satır.
- [ ] **Step 4:** Eski işlevleri tek tek bul: PDF rapor, besin rehberi, alışveriş listesi, karşılaştırma, sahte ürün uyarısı, sağlık bağlantısını kesme, kilo ekleme, haftalık özet paylaşımı, eşitleme uyarısı.
- [ ] **Step 5:** `graphify update .`; bulunan hatalar kendi commit'iyle düzeltilir. Doğrulanamayan her şey rapora yazılır.
