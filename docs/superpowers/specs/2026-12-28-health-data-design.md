# Sağlık verileri: hareket geçmişi, uyku, nabız, antrenman, HRV — kısa tasarım

Tarih: 2026-12-28 · Durum: **onaylandı** (Fatih, 2026-12-28) · Dal: `feat/health-data`
Önceki notlar: `2026-12-27-today-screen-design.md` (aşama 4), `2026-12-27-trends-tab-design.md`.

## Neden
Yeme düzeninin yanında uyku, hareket ve nabız da görünsün. Kural aynı: **bugün Akışım'da, geçmiş Trendler'de.**
Veri telefondan yalnız okunur, bilgi olarak gösterilir; yorum, puan ve sağlık tavsiyesi yok.

## Yaklaşımlar
| | Ne | Bedeli | Sonuç |
|---|---|---|---|
| A | Bugün kartına iki değer, Trendler'de seçmeli tek grafik, antrenman kayıtlarda | Aynı anda tek veri görünür | **Seçildi (Fatih)** |
| B | Trendler'de her veri için ayrı kart ve ayrıntı sayfası | Beş yeni sayfa, uzun ekran | Elendi |
| C | Ayrı "Sağlık" sekmesi | Altıncı sekme; tarama ortadan kayar | Elendi |

## Akışım
- **Bugün kartı:** adım ve aktif kalorinin altına uyku (dün gece) ve dinlenik nabız gelir.
  Verisi olmayan değer yer kaplamaz; ikisi de yoksa kart bugünkü gibi kalır.
- **Kayıtlar:** antrenman, bitiş saatiyle gün kartında yeşil satır olur (tür · süre · mesafe · kalori).
  Olmayan parça yazılmaz. Satıra dokununca bir şey açılmaz, uygulamadan silinemez.
- Gün başlığındaki kalori yalnız yenendir; antrenman kalorisi eklenmez veya çıkarılmaz.
- HRV Akışım'da görünmez.

## Trendler
Su ve kilonun altına iki kart gelir. Hafta · Ay · Yıl ve ileri/geri bunlar için de geçerlidir.
- **Hareket ve sağlık:** Adım · Kalori · Uyku · Nabız · HRV düğmeleri, tek grafik, dönem ortalaması.
  Adım, kalori ve uyku çubuk; nabız ve HRV çizgi. Yıl görünümünde aylık ortalama.
  Seçili dönemde verisi olmayan düğme kalır ve "Bu dönemde kayıt yok" yazar;
  son 30 günde hiç verisi olmayan düğme gizlenir.
- **Antrenman:** dönemdeki sayı, toplam süre, varsa toplam mesafe.
- Bağlı değilse iki kartın yerinde tek bir "Bağla" kartı durur.

## Veri kuralları
- **Adım, aktif kalori:** gün toplamını telefonun sağlık servisi hesaplar; telefon ve saat iki kez sayılmaz.
  Bugünkü aktif kalori de bu yola geçer (şimdi kayıtlar tek tek toplanıyor), iki ekran aynı sayıyı gösterir.
  Bugün, dönem ortalamasına girmez. Okunamayan gün 0 sayılmaz.
- **Uyku:** uyandığı güne yazılır (önceki gün 18.00 – o gün 18.00). Uyanık ve yalnız yatakta geçen süre sayılmaz.
  Çakışan kaynaklar birleştirilir, süre iki kez sayılmaz. Evre bilgisi yoksa oturum süresi kullanılır.
- **Dinlenik nabız:** günün son değeri. Bugün yoksa Akışım'da en çok 2 gün önceki değer, günü yazılarak.
- **HRV:** günün ortalaması, ms. iPhone SDNN, Android RMSSD verir; adı ekranda yazar, iki telefon karşılaştırılmaz.
- **Antrenman:** iki uygulama aynı türü çakışan saatlerde yazdıysa tek satır görünür (uzun olan).
- iPhone izin reddini söylemez; "izin yok" ile "veri yok" ayrılamaz, metin ikisini birden kapsar.
- Android ilk izinden en çok 30 gün öncesini verir. Eski dönemde "Daha eski veri okunamıyor" yazar.
- Bir veri okunamazsa yalnız o değer düşer, diğerleri görünür. Uygulama öne gelince veri yenilenir.

