# Sağlık Verileri Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Adım/kalori geçmişi, uyku, dinlenik nabız, antrenman ve HRV telefondan okunup Akışım ve Trendler'de gösterilir.

**Architecture:** `lib/features/activity` üç katmana ayrılır: saf kurallar (`health_rules.dart`), `health` paketini saran okuma servisi (`HealthDataService`), sağlayıcılar. Akışım son 30 günün tek okumasını (`recentHealthProvider`), Trendler seçili dönemin okumasını kullanır. Hiçbir şey saklanmaz.

**Tech Stack:** Flutter, Riverpod 3, `health` 13.3.1 (yükseltilmez), SharedPreferences, ARB l10n, mocktail.

**Spec:** `docs/superpowers/specs/2026-12-28-health-data-design.md`

## Global Constraints

- Dal `feat/health-data`. Push, PR, `main`'e birleştirme yok.
- Asla commit'lenmez: `pubspec.lock`, `CLAUDE.md`, `.claude/settings.json`. Dosyalar tek tek eklenir. Commit sonu: `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.
- Yeni paket, veritabanı veya sunucu değişikliği yok.
- Sağlık değeri veritabanına, sunucuya, analitiğe, Sentry'ye, reklama, yapay zekâya, PDF'e yazılmaz. Hata günlüğüne yalnız `e.runtimeType` yazılır.
- Yakılan kalori hiçbir hedefe veya gün toplamına eklenmez.
- Metinler altı dilde birlikte (tr, en, es, pt, ar, zh). "İyi/kötü", "normal", "riskli" gibi söz yok. Kilo okunmaz.
- Aynı anda tek `flutter test` süreci. Uzun çıktı dosyaya yazılır, sonu okunur.
- `health` paketi kayıtları Android'de Logcat'e yazar; bu paketin davranışıdır, dokunulmaz.

## Review Focus

1. İzin sonradan telefon ayarından kaldırılır: değer sessizce kalkar, diğerleri kalır (Task 2).
2. Android 13 ve altında Health Connect kurulu değildir; paket `UnsupportedError` atar: çökme yok (Task 2).
3. Gece yarısını aşan antrenman bittiği günde, tek satır görünür (Task 4).
4. 360 px ekran, 1,3× yazı ve uzun dilde Bugün kartı ve grafik düğmeleri taşmaz (Task 4, 5).
5. Arapçada çizgi grafiğin noktaları gün etiketleriyle aynı yönde akar (Task 5).

---

### Task 1: Veri türleri ve saf kurallar

**Files:**
- Create: `lib/features/activity/domain/health_data.dart`, `lib/features/activity/domain/health_rules.dart`
- Test: `test/features/activity/health_rules_test.dart`

**Interfaces — Produces:**

```dart
// health_data.dart
enum HealthMetric { steps, activeKcal, sleep, restingHeartRate, hrv }
enum WorkoutKind { walking, running, cycling, swimming, hiking, strength, yoga, other }
class Workout { final WorkoutKind kind; final DateTime start, end; final double? distanceMeters; final int? kcal; Duration get duration; }
typedef DailyValues = Map<DateTime, double>; // anahtar: yerel gün başı; uyku dakika
enum SleepKind { asleep, awake, session }
typedef SleepSpan = ({DateTime start, DateTime end, SleepKind kind});
typedef DaySpan = ({DateTime start, DateTime end, Duration step});
class RecentHealth { final Map<HealthMetric, DailyValues> daily; final List<Workout> workouts; bool get isEmpty; bool has(HealthMetric m); }

// health_rules.dart
DateTime dayOf(DateTime t);
List<DaySpan> daySpans(DateTime from, DateTime to, {Duration Function(DateTime day)? dayLength});
DailyValues dailyTotals(Iterable<({DateTime start, DateTime end, double value})> buckets);
DailyValues latestPerDay(Iterable<({DateTime at, double value})> points);
DailyValues averagePerDay(Iterable<({DateTime at, double value})> points);
DailyValues sleepMinutesByDay(Iterable<SleepSpan> spans);
List<Workout> mergeWorkouts(Iterable<Workout> workouts);
double? periodAverage(HealthMetric metric, DailyValues values, DateTime now);
List<double?> healthBuckets(HealthMetric metric, CaloriePeriod period, DateTime start, DailyValues values, DateTime now);
({DateTime day, double value})? recentRestingHeartRate(DailyValues values, DateTime now);
```

