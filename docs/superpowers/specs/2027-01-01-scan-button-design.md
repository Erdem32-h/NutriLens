# Tara düğmesi sayfalara taşınıyor (1.5.8)

Onay: Fatih, 2027-01-01.

## Amaç

Alt bar sadeleşir; tarama, kullanıldığı sayfada durur.

## İstenen

- Alt bar dört sekme: Akışım, Ürünler, Trendler, Profil. Ortadaki tarama düğmesi kalkar.
- Akışım, Öğünler ve Ürünler'de sağ altta sabit, yazılı "Tara" düğmesi.
- Akışım ve Öğünler yemek fotoğrafı, Ürünler barkod moduyla açar. Mod ekranda değişir.
- Açılan ekran bugünkü tarama ekranıdır, özellikleri aynıdır.

## Yapılmayacaklar

- Tarama ekranının içi (modlar, hak sayımı, kamera yönetimi) yeniden yazılmaz.
- Trendler ve Profil'e düğme konmaz.
- Yeni analitik alanı eklenmez.

## Yaklaşımlar

1. **`/scanner` kök gezginde tam ekran, `push` ile açılır (seçilen).** Öğünler sayfası alt barın dışında olduğu için geri dönüş yalnız böyle doğru çalışır.
2. `/scanner` alt bar kabuğunda kalır, `go` ile açılır. Az değişiklik, ama Öğünler'den açınca geri dönüş kaybolur.

## Ajanın aldığı kararlar (itiraz edilebilir)

- Tarama ekranındaki reklam şeridi korunur (bugün kabuktan geliyor).
- Boş sayfalardaki tarama düğmeleri ve hızlı ekleme kartındaki kamera simgesi kalır; ilk kez gelen kullanıcıyı onlar yönlendiriyor.
- Ürünler'de karşılaştırma seçimi açıkken "Tara" gizlenir.
- Onboarding ve ana ekran widget'ı `go` ile açmaya devam eder; geri tuşu Akışım'a döner.

## Riskler

- Tarama ana eylem; ortadaki büyük düğme gidince daha az fark edilebilir.
- Kamera açma kapama gerçek iPhone ve Android'de denenmeli.
- Mağaza ekran görüntülerinde eski alt bar görünüyorsa yenilenmeli.