## İzin
- "Bağla" önce neyin okunacağını anlatan pencereyi, sonra sistem iznini açar. Kısmi izin geçerlidir.
- Adımı önceden bağlamış kişiye Bugün kartında bir kez "Uyku, nabız ve antrenmanı da göster" satırı çıkar;
  kapatınca dönmez. Aynı seçenek ⋯ menüsünde kalır. Uygulama kendiliğinden izin istemez.
- Android'de izin iki kez reddedilirse sistem penceresi açılmayabilir; Health Connect ayarlarına yönlendirilir.

| | Yeni izinler |
|---|---|
| Android | `READ_SLEEP`, `READ_RESTING_HEART_RATE`, `READ_EXERCISE`, `READ_DISTANCE`, `READ_TOTAL_CALORIES_BURNED`, `READ_HEART_RATE_VARIABILITY` |
| iPhone | Uyku, Dinlenik nabız, Antrenmanlar, HRV (yeni yetki dosyası gerekmez) |

`health` paketi antrenmanı okurken mesafe ve toplam kaloriyi de ister; biri eksikse antrenman boş döner.
Bu yüzden üçü birlikte istenir ve ikisi de ekranda gösterilir. Kişi birini kapatırsa antrenman görünmez;
⋯ menüsü eksik izni söyler.

## Gizlilik
- Yeni veri saklanmaz: uygulama veritabanına, sunucuya, analitiğe, hata kaydına, reklama, yapay zekâya ve PDF'e girmez.
- Bağlantı kesilince ekranlardan hemen kalkar.

## Mağaza (yayından önce)
- Play: sağlık beyanı altı yeni izin için yeniden doldurulur, "Sleep management" işaretlenir. Form, izinleri içeren
  AAB yüklenince açılır. Gerekçe metinleri bu dalda hazırlanır.
- iPhone: `NSHealthShareUsageDescription` ve `NSHealthUpdateUsageDescription` metinleri ve inceleme notu güncellenir.
- `docs/privacy.html` (tr + en) yeni verileri sayar; yayından önce canlıda olmalı.
- **Bekletme:** altı izin birden inceleme riskini artırır. Mağazaya gitmeden 1.5.7'nin Play sonucu kontrol edilir.

## Kapsam dışı
Kilo okuma, anlık nabız, tansiyon, kan şekeri, oksijen, adet, uyku evreleri, rota, 30 günden eski veri izni,
arka planda okuma, sağlık servisine yazma, nefes, kaygı/stres girişi, bildirim, sunucu ve veritabanı değişikliği.

## Kısıtlar
Altı dil birlikte (tr, en, es, pt, ar, zh), açık ve koyu tema. "İyi/kötü", "normal", "riskli" gibi sözler yok.

## Sıra (her adım ayrı commit)
1. Okuma katmanı ve veri kuralları → 2. İzin akışı → 3. Akışım → 4. Trendler → 5. İzin metinleri, gizlilik, mağaza taslağı.
Uyku/nabız ile antrenman/HRV izinleri ayrı gruplarda tutulur; gerekirse ikinci grup sürümden çıkarılabilir.

## Bitti sayılması için
- Veri kurallarının her biri testli: çakışan uyku, evresiz uyku, 18.00 sınırı, saat değişimi, kısmi izin,
  tek verinin okunamaması, çift antrenman, boş dönem. Tüm testler ve analiz temiz.
- Emülatörde Health Connect'e örnek veri yazılarak iki ekran; küçük ekran, Türkçe, Arapça ve koyu tema görülür.
- **Gerçek telefon şart:** bir iPhone + saat ve bir Android'de değerler Sağlık uygulamasıyla karşılaştırılır.
  Bu yapılmadan mağazaya gitmez.

## Fatih'in kararları (2026-12-28)
- İki paket birlikte: adım/kalori geçmişi, uyku, dinlenik nabız, antrenman, HRV. Kilo okunmaz. Push yok.

## Ajanın kararları (itiraz edilebilir)
- HRV yalnız Trendler'de. Uyku evreleri istenmez, yalnız süre gösterilir. Hedef ("8 saat uyu") konmaz.

## Uygulayana bırakılan
Ölçüler, simgeler, bileşen ayrımı, metinlerin son hali.