Kurallar:
- `daySpans`: art arda 24 saatlik günler tek aralık (`step` 24 saat). 23/25 saatlik gün kendi aralığıdır, `step` o günün gerçek süresi. `to` gün ortasındaysa son aralık orada biter. `dayLength` yalnız test için; varsayılan, ardışık gün başları arasındaki farktır.
- `dailyTotals`: gün anahtarı kovanın **orta noktasından** alınır; `value <= 0` atılır (paket "kayıt yok" için 0 döndürüyor).
- `sleepMinutesByDay`: gün = bitiş anı; 18.00'den sonra biten ertesi güne, tam 18.00 o güne yazılır. `asleep` aralıklarının birleşimi alınır. `session` yalnız hiçbir `asleep` ile çakışmıyorsa, içindeki `awake` çıkarılarak eklenir. Birleşim alındığı için çakışma iki kez sayılmaz.
- `mergeWorkouts`: aynı `kind` ve çakışan saat → süresi uzun olan kalır. Sonuç bitişe göre yeniden eskiye.
- `periodAverage`: `steps` ve `activeKcal` için bugün dışarıda; değer kalmazsa `null`.
- `healthBuckets`: hafta 7, ay ayın gün sayısı, yıl 12 (ayın `periodAverage`'ı). Hafta ve ayda bugün gösterilir. Kayıt yoksa `null`, asla 0.
- `recentRestingHeartRate`: bugün, dün veya önceki günün en yenisi; daha eskiyse `null`.

- [ ] **Step 1: Testleri yaz** (her madde ayrı `test`)

```dart
// daySpans
expect(daySpans(DateTime(2026,12,1), DateTime(2026,12,4)), [(start: DateTime(2026,12,1), end: DateTime(2026,12,4), step: const Duration(hours: 24))]);
// dayLength: 2 Aralık 23 saat → 3 aralık, ortadakinin step'i 23 saat
// dailyTotals: 0 atılır; 23.00–22.00 kovası orta noktasındaki güne yazılır
// uyku
sleep([asleep(26,'23:00', 27,'07:00')])[DateTime(2026,12,27)] == 480
// iki kaynak 23–07 ve 23:30–07:30 asleep → 510, 960 değil
// asleep 23–03 ve 03:20–07, awake 03–03:20 → 460
// session 23–07 + awake 03–03:30, asleep yok → 450
// session 22–08 (telefon) + asleep 23–07 (saat) → 480
// 13–14 şekerleme aynı güne eklenir; 18:30'da biten ertesi güne; tam 18:00 aynı güne
// mergeWorkouts: koşu 18:00–18:32 ve 18:01–18:30 → 1 kayıt, 32 dk; koşu + yoga çakışması → 2 kayıt
// periodAverage(steps): dün 8000, bugün 1000 → 8000; yalnız bugün → null
// periodAverage(sleep): bugün dahil
// healthBuckets: hafta 7 eleman, kayıtsız gün null; yıl 12 eleman; Şubat 2027 28 eleman
// recentRestingHeartRate: dün 58 → (dün, 58); 3 gün önce → null
```

- [ ] **Step 2:** `flutter test test/features/activity/health_rules_test.dart` → FAIL (dosya/işlev yok).
- [ ] **Step 3:** İki dosyayı yaz. `CaloriePeriod` `calorie_chart_data.dart`'tan alınır.
- [ ] **Step 4:** Aynı komut → PASS.
- [ ] **Step 5: Commit** — `feat(health): daily rules for sleep, pulse and workouts`

### Task 2: Okuma servisi ve izin tanımları

**Files:**
- Create: `lib/features/activity/data/health_data_service.dart`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Test: `test/features/activity/health_data_service_test.dart`

**Interfaces — Consumes:** Task 1'in tamamı. **Produces:**

```dart
abstract interface class HealthDataService {
  /// Sistem iznini açar. En az bir veri okunabiliyorsa true.
  Future<bool> requestAccess();
  /// Android'de kesin eksik izin var mı; iPhone'da bilinemez, hep false.
  Future<bool> hasMissingAccess();
  Future<DailyValues> readDaily(HealthMetric metric, DateTime from, DateTime to);
  Future<List<Workout>> readWorkouts(DateTime from, DateTime to);
}
class DeviceHealthDataService implements HealthDataService {
  DeviceHealthDataService({Health? health, bool? isAndroid}); // varsayılan Platform.isAndroid
}
```

| Veri | Android okuma | iPhone okuma | İzin isteği (Android / iPhone) |
|---|---|---|---|
| steps, activeKcal | `getHealthIntervalDataFromTypes`, her `daySpans` aralığı için, `interval: step.inSeconds` | aynı | `STEPS`, `ACTIVE_ENERGY_BURNED` |
| sleep | session: `SLEEP_SESSION`; asleep: `SLEEP_ASLEEP/LIGHT/DEEP/REM`; awake: `SLEEP_AWAKE/AWAKE_IN_BED/OUT_OF_BED` | asleep: `SLEEP_ASLEEP/LIGHT/DEEP/REM` | `SLEEP_SESSION` / `SLEEP_ASLEEP` |
| restingHeartRate | `RESTING_HEART_RATE` → `latestPerDay` | aynı | aynı |
| hrv | `HEART_RATE_VARIABILITY_RMSSD` → `averagePerDay` | `..._SDNN` | aynı |
| antrenman | `WORKOUT` → `mergeWorkouts` | aynı | `WORKOUT`, `DISTANCE_DELTA`, `TOTAL_CALORIES_BURNED` / `WORKOUT` |

- İzin listesi iki sabit grupta durur: `basic` (hareket, uyku, nabız) ve `extended` (antrenman, HRV). İkinci grubu sürümden çıkarmak = sabiti boşaltmak + manifest'in ikinci bloğunu silmek.
- Uyku okuması `from`'dan önceki gün 18.00'de başlar; sonuç `[from, to)` günlerine kırpılır.
- Aralık sorgusunun sonucu da `[from, to)` günlerine kırpılır: iPhone bitiş anındaki fazladan günü döndürebilir.
- Her okuma önce `_canRead` (kesin `false` ret sayılır, `null` okunur). Antrenman Android'de `STEPS` iznini de ister, çünkü paket adımı da okuyor.
- Her hata yakalanır: günlük `{}`, antrenman `[]`. `Error` türleri de (`UnsupportedError`) yakalanır.
- `requestAccess`: istek `true` döndüyse ya da ardından herhangi bir tür için `hasPermissions == true` ise `true`.
- Tür eşleme: `RUNNING*`→running, `WALKING*`→walking, `BIKING*`→cycling, `SWIMMING*`→swimming, `HIKING`→hiking, `*STRENGTH_TRAINING`/`WEIGHTLIFTING`→strength, `YOGA`→yoga, kalan→other. Mesafe/kalori 0 ise `null`.

- [ ] **Step 1: Testleri yaz** (`_MockHealth extends Mock implements Health`; mevcut `health_activity_service_test.dart` kalıbı)
  - iPhone: `hasPermissions` null dönse de adım okunur.
  - Android: yalnız `STEPS` izni varken `readDaily(steps)` dolu, `readDaily(sleep)` `{}`.
  - Android: `WORKOUT` izni var, `DISTANCE_DELTA` yok → `[]` ve `getHealthDataFromTypes` hiç çağrılmaz.
  - `hasPermissions` `UnsupportedError` atınca `readDaily` `{}`, `requestAccess` `false`.
  - `readDaily(activeKcal)` iki ham kaydı toplamaz, aralık sorgusunun değerini verir (`verifyNever(getHealthDataFromTypes)`).
  - Aralık sorgusu `to` gününe ait fazladan kova döndürürse sonuçta yer almaz.
  - Uyku sorgusunun `startTime`'ı `from`'dan önceki gün 18.00.
  - Android HRV `RMSSD`, iPhone `SDNN` sorgular; hiçbir sorgu `WEIGHT` içermez.
  - `requestAccess` listesi Android'de tam 8 tür, iPhone'da 6 tür.
  - `hasMissingAccess`: Android'de bir tür `false` → true; iPhone → false.
- [ ] **Step 2:** `flutter test test/features/activity/health_data_service_test.dart` → FAIL.
- [ ] **Step 3:** Servisi yaz.
- [ ] **Step 4:** Manifest'e, mevcut iki sağlık izninin altına iki yorumlu blok ekle: `READ_SLEEP`, `READ_RESTING_HEART_RATE` / `READ_EXERCISE`, `READ_DISTANCE`, `READ_TOTAL_CALORIES_BURNED`, `READ_HEART_RATE_VARIABILITY` (önek `android.permission.health.`).
- [ ] **Step 5:** Test → PASS; `flutter analyze` → 0.
- [ ] **Step 6: Commit** — `feat(health): read sleep, pulse, hrv and workouts`

### Task 3: Sağlayıcılar, izin penceresi, bir kerelik öneri

**Files:**
- Modify: `lib/features/activity/data/activity_settings_store.dart`, `.../providers/activity_provider.dart`, `.../widgets/activity_row.dart`, `lib/features/app_shell/app_shell_screen.dart`, `lib/features/feed/presentation/screens/feed_screen.dart`, altı `lib/l10n/app_*.arb`
- Create: `lib/features/activity/presentation/widgets/health_access_sheet.dart`
- Delete: `lib/features/activity/data/health_activity_service.dart`, `lib/features/activity/domain/daily_activity.dart`, `test/features/activity/health_activity_service_test.dart`
- Test: `test/features/activity/activity_row_test.dart`, `test/features/activity/health_providers_test.dart`

**Interfaces — Produces:**

```dart
// ActivitySettingsStore: int get accessVersion; bool get offerDismissed; setAccessVersion(int); dismissOffer();
//   anahtarlar 'activity_health_access_version', 'activity_health_offer_dismissed' → `keys` listesine de girer
const currentHealthAccess = 2; // 1 = yalnız adım ve kalori
final healthDataServiceProvider = Provider<HealthDataService>(...);
final recentHealthProvider = FutureProvider<RecentHealth?>(...);     // bağlı değilse null; bugün dahil 30 gün
final healthOfferVisibleProvider = Provider<bool>(...);              // bağlı && version<2 && !dismissed
final healthMissingAccessProvider = FutureProvider<bool>(...);
final periodHealthProvider = FutureProvider.family<DailyValues, HealthMetric>(...);
final periodWorkoutsProvider = FutureProvider<List<Workout>>(...);
void refreshHealth(void Function(ProviderOrFamily) invalidate);
Future<bool> showHealthAccessSheet(BuildContext context);            // Devam → true
// ActivityController: connect(), addAccess(), dismissOffer(), disconnect(), refresh()
```

- `todayActivityProvider` kalkar; adım ve kalori `recentHealthProvider`'dan gelir. Beş veri ve antrenman `Future.wait` ile birlikte okunur.
- Dönem sağlayıcıları `trendsRangeProvider`'ı izler, bitişi `activityClockProvider` anına kırpar; bağlı değilse veya aralık boşsa `{}` / `[]`.
- `refreshHealth` dördünü geçersiz kılar. Çağıranlar: AppShell `onResume`, Akışım yenileme, `ActivityController`.
- "Bağla" ve "Ekle": önce `showHealthAccessSheet`, `true` ise sistem izni. "Şimdi değil" hiçbir şey değiştirmez.
- Başarılı `connect` ve her `addAccess` sonunda `accessVersion = 2`; başarısız `connect` hiçbir şey yazmaz. `addAccess` reddedilse de bağlantı kesilmez.
- İzin sonrası Android'de `hasMissingAccess` true ise `healthPermissionHint` gösterilir. iPhone ve başarısız ilk bağlantıda mevcut `activityConnectFailed`.
- ⋯ menüsünde `healthAddMore`, `accessVersion<2` veya eksik izin varken görünür.

ARB anahtarları (tr / en; es, pt, ar, zh aynı anlamla çevrilir):

| Anahtar | tr | en |
|---|---|---|
| `healthAccessTitle` | Neleri okuyacağız? | What will we read? |
| `healthAccessActivity` | Adım ve aktif kalori | Steps and active calories |
| `healthAccessSleep` | Uyku süresi | Sleep duration |
| `healthAccessHeart` | Dinlenik nabız ve HRV | Resting heart rate and HRV |
| `healthAccessWorkouts` | Antrenman: tür, süre, mesafe, kalori | Workouts: type, duration, distance, calories |
| `healthAccessPrivacy` | Yalnız okunur ve telefonunda kalır. Sunucuya, reklama veya yapay zekâya gitmez. İstemediğini sonraki ekranda kapatabilirsin. | Read only, and it stays on your phone. It never goes to our server, to ads or to AI. You can turn off anything on the next screen. |
| `healthContinue` / `healthNotNow` | Devam / Şimdi değil | Continue / Not now |
| `healthOffer` | Uyku, nabız ve antrenmanı da göster | Also show sleep, heart rate and workouts |
| `healthOfferAdd` / `healthOfferDismiss` | Ekle / Kapat | Add / Dismiss |
| `healthAddMore` | Uyku, nabız ve antrenmanı ekle | Add sleep, heart rate and workouts |
| `healthPermissionHint` | Eksik izinleri telefon ayarlarında Health Connect › NutriLens'ten açabilirsin. | You can turn on missing permissions in phone settings under Health Connect › NutriLens. |

`activityConnectBody` güncellenir: "Adım, uyku, nabız ve antrenmanı cihazından salt okuma ile gör." / "See steps, sleep, heart rate and workouts from your device (read-only)."

- [ ] **Step 1: Testleri yaz**
  - Bağlı değilken `recentHealthProvider` null, servis hiç çağrılmaz.
  - Uyku okuması `{}` dönse de adım gelir.
  - "Bağla" → pencere görünür, `requestAccess` çağrılmamış; "Şimdi değil" → hâlâ bağlı değil; "Devam" → bağlı.
  - Eski kullanıcı (`connected=true`, version yok): öneri satırı görünür; "Kapat" sonrası ve yeniden kurulan widget'ta görünmez; menüde `healthAddMore` durur.
  - Yeni bağlanan kullanıcı öneriyi görmez.
  - "Ekle" + ret (`requestAccess=false`): bağlantı sürer, adım görünür.
  - Android'de eksik izin → `healthPermissionHint` (`debugDefaultTargetPlatformOverride`, test sonunda sıfırlanır).
  - `ActivitySettingsStore.keys` üç anahtarı içerir.
  - Mevcut "kalori hedefi değişmez" beklentisi korunur.
- [ ] **Step 2:** `flutter test test/features/activity` → FAIL.
- [ ] **Step 3:** ARB'leri yaz, `flutter gen-l10n`; sağlayıcıları, pencereyi ve satırı yaz; eski dosyaları sil. `grep -rn "todayActivityProvider\|DailyActivity\|HealthActivityService" lib test` boş dönmeli.
- [ ] **Step 4:** `flutter test test/features/activity test/features/feed test/features/profile` → PASS; `flutter analyze` → 0.
- [ ] **Step 5: Commit** — `feat(health): ask for new access with an explanation`

### Task 4: Akışım

**Files:**
- Modify: `lib/features/activity/presentation/widgets/activity_row.dart`, `lib/features/feed/domain/feed_item.dart`, `.../providers/feed_provider.dart`, `.../widgets/feed_tile.dart`, altı ARB
- Create: `lib/features/activity/presentation/health_display.dart`
- Test: `test/features/activity/activity_row_test.dart`, `test/features/feed/feed_item_test.dart`, `test/features/feed/feed_screen_test.dart`

**Interfaces — Consumes:** `recentHealthProvider`, `recentRestingHeartRate`, `Workout`. **Produces:**

```dart
// health_display.dart
String formatHealthDuration(AppLocalizations l10n, Duration d); // 432 dk → "7 sa 12 dk", 32 dk → "32 dk"
String workoutName(AppLocalizations l10n, WorkoutKind kind);
String formatDistance(BuildContext context, double meters);      // 5240 → "5,2 km"
String workoutDetail(BuildContext context, Workout w);            // "32 dk · 5,2 km · 290 kcal", olmayan parça yok
// feed_item.dart
final class WorkoutFeedItem extends FeedItem { final Workout workout; /* at => workout.end */ }
// buildFeed(... , List<Workout> workouts = const [])
```

- Bugün kartı: adım/kalori altında ikinci satır. Uyku = bugünün anahtarı; nabız = `recentRestingHeartRate`, bugün değilse etiketin yanında `dayLabel`. Biri varsa yalnız o; ikisi de yoksa satır yok.
- `feedProvider` sağlık verisini **beklemez**: `ref.watch(recentHealthProvider).value?.workouts ?? const []`.
- Antrenman satırı `cozy.mint`, `Icons.directions_run_rounded`; `_Row.onTap` null olabilir hale gelir. `feedDayCalories` değişmez.

ARB (tr / en): `healthDurationHm` "{h} sa {m} dk" / "{h} h {m} min"; `healthDurationM` "{m} dk" / "{m} min"; `healthDistanceKm` "{km} km"; `healthSleepLabel` "Dün gece uyku" / "Last night's sleep"; `healthRestingLabel` "Dinlenik nabız" / "Resting heart rate"; `healthBpm` "{n} atım/dk" / "{n} bpm"; `workoutWalking…workoutOther` Yürüyüş, Koşu, Bisiklet, Yüzme, Doğa yürüyüşü, Kuvvet, Yoga, Antrenman / Walk, Run, Ride, Swim, Hike, Strength, Yoga, Workout.

- [ ] **Step 1: Testleri yaz**
  - Uyku 432 dk, nabız 58 → "7 sa 12 dk", "58 atım/dk" görünür. Yalnız nabız → uyku etiketi yok. İkisi yok → iki etiket de yok.
  - Dünkü nabız → etiket yanında "Dün".
  - `buildFeed`: 23.30–00.20 koşusu ertesi günün kartında, tek öğe; 31 gün önceki yok.
  - Gün toplamı antrenman kalorisini içermez (öğün 400 + koşu 290 → 400).
  - Sağlık okuması hiç bitmezken (`Completer`) öğünler görünür.
  - Mesafesi olmayan antrenman "45 dk · 210 kcal".
  - 360×800, 1,3× yazı, `es` ve `ar`: `tester.takeException()` null.
- [ ] **Step 2:** `flutter test test/features/activity test/features/feed` → FAIL.
- [ ] **Step 3:** Uygula. **Step 4:** Aynı komut → PASS; analyze 0.
- [ ] **Step 5: Commit** — `feat(feed): show sleep, resting heart rate and workouts`

### Task 5: Trendler

**Files:**
- Create: `lib/features/activity/presentation/widgets/health_chart.dart`, `.../health_trend_card.dart`, `.../workout_summary_card.dart`, `lib/features/meals/presentation/chart_labels.dart`
- Modify: `lib/features/meals/presentation/widgets/calorie_stacked_bar_chart.dart`, `lib/features/trends/presentation/screens/trends_screen.dart`, altı ARB
- Test: `test/features/activity/health_trend_card_test.dart`, `test/features/trends/trends_screen_test.dart`

**Interfaces — Consumes:** `periodHealthProvider`, `periodWorkoutsProvider`, `healthBuckets`, `periodAverage`, Task 4 biçimleyicileri. **Produces:**

```dart
String chartLabel(BuildContext context, CaloriePeriod period, DateTime start, int index); // _labelFor'dan taşınır
class HealthChart extends StatelessWidget { final List<double?> values; final bool line; final CaloriePeriod period; final DateTime start; final Color color; final String semanticsLabel; }
final healthTrendMetricProvider = StateProvider<HealthMetric>((_) => HealthMetric.steps);
class HealthTrendCard / WorkoutSummaryCard extends ConsumerWidget
```

- Yer: su/kilo satırının altı, haftalık özetin üstü. Bağlı değilse tek `HealthConnectCard` (mevcut `_ConnectRow`, kart içinde).
- Düğmeler `ChoiceChip`, `Wrap` içinde; `recentHealth.has(metric)` olmayan gizlenir. Seçili olan gizlenirse ilk görünen seçilir. Hiçbiri yoksa kart `healthNoData` metnini gösterir.
- Çubuk 0'dan başlar. Çizgi ekseni en küçük/en büyük değer ±%10; `null` çizgiyi böler; tek nokta da görünür. RTL'de x ekseni ters çevrilir.
- `.when(skipLoadingOnReload: true)`; dönem değişince kart yüksekliği zıplamaz.
- Değer: adım "7.180", kalori "320 kcal", uyku süre, nabız "59 atım/dk", HRV "45 ms". Alt yazı `calorieCardAverageDaily`.
- Notlar: adım `healthTodayExcluded`; kalori `activityNotAddedNote`; uyku `healthSleepNote`; nabız `healthInfoOnly`; HRV `healthHrvNote(ölçüm)`, ölçüm Android'de RMSSD, iPhone'da SDNN.
- Boş dönem: `trendsNoRecord`. Android'de dönem bitişi 30 günden eskiyse `healthTooOld`.
- Antrenman kartı: sayı, toplam süre, varsa toplam mesafe. Dönemde yoksa ama son 30 günde varsa `trendsNoRecord`; ikisinde de yoksa kart yok.

ARB (tr / en): `healthTrendTitle` "Hareket ve sağlık" / "Activity and health"; `healthChipSteps/Calories/Sleep/Pulse/Hrv` Adım, Kalori, Uyku, Nabız, HRV / Steps, Calories, Sleep, Pulse, HRV; `healthMs` "{n} ms"; `healthTodayExcluded` "Bugün ortalamaya girmez, gün bitmedi." / "Today is not in the average; the day isn't over."; `healthSleepNote` "Gece, uyandığın güne yazılır." / "A night counts toward the day you woke up."; `healthInfoOnly` "Bilgi amaçlıdır, tıbbi değerlendirme değildir." / "For information only, not a medical assessment."; `healthHrvNote` "{measure} ölçümü. Yalnız kendi geçmişinle karşılaştır." / "{measure} reading. Compare it only with your own history."; `healthTooOld` "Daha eski veri okunamıyor." / "Older data can't be read."; `healthNoData` "Okunabilen veri yok. İzin verilmemiş ya da telefonunda kayıt olmayabilir." / "No readable data. Access may be off, or your phone has no records."; `healthWorkoutCount` çoğul: "{n} antrenman" / "1 workout", "{n} workouts" (ar altı biçim).

- [ ] **Step 1: Testleri yaz**
  - Uyku düğmesine basınca ortalama "7 sa 14 dk" ve `healthSleepNote`.
  - Son 30 günde HRV yokken HRV düğmesi yok; dönemde yok ama son 30 günde varsa düğme var, `trendsNoRecord` yazar.
  - Yalnız bugün adım varsa "–" ve `healthTodayExcluded`.
  - Android, 3 ay önce → `healthTooOld`; iPhone'da → `trendsNoRecord`.
  - Android notunda RMSSD, iPhone'da SDNN.
  - 3 antrenman, toplam 108 dk, 11,4 km → "3 antrenman", "1 sa 48 dk · 11,4 km".
  - Bağlı değilken tek "Bağla" kartı; grafik yok.
  - `HealthChart` çizgi: LTR'de ilk noktanın x'i son noktadan küçük, RTL'de büyük (nokta konumunu veren saf `chartX(index, count, width, rtl)` üzerinden).
  - 360×800, 1,3× yazı, `tr`/`es`/`ar`: taşma yok.
  - Mevcut kalori grafiği testleri değişmeden geçer.
- [ ] **Step 2:** `flutter test test/features/activity test/features/trends` → FAIL.
- [ ] **Step 3:** Uygula. **Step 4:** `flutter test test/features/activity test/features/trends test/features/meals` → PASS; analyze 0.
- [ ] **Step 5: Commit** — `feat(trends): chart health data and sum up workouts`

### Task 6: İzin metinleri, gizlilik, mağaza taslağı

**Files:**
- Modify: `ios/Runner/Info.plist` (iki Health metni), `docs/privacy.html` (tr ve en satırı)
- Create: `docs/release/health-data-store-texts.md`

- `NSHealthShareUsageDescription`: "NutriLens adım, aktif kalori, uyku, dinlenik nabız, kalp atış hızı değişkenliği (HRV) ve antrenman verilerinizi yalnızca size göstermek için okur. Veriler telefonunuzda kalır."
- `NSHealthUpdateUsageDescription`: "NutriLens Sağlık uygulamasına veri yazmaz; verilerinizi yalnızca göstermek için okur."
- Gizlilik satırı aynı altı veriyi sayar; "sunucumuza, reklama veya yapay zekâya gönderilmez" cümlesi kalır.
- Mağaza dosyası: Play beyanı (işaretlenecek özellikler: Activity and fitness, Sleep management; sekiz izin için birer gerekçe: hangi ekran, hangi fayda), App Review notu (en), Veri güvenliği notu, "yayından önce" listesi: 1.5.7 Play sonucu, gizlilik sayfası canlıda, gerçek telefon karşılaştırması, `extended` grubunu çıkarma adımları.

- [ ] **Step 1:** Metinleri yaz.
- [ ] **Step 2:** Karşılaştır: manifest'teki `permission.health.` satırlarının her biri mağaza dosyasında tam bir gerekçeyle geçer (8/8); `python -c "import plistlib;plistlib.load(open('ios/Runner/Info.plist','rb'))"` hatasız.
- [ ] **Step 3: Commit** — `docs(health): permission, privacy and store texts`

## Kapanış: tüm testler ve emülatör

- [ ] `flutter test`, tek süreç, çıktı oturumun geçici klasörüne → hepsi geçer (öncesi 1542); `flutter analyze` → 0; `graphify update .`
- [ ] Emülatör `Pixel_10a`, debug derleme. Örnek veri: `WRITE_*` izinleri `android/app/src/debug/AndroidManifest.xml`'e **geçici** eklenir, geçici bir giriş dosyası `health` paketiyle yazar: 30 gün adım/kalori, 7 gece uyku (biri evresiz, ikisi çakışan), nabız, HRV, 4 antrenman (biri gece yarısını aşan). İkisi de iş bitince geri alınır; `git status` ile doğrulanır.
- [ ] Görülür ve ekran görüntüsü alınır: izin penceresi → sistem izni; Bugün kartı; antrenman satırı; Trendler'de beş düğme ve Hafta/Ay/Yıl; izin birini kapatınca diğerleri kalır; Yıl görünümü Android'in 30 gün sınırında hata vermez; koyu tema; Arapça; 360×640.
- [ ] Emülatördeki eski uygulama verisi, dokunmadan önce `nutrilens.sqlite`, `-wal`, `-shm` birlikte yedeklenir.
- [ ] Bağımsız inceleme (superpowers:executing-plans "Final Review").

**Bu planla doğrulanamaz:** iPhone okuması, gerçek saat verisi, mağaza onayı. Sonuç raporunda "doğrulanmadı" yazılır.
