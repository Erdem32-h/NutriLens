# Bugün ekranı ve nefes egzersizi — tasarım

Tarih: 2026-12-27 · Durum: onay bekliyor

## Amaç
NutriLens gıda, su, nefes, adım ve kiloyu tek bakışta gösteren günlük sağlık ekranına dönüşsün.
Bugünkü Öğünler sekmesi tek uzun sayfa: adım kartı grafiklerin altında kalıyor ve görülmüyor.

## Hedefler
- Günün durumu kaydırmadan ya da en fazla bir kaydırmayla görünür.
- Sık yapılan eylemler (öğün ekle, +1 bardak, nefes başlat) ekranda tek dokunuş.
- Öğün geçmişi ve grafikler kaybolmaz, bir dokunuş içeride.

## Hedef olmayanlar
- Yeni sağlık izni (uyku, nabız, HRV, antrenman), GPS kaydı, kamerayla ölçüm.
- Tek bir "sağlık puanı", seri sayacı, suçlayıcı dil.
- Sekme sayısını ya da tarayıcının ortadaki yerini değiştirmek.

## Kısıtlar
- Yalnız altı dil birlikte: tr, en, es, pt, ar (RTL), zh.
- Sağlık iddiası yok ("tedavi eder", "HRV'yi yükseltir" gibi ifadeler kullanılmaz).
- Yakılan kalori yemek bütçesine eklenmez (2026-12-13 kararı).
- `/meals` yolu aynı kalır (yönlendirme, bildirim ve giriş akışları buna bağlı).

## Yaklaşımlar
| | Ne | Bedeli | Sonuç |
|---|---|---|---|
| A | Öğünler sekmesi "Bugün" olur, liste ve grafikler alt ekrana | Listeye bir dokunuş fazla | **Seçildi (Fatih)** |
| B | Ayrı Bugün sekmesi, Favoriler Geçmiş'e | Su ve kalori iki yerde | Elendi |
| C | Aynı sayfa yeniden sıralanır | Sayfa daha da uzar | Elendi |

## Aşama 1 — Bugün ekranı

```text
Bugün · 27 Aralık Pazar
[güncelleme uyarısı, varsa]
[Su kartı  +1 bardak]                    (tam genişlik, en üstte)
┌ Kalori halkası + hedef + tara ──────┐  dokun → Öğün günlüğü
[Ne yedin? + son öğünler]
[Nefes kartı  2/5  Başla]                (Aşama 2)
[Adım · yakılan kalori]                  (bağlı değilse "Bağla")
[Kilo]
[Oruç / Ramazan]                         (yalnız açıksa ya da teklif zamanı)
[Haftalık özet]                          (yalnız veri varsa)
[Öğün günlüğü →]
```

Öğün günlüğü (yeni tam ekran, `/meals/log`): dönem seçici, kalori grafiği, makro dengesi,
besin rehberi girişi, PDF raporu, eşitleme uyarısı, öğün listesi (dokun: ayrıntı, uzun bas: sil),
boş durum.

Kurallar:
- Su kartı en üstte kalır (2026-12-27 ölçümü, aşağıda).
- Sekme adı "Bugün", simgesi güneş ya da ev.
- Aşağı çekerek yenileme iki ekranda da çalışır.
- Ölçüm: `meal_log_opened`. Sunucuda olay adı listesi yok (yalnız biçim denetimi), migration gerekmez.

## Aşama 2 — Nefes egzersizi

| Yöntem | Ritim (sn) | Ekrandaki amaç | 1 set |
|---|---|---|---|
| 1:1 | 5-5 | Günlük denge | 12 tur |
| 1:2 | 5-10 (kolay: 4-8) | Stres anında sakinleşme | 8 tur (kolay: 10) |
| Kutu 1:1:1:1 | 5-5-5-5 (kolay: 4-4-4-4) | Odaklanma | 6 tur (kolay: 8) |
| 4:7:8 | 4-7-8 | Uykuya geçiş | 4 tur |
| 1:1:2 | 4-4-8 | Gevşeme, nefes farkındalığı | 8 tur |

- Büyüyüp küçülen daire, evre adı, geri sayım, titreşim. Egzersiz sırasında ekran kapanmaz.
- Yalnız tamamlanan set sayılır; yarıda bırakılan ve arka plana atılan sayılmaz.
- Günlük hedef varsayılan 5 set, ayarlanabilir.
- Hatırlatma varsayılan kapalı; kullanıcı saat seçer; hedef dolunca o günkü hatırlatmalar iptal.
- İlk açılışta bir kez uyarı: araç kullanırken ya da sudayken yapma; baş dönerse bırak;
  hamilelik, kalp, tansiyon, solunum rahatsızlığında doktora danış.
