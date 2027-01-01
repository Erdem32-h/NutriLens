# Tara Düğmesi Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Alt bardaki tarama düğmesini kaldırıp Akışım, Öğünler ve Ürünler'e "Tara" düğmesi koymak.

**Architecture:** `/scanner` kabuktan çıkıp kök gezginde tam ekran olur, uygulama içinden `push` ile açılır. Tek bir `ScanButton` widget'ı üç sayfada kullanılır. Alt bar dört eşit sekmeye iner.

**Tech Stack:** Flutter, Riverpod, GoRouter.

**Spec:** `docs/superpowers/specs/2027-01-01-scan-button-design.md`

## Global Constraints

- Sürüm 1.5.8. Tarama ekranının modları, hak sayımı ve kamera yönetimi değişmez.
- Mod: `pendingScannerModeProvider` 1 = yemek (Akışım, Öğünler), 0 = barkod (Ürünler).
- Yeni metin anahtarı `scanAction`, altı dilde: tr `Tara`, en `Scan`, es `Escanear`, pt `Escanear`, ar `مسح`, zh `扫描`.
- `pubspec.lock`, `CLAUDE.md`, `.claude/settings.json` commit'e girmez.
- Commit yalnız kullanıcı isteyince; istemediyse commit adımlarını atla.

## Review Focus

- `go` ile açılan taramada (onboarding, widget) Android geri tuşu uygulamadan çıkmamalı, Akışım'a dönmeli. (Görev 1)
- Kamera açıklamasında "şimdi değil" denince gelinen sayfaya dönülmeli. (Görev 1)
- Reklamsız (premium) kullanıcıda alttaki tarama düğmeleri ana ekran çubuğunun altında kalmamalı. (Görev 1)
- Listenin son satırı "Tara" düğmesinin altında kalmamalı. (Görev 2)
- Öğünler, Akışım'ın üstünde açıkken iki düğme Hero çakışması vermemeli. (Görev 2)

---

### Task 1: Tarama tam ekran rota

**Files:**
- Create: `lib/features/scanner/presentation/screens/scanner_page.dart`
- Modify: `lib/config/router/app_router.dart` (`/scanner` rotası), `scanner_screen.dart` (üst çubuk)
- Test: `test/features/scanner/scanner_page_test.dart`, `test/features/scanner/scanner_route_return_test.dart`

**Interfaces:**
- Produces: `ScannerPage({Widget child = const ScannerScreen()})`; rota adı `RouteNames.scanner` aynı kalır, `context.pushNamed` ile açılır.

- [ ] **Step 1: Başarısız testleri yaz** (`ScannerPage(child: Text('kamera'))` ile)
  - `go ile açılınca geri Akışım'a döner`: `/scanner` başlangıç rotası, `tester.binding.handlePopRoute()` sonrası `/meals` metni görünür.
  - `push ile açılınca geri gelinen sayfaya döner`: `/products` üstüne push, geri sonrası `/products` metni görünür.
  - `alt güvenli alan korunur`: alt padding 34 iken `kamera`nın alt kenarı ekran yüksekliği − 34'ü geçmez.
- [ ] **Step 2:** `flutter test test/features/scanner/scanner_page_test.dart` → FAIL (`ScannerPage` yok).
- [ ] **Step 3: `ScannerPage` yaz.** Siyah zemin, `SafeArea(top: false)`, `Column(Expanded(child), AdBannerWidget())`, `PopScope(canPop: context.canPop())`; pop edilemiyorsa `context.go('/meals')`.
- [ ] **Step 4:** Rotayı `ShellRoute` dışına `parentNavigatorKey: _rootNavigatorKey` ile taşı. `ScannerScreen` üst çubuğunda logonun soluna geri düğmesi ekle (`Key('scanner-back')`, en az 48dp, `Navigator.maybePop`).
- [ ] **Step 5:** `scanner_route_return_test.dart` içindeki `/scanner` rotasını `ShellRoute` dışına al; `flutter test test/features/scanner` → PASS.
- [ ] **Step 6: Commit** `feat(scanner): open the scanner as a full-screen route`

### Task 2: "Tara" düğmesi ve çağıranlar

