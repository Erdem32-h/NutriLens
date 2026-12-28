# Trendler sekmesi, Ürünler sekmesi ve Akışım düzeni — kısa tasarım

Tarih: 2026-12-27 · Durum: **onaylandı** (Fatih, 2026-12-28)
Önceki tasarım: `2026-12-27-today-screen-design.md` (aşama 2'yi bu not ayrıntılandırır; çelişirse bu not geçerli).

## Neden
Öğün günlüğü'nün girişi 30 günlük kaydın altında kalıyor. Sayfa hem grafik hem liste olduğu için
yeri de belirsiz. Amaç: her ekranın tek işi olsun. **Bugün Akışım'da, geçmiş ve grafikler Trendler'de.**

## Yaklaşımlar
| | Ne | Bedeli | Sonuç |
|---|---|---|---|
| A | Öğün günlüğü dağılır: bugün → Akışım, grafikler → Trendler, liste → Tüm öğünler | En çok düzenleme | **Seçildi (Fatih)** |
| B | Öğün günlüğü olduğu gibi Trendler sekmesi olur | Uzun, karışık sayfa sürer | Elendi |
| C | Ayrı sayfa kalır, Akışım'ın üstüne düğme | Trendler'le aynı içerik | Elendi |

## Sekmeler
Akışım · Ürünler · Tara · Trendler · Profil. Tarayıcı ortada kalır, açılış ekranı Akışım'dır.

## Akışım (yukarıdan aşağı)
1. Başlık, tarih, varsa güncelleme uyarısı.
2. **Su:** en üstte kalır, bardaklar kalır ama hedef kaç olursa olsun (en çok 20) **tek satıra** sığar;
   hedef büyüdükçe bardaklar küçülür. Sıradaki boş bardakta "+" görünür.
   - Ekleme ve eksiltme yalnız "+1 bardak" ve "−" düğmeleriyle; küçük bardaklara tek tek dokunulmaz.
   - Hedef aşılınca satıra yeni bardak eklenmez, fazlası yazıda görünür (ör. 12 / 10 bardak).
   - Karta dokununca su ekranı açılır; oradaki büyük, dokunulabilir bardaklar değişmez.
3. **Bugün kartı:** kalori halkası ve hedef, besin ilerlemesi, altında adım ve yakılan kalori.
   - Yakılan kalori hedefe **eklenmez** (2026-12-13 kararı).
   - Sağlık uyarısı metni hedefin yanında kalır.
   - Profil ölçüleri girilmemişse bugünkü gibi genel 2.000 kcal hedefi kullanılır.
   - Sağlık bağlantısı yoksa alt satırda "Bağla" ve neyin okunacağı yazar; bağlıysa yenile ve
     bağlantıyı kes menüsü burada durur.
   - Halkaya dokununca Trendler açılır.
4. **Ne yedin?** satırı: yazarak ekleme, yanında kamera (tarayıcıyı öğün modunda açar).
   Son öğünler varsa altında tek dokunuşla tekrar ekleme.
5. Açıksa Ramazan ve oruç kartları.
6. **Kayıtlar:** son 30 gün, gün başına tek kart, içinde ince satırlar. Öğün turuncu, su mavi,
   oruç mor simge. Gün başlığının sağında o günün kalorisi; "Bugün" başlığında ise
   **Tüm öğünler ›**. Bugün kayıt yoksa da bu başlık görünür.

Alttaki "Öğün günlüğü" kartı kalkar.

## Trendler
- Hafta · Ay · Yıl ve ileri/geri. "Gün" kalkar, günü Akışım gösterir.
- **Kalori:** günlük ortalama (yalnız kayıt olan günlerden), grafik, kişisel hedef varsa hedef çizgisi.
  Altında **Tüm öğünler ›**.
- **Makro dengesi.**
- **Su:** seçili dönemin günlük ortalaması (yalnız kayıt olan günlerden). Dokununca su ekranı.
- **Kilo:** son kilo ve seçili dönemdeki değişim. Dokununca kilo ekranı; kayıt yoksa "Kilo ekle".
- **Haftalık özet:** yalnız içinde bulunulan haftada; hesabı son 7 gün olarak kalır.
- PDF rapor ve besin rehberi.
- Veri yoksa kısa açıklama ve "Yemek Tara" düğmesi.

## Tüm öğünler
Sade liste: gün başlıkları, öğün satırları (dokun: ayrıntı, uzun bas: sil), eşitleme uyarısı, boş durum.
Bugün liste en yeni 100 öğünde kesiliyor; ad "Tüm öğünler" olduğu için kaydırdıkça eskiler de yüklenir.

## Ürünler
Üç bölüm: Geçmiş · Favoriler · Kara liste. Geçmiş ilk açılır.
Alışveriş listesi girişi, ürün karşılaştırma (Favoriler'de) ve sahte ürün uyarısı (Geçmiş'te) kaybolmaz.

## Kapsam dışı
Adım geçmişi (uygulama yalnız bugünü okuyor), oruç grafiği, nefes, uyku, nabız, yeni sağlık izni,
tek "sağlık puanı", seri sayacı, veritabanı ya da sunucu değişikliği.

## Kısıtlar
- Altı dil birlikte: tr, en, es, pt, ar (sağdan sola), zh. Açık ve koyu tema.
- `/meals` ve `/meals/log` adresleri korunur; `/meals/log` artık Tüm öğünler'i açar.
  `/history` ve `/favorites` Ürünler'in ilgili bölümüne yönlenir.
- Ölçüm: `meal_log_opened` kalır (artık Tüm öğünler); `trends_opened` eklenir.
- Dal `feat/feed-screen`; 1.5.8'e girmez.

## Sıra
1. Sekmeler ve Ürünler → 2. Trendler ve Tüm öğünler → 3. Akışım düzeni. Her adım ayrı commit.
   Eski günlük sayfası, içindeki her işlev yeni yerine taşınınca silinir.

## Bitti sayılması için
- Eski Öğün günlüğü, Geçmiş ve Favoriler'deki her işlev yeni düzende erişilebilir.
- Su kartı 10, 14 ve 20 bardak hedefinde ve hedef aşılınca tek satırda kalır (testli).
- Dönem ortalamaları, 100'den fazla öğün, boş dönem ve yönlendirmeler testli; tüm testler ve analiz temiz.
- Emülatörde küçük ekran, Türkçe, Arapça ve koyu tema ekran görüntüsüyle kontrol edilir.
- Öğün ekleyip Akışım, Trendler ve Tüm öğünler'de görülür.

## Fatih'in kararları
- Yol A (2026-12-27).
- Su kartı bardaklı ve tek satır (2026-12-28). Çubuk elendi: kazandırdığı yer az, su ekleme oranı ise
  bardaklı kart üste alınınca %7'den %21'e çıkmıştı. Yayından sonra orana yeniden bakılır.

## Ajanın kararları (itiraz edilebilir)
- Kalori hedefi Akışım'a geri döner (ilk aşamada çıkarılmıştı).
- Ortalamalar boş günleri saymaz; "0 kcal" günler ortalamayı yanıltıcı düşürür.

## Uygulayana bırakılan
Ölçüler, bileşen ayrımı, sekme simgeleri, metinlerin son hali.
