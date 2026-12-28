# Sağlık verileri: mağaza metinleri ve yayın öncesi liste

> Uyku, dinlenik nabız, antrenman ve HRV'yi içeren ilk sürüm için. Taslaktır; sürüm notu değildir.

## Yayından önce

- [ ] 1.5.7'nin Play inceleme sonucu geldi. Yalnız adım ve kalori isteyen o sürüm reddedildiyse önce nedeni çözülür.
- [ ] `docs/privacy.html` canlı sayfada yeni verileri sayıyor.
- [ ] Bir Android telefonda ve bir iPhone + saatte altı değer (adım, kalori, uyku, nabız, HRV, antrenman) telefonun kendi sağlık uygulamasıyla karşılaştırıldı.
- [ ] Play Console: AAB yüklendikten sonra açılan **Health apps** formu aşağıdaki tabloyla yeniden dolduruldu.
- [ ] App Store Connect: inceleme notu eklendi.

## Play: Health apps beyanı

**İşaretlenecek özellikler:** Activity and fitness · Sleep management

| İzin | Ekran | Gerekçe (forma yapıştırılır) |
|---|---|---|
| `READ_STEPS` | Feed, Trends | Shows the user's step count for today and a daily chart for the chosen week, month or year. |
| `READ_ACTIVE_CALORIES_BURNED` | Feed, Trends | Shows active calories burned today and a daily chart. They are never added to the food budget. |
| `READ_SLEEP` | Feed, Trends | Shows how long the user slept last night and a daily chart, next to their eating log. Only duration is shown, no sleep stages. |
| `READ_RESTING_HEART_RATE` | Feed, Trends | Shows the latest resting heart rate and how it changed over time. No medical interpretation is given. |
| `READ_EXERCISE` | Feed, Trends | Lists the user's workouts in their daily log and sums up their number and duration for the chosen period. |
| `READ_DISTANCE` | Feed, Trends | Shows the distance of each workout and the total distance of the chosen period. |
| `READ_TOTAL_CALORIES_BURNED` | Feed | Shows the calories of each workout in the daily log. |
| `READ_HEART_RATE_VARIABILITY` | Trends | Shows a daily chart of the user's own heart rate variability. No medical interpretation is given. |

**Ortak cümle:** All health data is read only, shown on the device, and never stored by the app, sent to a server, shared, sold, or used for ads or AI. The user can disconnect at any time.

`ACTIVITY_RECOGNITION` beyanı 1.5.7'dekiyle aynıdır: `v1.5.7-store-texts.md`.

## Play: Veri güvenliği formu

Google'ın tanımında yalnız cihazda işlenip dışarı gönderilmeyen veri "toplanan veri" değildir. Bu yüzden sağlık verisi satırı değişmez: **toplanmıyor, paylaşılmıyor.**

## App Review notu (EN)

```text
HealthKit: NutriLens asks for read-only access to steps, active energy, sleep, resting heart rate, heart rate variability (SDNN) and workouts.

Where to find it: Feed tab > Today card > "Connect". A screen names each kind of data before the system permission sheet opens. Today's values then appear on the Today card, workouts in the daily log below it, and charts in the Trends tab under "Activity and health".

The data is shown on the device only. It is never written back, stored by the app, sent to a server, shared, or used for advertising or AI. Burned calories are never added to the food budget. The app gives no medical interpretation. The user can disconnect from the "..." menu on the same card.
```

## Antrenman ve HRV'yi sürümden çıkarmak gerekirse

Uyku ve dinlenik nabız kalır, izin sayısı sekizden dörde iner.

1. `health_data_service.dart`: `_extendedTypes` boş liste olur.
2. `AndroidManifest.xml`: açıklama satırının altındaki dört izin silinir (`READ_EXERCISE`, `READ_DISTANCE`, `READ_TOTAL_CALORIES_BURNED`, `READ_HEART_RATE_VARIABILITY`).
3. İzin penceresindeki antrenman satırı ve metinlerdeki "HRV" ile "antrenman" sözleri altı dilde kaldırılır: `healthAccessHeart`, `healthAccessWorkouts`, `healthOffer`, `healthAddMore`, `activityConnectBody`.
4. `Info.plist`, `docs/privacy.html` ve bu dosyadaki tablo aynı şekilde kısaltılır.

Ekranlara dokunmak gerekmez: verisi olmayan düğme, satır ve kart zaten görünmez.