**Files:**
- Create: `lib/features/scanner/presentation/widgets/scan_button.dart`
- Modify: `feed_screen.dart`, `all_meals_screen.dart`, `products_screen.dart`, `history_tab.dart`, `calorie_insights.dart`, `quick_add_meal_card.dart`, altı `lib/l10n/app_*.arb`
- Test: `feed_screen_test.dart`, `all_meals_screen_test.dart`, `products_screen_test.dart`

**Interfaces:**
- Consumes: Görev 1'in `pushNamed(RouteNames.scanner)` rotası.
- Produces: `ScanButton({required int mode, required String heroTag})`, `Key('scan-button-$heroTag')`; etiketli `FloatingActionButton.extended`, basınca mod yazıp `pushNamed`.

- [ ] **Step 1: Başarısız testleri yaz**
  - Akışım: `feed_screen_test.dart` içindeki döngüye `scan-button-feed` ekle (mod 1).
  - Öğünler: `scan-button-meals` basınca `tarayici` görünür, mod 1.
  - Ürünler: `scan-button-products` basınca mod 0; Favoriler'de karşılaştırma açıkken `findsNothing`.
  - Akışım ve Öğünler: listenin sonuna kaydırınca son satırın alt kenarı düğmenin üst kenarından yukarıda.
- [ ] **Step 2:** `flutter test test/features/feed test/features/meals test/features/products` → yeni testler FAIL.
- [ ] **Step 3:** `scanAction` metinlerini ekle, `flutter gen-l10n`, `ScanButton`'ı yaz.
- [ ] **Step 4:** Düğmeyi üç `Scaffold`'a koy (`heroTag`: `feed`, `meals`, `products`). Listelere alta 88 boşluk ekle (Geçmiş, Favoriler, Kara Liste dahil).
- [ ] **Step 5:** Kalan tüm `goNamed(RouteNames.scanner)` çağrılarını `pushNamed` yap (`app_router.dart` içindeki `/food-result` yedeği `goNamed` kalır). `onboarding_screen.dart` ve `main.dart` `go` kalır.
- [ ] **Step 6:** Aynı test komutu → PASS.
- [ ] **Step 7: Commit** `feat(scan): add a scan button to feed, meals and products`

### Task 3: Dört sekmeli alt bar

**Files:**
- Modify: `app_shell_screen.dart`, `widgets/nutrilens_nav_bar.dart`, `core/widgets/ad_banner_widget.dart`
- Test: `test/features/app_shell/nutrilens_nav_bar_test.dart`

**Interfaces:**
- Produces: `NutriLensNavBar({currentIndex, onTap, mealsLabel, productsLabel, trendsLabel, profileLabel})`; indeksler 0 Akışım, 1 Ürünler, 2 Trendler, 3 Profil.

- [ ] **Step 1: Başarısız testi yaz:** dört etiket görünür, `qr_code_scanner_rounded` yok, Profil'e basınca `onTap(3)`.
- [ ] **Step 2:** `flutter test test/features/app_shell` → FAIL (derleme: `scannerLabel` zorunlu).
- [ ] **Step 3:** `_ScannerButton`, `_ViewfinderPainter`, `scannerLabel` ve 80 px boşluğu sil; bar yüksekliği 96 → 80 (`top: 8`). `_paths` dört öğe, varsayılan indeks 0. `kAdBannerScannerClearance` ve altındaki boşluğu sil.
- [ ] **Step 4:** `flutter test test/features/app_shell` → PASS.
- [ ] **Step 5:** `scanner_screen.dart` içindeki `requested_mode` yorumundan alt bar ifadesini düzelt. `l10n.scanner` başka yerde kullanılmıyorsa anahtarı altı dilden sil.
- [ ] **Step 6: Commit** `feat(shell): drop the centre scan button from the nav bar`

### Task 4: Doğrulama

- [ ] `flutter analyze` → sorun yok.
- [ ] `flutter test` (parçaları aynı anda başlatma) → hepsi geçer.
- [ ] Emülatörde üç sayfanın ekran görüntüsü: düğme görünür, reklamın ve barın üstüne binmiyor.
- [ ] **Gerçek iPhone ve Android (Fatih):** her üç sayfadan aç ve geri dön (5 kez art arda); barkod → ürün → geri → geri; yemek fotoğrafı → kaydet → geri, Akışım güncel; uygulamayı arka plana alıp dön; widget'tan aç ve geri tuşuna bas.
- [ ] Mağaza ekran görüntülerinde eski alt bar var mı bak.