- Kayıt yalnız cihazda (Drift şema 10 → 11); su modülünün yapısı örnek alınır.
  Hesap silme ve misafirden hesaba geçiş yeni tabloyu da kapsar.
- Ücretsiz. Ses rehberi ve bulut eşitleme yok.

## Sıra ve başarı ölçütü
1. Aşama 1, ardından Aşama 2; ayrı commit'ler, istenirse ayrı sürümler. Kodlama 1.5.8 derlemesinden sonra.
2. Aşama 1 biter: eski ekrandaki her işlev iki ekrandan birinde erişilebilir; testler geçer;
   küçük telefonda ve Arapça'da ekran görüntüsüyle kontrol edilir.
3. Aşama 2 biter: beş yöntem doğru sürelerle çalışır (süre testli), set sayılır, hatırlatma gelir.

## Uygulayana bırakılan
Kart ölçüleri, bileşen ayrımı (`meals_screen.dart` bölünmeli), animasyon ayrıntısı,
bildirim kimlik aralığı (7000+), metinlerin son hali.

## Ajanın verdiği kararlar (itiraz edilebilir)
- Besin rehberi girişi Öğün günlüğü'ne taşınır (keşfi azalabilir).
- Nefes yöntem tablosu Fatih'in tablosundan; kolay ritimler, amaç metinleri ve set sayıları ajanın önerisi.

## Ölçüm: su kartı (2026-12-27'de okundu)
Önce: 13 Eyl–11 Kas'ta gelen cihazlar. Sonra: değişikliği içeren sürümle (Android build ≥24,
iOS ≥59) ilk kez gelenler, ≤19 Ara. Kaynak: `analytics_events`.

| Ölçüt | Önce | Sonra |
|---|---|---|
| Su ekleyen cihaz | 37/511 (%7) | 15/71 (%21) |
| İlk gün su ekleyen | 35/511 (%7) | 12/71 (%17) |
| Tüm cihazlar, 1–7. gün dönüşü | 76/511 (%15) | 9/71 (%13) |
| Su ekleyenler, 1–7. gün dönüşü | 9/37 (%24) | 2/15 (%13) |
| Yalnız tek gün kullanan | 362/511 (%71) | 52/71 (%73) |

Su ekleme arttı, dönüşte artış görülmedi; örnek küçük, test cihazları ayıklanmadı.

## Revizyon (2026-12-27): "Bugün" yerine "Akışım" — onay bekliyor
Fatih'in fikri: yenenler akışta, barkodlu ürünler ayrı sekmede. **Bu bölüm yukarıdakiyle çelişirse geçerlidir.**

Akışım: su kartı (en üstte) → kompakt şerit (yenen / yakılan; nefes sonra) → öğün ekle →
açıksa oruç ve Ramazan → son 30 günün olayları, gün başlıklarıyla (yeniden eskiye) → daha eskisi için Öğün günlüğü.
Şerit yalnız bugünü gösterir. Trendler: Hafta · Ay · Yıl (mevcut dönem seçici).
Health Connect, ek izin olmadan ilk izinden en çok 30 gün öncesini okutur.
Grafikler, kalori halkası, kilo, haftalık özet, PDF, besin rehberi ve tüm öğün listesi Öğün günlüğü'nde.

Hedef sekmeler: Akışım · Ürünler (Geçmiş + Favoriler) · Tara · Trendler (Öğün günlüğü büyür) · Profil.

| Aşama | İçerik | Plan |
|---|---|---|
| 1 | Akışım + Öğün günlüğü | `docs/superpowers/plans/2026-12-27-feed-screen.md` |
| 2 | Ürünler ve Trendler sekmeleri | sonra |
| 3 | Nefes | sonra |
| 4 | Uyku, dinlenik nabız, HRV, antrenman + kişinin kendi seçtiği kaygı/stres (1–5) | sonra |

Stres ve kaygı ölçülmez, puan hesaplanmaz; yalnız kullanıcının kendi girişi. HRV ve uyku yalnız
cihazda veri varsa görünür. Her yeni sağlık verisi iki mağazada yeni beyan ister.
