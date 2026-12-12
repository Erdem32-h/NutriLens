# Kilo Takibi ve Hedef Çubuğu: Kısa Tasarım

**Durum:** Yaklaşım ve tasarım 2026-12-13'te sohbette onaylandı.

## Neden
Kullanıcıya dönmesi için düşük eforlu bir sebep vermek. Bugün kilo ve hedef kilo soruluyor ama yeni kilo eskisinin üzerine yazılıyor; ilerleme gösterilemiyor.

## Hedefler
- Öğünlerim'de kilo kartı: güncel kilo, hedef, ilerleme çubuğu, son 30 gün değişimi, `Ekle`.
- Kilo ekranı: grafik (son 90 gün), geçmiş, düzeltme ve silme.
- Yeni kilo günlük kalori hedefini ve su önerisini de günceller.
- Haftada bir, isteğe bağlı hatırlatma.
- Hedef kilo BKİ 18,5'in altındaysa kalori açığı uygulanmaz ve bu kullanıcıya söylenir.

## Kapsam dışı
Adım ve yakılan kalori (2. iş), uyarlanan kalori hedefi (3. iş), pound birimi, geçmiş güne yeni kayıt ekleme, kilo geçmişinin bulutta saklanması.

## Yapılmayacaklar
Seri sayacı, suçlayıcı dil, kilo artışını kırmızı gösterme, "X kilo verdirir" vaadi. Analitiğe kilo değeri gönderilmez.

## Yaklaşımlar
1. **Yerel kilo tablosu (seçildi).** Su takibiyle aynı kalıp; izin ve sunucu değişikliği istemez. Bedeli: telefon değişince geçmiş gelmez (güncel kilo, girişli kullanıcıda bugünkü gibi buluta yazılır).
2. Supabase'de kilo tablosu. Geçmiş cihazlar arası taşınır, ama yeni sağlık verisi tablosu, RLS, silme akışı ve çakışma kuralı gerekir.
3. Doğrudan Health Connect / Apple Sağlık'a yazmak. İzin ve mağaza beyanı gerektirir; 1. işin hızlı çıkma amacını bozar.

## Kurallar
- Günde tek kayıt; aynı gün ikinci giriş günceller.
- Her kayıt o günkü hedef kiloyu da taşır. Başlangıç kilosu = şu anki hedefle yapılan kesintisiz son kayıt dizisinin ilki. Böylece hedef değişince çubuk sıfırdan başlar.
- `user_metrics.weight_kg` her zaman en yeni kaydın kilosudur. Tek kalan kayıt silinemez, düzeltilebilir.
- Mevcut kullanıcının kayıtlı kilosu yükseltmede ilk kayıt olur.
- Hedef yoksa çubuk gösterilmez. Ölçüler hiç girilmemişse kart mevcut ölçü sihirbazını açar.
- Kilo girişi 30–300 kg; virgül ve nokta kabul edilir.
- Hatırlatma son kayıttan 7, 14, 21, 28 gün sonra 09:00'da; sonra susar.
- Misafir devrinde hesabın kendi kayıtları varsa onlar kalır (ölçülerdeki kuralla aynı). "Verilerimi sil" kayıtları, ayarı ve hatırlatmaları siler.
