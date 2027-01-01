import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('es'),
    Locale('pt'),
    Locale('tr'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'NutriLens'**
  String get appTitle;

  /// No description provided for @history.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş'**
  String get history;

  /// No description provided for @favorites.
  ///
  /// In tr, this message translates to:
  /// **'Favoriler'**
  String get favorites;

  /// No description provided for @profile.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @login.
  ///
  /// In tr, this message translates to:
  /// **'Giriş Yap'**
  String get login;

  /// No description provided for @register.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt Ol'**
  String get register;

  /// No description provided for @email.
  ///
  /// In tr, this message translates to:
  /// **'E-posta'**
  String get email;

  /// No description provided for @password.
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In tr, this message translates to:
  /// **'Giriş Yap'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt Ol'**
  String get signUp;

  /// No description provided for @signOut.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış Yap'**
  String get signOut;

  /// No description provided for @signInWithGoogle.
  ///
  /// In tr, this message translates to:
  /// **'Google ile giriş yap'**
  String get signInWithGoogle;

  /// No description provided for @signInWithApple.
  ///
  /// In tr, this message translates to:
  /// **'Apple ile giriş yap'**
  String get signInWithApple;

  /// No description provided for @noAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabınız yok mu?'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In tr, this message translates to:
  /// **'Zaten hesabınız var mı?'**
  String get haveAccount;

  /// No description provided for @scanBarcode.
  ///
  /// In tr, this message translates to:
  /// **'Barkod tarayın'**
  String get scanBarcode;

  /// No description provided for @healthScore.
  ///
  /// In tr, this message translates to:
  /// **'Sağlık Puanı'**
  String get healthScore;

  /// No description provided for @chemicalLoad.
  ///
  /// In tr, this message translates to:
  /// **'Kimyasal Yük'**
  String get chemicalLoad;

  /// No description provided for @riskFactor.
  ///
  /// In tr, this message translates to:
  /// **'Risk Faktörü'**
  String get riskFactor;

  /// No description provided for @nutriFactor.
  ///
  /// In tr, this message translates to:
  /// **'Beslenme Faktörü'**
  String get nutriFactor;

  /// No description provided for @additives.
  ///
  /// In tr, this message translates to:
  /// **'Katkı Maddeleri'**
  String get additives;

  /// No description provided for @allergens.
  ///
  /// In tr, this message translates to:
  /// **'Alerjenler'**
  String get allergens;

  /// No description provided for @ingredients.
  ///
  /// In tr, this message translates to:
  /// **'İçerik'**
  String get ingredients;

  /// No description provided for @nutritionFacts.
  ///
  /// In tr, this message translates to:
  /// **'Besin Değerleri'**
  String get nutritionFacts;

  /// No description provided for @alternatives.
  ///
  /// In tr, this message translates to:
  /// **'Daha Sağlıklı Alternatifler'**
  String get alternatives;

  /// No description provided for @novaGroup.
  ///
  /// In tr, this message translates to:
  /// **'NOVA Grubu'**
  String get novaGroup;

  /// No description provided for @addToFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favorilere Ekle'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favorilerden Çıkar'**
  String get removeFromFavorites;

  /// No description provided for @addToBlacklist.
  ///
  /// In tr, this message translates to:
  /// **'Kara Listeye Ekle'**
  String get addToBlacklist;

  /// No description provided for @removeFromBlacklist.
  ///
  /// In tr, this message translates to:
  /// **'Kara Listeden Çıkar'**
  String get removeFromBlacklist;

  /// No description provided for @blacklist.
  ///
  /// In tr, this message translates to:
  /// **'Kara Liste'**
  String get blacklist;

  /// No description provided for @noBlacklist.
  ///
  /// In tr, this message translates to:
  /// **'Kara listede ürün yok'**
  String get noBlacklist;

  /// No description provided for @blacklistedWarning.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürünü daha önce engellediniz'**
  String get blacklistedWarning;

  /// No description provided for @scanHistory.
  ///
  /// In tr, this message translates to:
  /// **'Tarama Geçmişi'**
  String get scanHistory;

  /// No description provided for @noHistory.
  ///
  /// In tr, this message translates to:
  /// **'Henüz tarama geçmişi yok'**
  String get noHistory;

  /// No description provided for @noFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Henüz favori yok'**
  String get noFavorites;

  /// No description provided for @allergenWarning.
  ///
  /// In tr, this message translates to:
  /// **'Alerjen Uyarısı'**
  String get allergenWarning;

  /// No description provided for @dietFilters.
  ///
  /// In tr, this message translates to:
  /// **'Diyet Filtreleri'**
  String get dietFilters;

  /// No description provided for @oilFilters.
  ///
  /// In tr, this message translates to:
  /// **'Yağ Filtreleri'**
  String get oilFilters;

  /// No description provided for @chemicalFilters.
  ///
  /// In tr, this message translates to:
  /// **'Kimyasal Filtreleri'**
  String get chemicalFilters;

  /// No description provided for @compatible.
  ///
  /// In tr, this message translates to:
  /// **'Profilinizle uyumlu'**
  String get compatible;

  /// No description provided for @notCompatible.
  ///
  /// In tr, this message translates to:
  /// **'Profilinizle uyumlu değil'**
  String get notCompatible;

  /// No description provided for @counterfeitWarning.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürün Tarım Bakanlığı Taklit-Tağşiş listesinde!'**
  String get counterfeitWarning;

  /// No description provided for @offline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı'**
  String get offline;

  /// No description provided for @retry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Dene'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor...'**
  String get loading;

  /// No description provided for @appSlogan.
  ///
  /// In tr, this message translates to:
  /// **'Gıdanızı tanıyın, sağlığınızı koruyun'**
  String get appSlogan;

  /// No description provided for @enterEmail.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresinizi girin'**
  String get enterEmail;

  /// No description provided for @validEmail.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir e-posta adresi girin'**
  String get validEmail;

  /// No description provided for @enterPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifrenizi girin'**
  String get enterPassword;

  /// No description provided for @passwordMinLength.
  ///
  /// In tr, this message translates to:
  /// **'Şifre en az 6 karakter olmalı'**
  String get passwordMinLength;

  /// No description provided for @createAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesap Oluştur'**
  String get createAccount;

  /// No description provided for @startHealthyJourney.
  ///
  /// In tr, this message translates to:
  /// **'Sağlıklı beslenme yolculuğunuza başlayın'**
  String get startHealthyJourney;

  /// No description provided for @fullName.
  ///
  /// In tr, this message translates to:
  /// **'Ad Soyad'**
  String get fullName;

  /// No description provided for @enterName.
  ///
  /// In tr, this message translates to:
  /// **'Adınızı girin'**
  String get enterName;

  /// No description provided for @confirmPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifre tekrar'**
  String get confirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In tr, this message translates to:
  /// **'Şifreler uyuşmuyor'**
  String get passwordsDoNotMatch;

  /// No description provided for @or.
  ///
  /// In tr, this message translates to:
  /// **'veya'**
  String get or;

  /// No description provided for @continueWithGoogle.
  ///
  /// In tr, this message translates to:
  /// **'Google ile devam et'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In tr, this message translates to:
  /// **'Apple ile devam et'**
  String get continueWithApple;

  /// No description provided for @skip.
  ///
  /// In tr, this message translates to:
  /// **'Atla'**
  String get skip;

  /// No description provided for @scanBarcodeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Barkod Tara'**
  String get scanBarcodeTitle;

  /// No description provided for @onboardingMealTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tabağını çek, gerisini biz sayalım.'**
  String get onboardingMealTitle;

  /// No description provided for @onboardingMealBody.
  ///
  /// In tr, this message translates to:
  /// **'Kalori, protein ve sağlık puanı — tek fotoğrafla.'**
  String get onboardingMealBody;

  /// No description provided for @onboardingBarcodeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Paketliyse barkodu okut.'**
  String get onboardingBarcodeTitle;

  /// No description provided for @onboardingBarcodeBody.
  ///
  /// In tr, this message translates to:
  /// **'Katkı maddeleri, şeker ve tuz tek bakışta.'**
  String get onboardingBarcodeBody;

  /// No description provided for @onboardingFiltersTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sana göre uyarı versin.'**
  String get onboardingFiltersTitle;

  /// No description provided for @onboardingFiltersBody.
  ///
  /// In tr, this message translates to:
  /// **'Alerjenini ve diyetini seç, sakıncalıyı hemen gör.'**
  String get onboardingFiltersBody;

  /// No description provided for @onboardingSampleMealName.
  ///
  /// In tr, this message translates to:
  /// **'Kıymalı makarna'**
  String get onboardingSampleMealName;

  /// No description provided for @onboardingSamplePortion.
  ///
  /// In tr, this message translates to:
  /// **'~320 g porsiyon'**
  String get onboardingSamplePortion;

  /// No description provided for @onboardingSampleWarning.
  ///
  /// In tr, this message translates to:
  /// **'Bu üründe laktoz var — senin listende.'**
  String get onboardingSampleWarning;

  /// No description provided for @start.
  ///
  /// In tr, this message translates to:
  /// **'Başla'**
  String get start;

  /// No description provided for @continueText.
  ///
  /// In tr, this message translates to:
  /// **'Devam'**
  String get continueText;

  /// No description provided for @alignBarcodeInFrame.
  ///
  /// In tr, this message translates to:
  /// **'Barkodu çerçeve içine hizalayın'**
  String get alignBarcodeInFrame;

  /// No description provided for @cameraAccessDenied.
  ///
  /// In tr, this message translates to:
  /// **'Kamera erişimi reddedildi'**
  String get cameraAccessDenied;

  /// No description provided for @enableCameraPermission.
  ///
  /// In tr, this message translates to:
  /// **'Barkod taramak için kamera iznini ayarlardan açın.'**
  String get enableCameraPermission;

  /// No description provided for @productDetail.
  ///
  /// In tr, this message translates to:
  /// **'Ürün Detayı'**
  String get productDetail;

  /// No description provided for @productLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Ürün yüklenemedi'**
  String get productLoadFailed;

  /// No description provided for @barcode.
  ///
  /// In tr, this message translates to:
  /// **'Barkod'**
  String get barcode;

  /// No description provided for @noHistoryYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz tarama geçmişi yok'**
  String get noHistoryYet;

  /// No description provided for @productsWillAppearHere.
  ///
  /// In tr, this message translates to:
  /// **'Ürünleri taradığınızda burada görünecek'**
  String get productsWillAppearHere;

  /// No description provided for @noFavoritesYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz favori ürün yok'**
  String get noFavoritesYet;

  /// No description provided for @addFavoritesHint.
  ///
  /// In tr, this message translates to:
  /// **'Beğendiğiniz ürünleri favorilere ekleyin'**
  String get addFavoritesHint;

  /// No description provided for @user.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı'**
  String get user;

  /// No description provided for @healthFilters.
  ///
  /// In tr, this message translates to:
  /// **'Sağlık Filtreleri'**
  String get healthFilters;

  /// No description provided for @allergenTypes.
  ///
  /// In tr, this message translates to:
  /// **'63 alerjen türü'**
  String get allergenTypes;

  /// No description provided for @dietOptions.
  ///
  /// In tr, this message translates to:
  /// **'Vegan, Vejetaryen, Glutensiz, Helal'**
  String get dietOptions;

  /// No description provided for @oilOptions.
  ///
  /// In tr, this message translates to:
  /// **'Palm, Kanola, Pamuk, Soya yağı'**
  String get oilOptions;

  /// No description provided for @chemicalOptions.
  ///
  /// In tr, this message translates to:
  /// **'Aspartam, MSG, Nişasta Bazlı Şeker'**
  String get chemicalOptions;

  /// No description provided for @offlineCache.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı - Önbellek verisi gösteriliyor'**
  String get offlineCache;

  /// No description provided for @allergenSelectionPhase.
  ///
  /// In tr, this message translates to:
  /// **'Alerjen seçimi Phase 4\'te eklenecek'**
  String get allergenSelectionPhase;

  /// No description provided for @dietFilterPhase.
  ///
  /// In tr, this message translates to:
  /// **'Diyet filtreleri Phase 4\'te eklenecek'**
  String get dietFilterPhase;

  /// No description provided for @oilFilterPhase.
  ///
  /// In tr, this message translates to:
  /// **'Yağ filtreleri Phase 4\'te eklenecek'**
  String get oilFilterPhase;

  /// No description provided for @chemicalFilterPhase.
  ///
  /// In tr, this message translates to:
  /// **'Kimyasal filtreleri Phase 4\'te eklenecek'**
  String get chemicalFilterPhase;

  /// No description provided for @settings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @language.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get language;

  /// No description provided for @darkMode.
  ///
  /// In tr, this message translates to:
  /// **'Karanlık Mod'**
  String get darkMode;

  /// No description provided for @lightMode.
  ///
  /// In tr, this message translates to:
  /// **'Aydınlık Mod'**
  String get lightMode;

  /// No description provided for @systemMode.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get systemMode;

  /// No description provided for @turkish.
  ///
  /// In tr, this message translates to:
  /// **'Türkçe'**
  String get turkish;

  /// No description provided for @english.
  ///
  /// In tr, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @tabHealth.
  ///
  /// In tr, this message translates to:
  /// **'SAĞLIK'**
  String get tabHealth;

  /// No description provided for @tabNutrient.
  ///
  /// In tr, this message translates to:
  /// **'BESİN'**
  String get tabNutrient;

  /// No description provided for @tabAlternative.
  ///
  /// In tr, this message translates to:
  /// **'ALTERNATİF'**
  String get tabAlternative;

  /// No description provided for @healthScoreLabel.
  ///
  /// In tr, this message translates to:
  /// **'SAĞLIK PUANI'**
  String get healthScoreLabel;

  /// No description provided for @scoreBreakdownWhy.
  ///
  /// In tr, this message translates to:
  /// **'Neden'**
  String get scoreBreakdownWhy;

  /// No description provided for @scoreBreakdownSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Puanın nasıl oluştuğunu gör'**
  String get scoreBreakdownSubtitle;

  /// No description provided for @scoreBreakdownBase.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç puanı'**
  String get scoreBreakdownBase;

  /// No description provided for @scoreBreakdownChemical.
  ///
  /// In tr, this message translates to:
  /// **'Kimyasal yük'**
  String get scoreBreakdownChemical;

  /// No description provided for @scoreBreakdownAdditives.
  ///
  /// In tr, this message translates to:
  /// **'katkı maddesi'**
  String get scoreBreakdownAdditives;

  /// No description provided for @scoreBreakdownRisk.
  ///
  /// In tr, this message translates to:
  /// **'Besinsel risk'**
  String get scoreBreakdownRisk;

  /// No description provided for @scoreBreakdownRiskSub.
  ///
  /// In tr, this message translates to:
  /// **'Şeker · tuz · doymuş yağ'**
  String get scoreBreakdownRiskSub;

  /// No description provided for @scoreBreakdownNutri.
  ///
  /// In tr, this message translates to:
  /// **'Besin kalitesi'**
  String get scoreBreakdownNutri;

  /// No description provided for @scoreBreakdownPenalty.
  ///
  /// In tr, this message translates to:
  /// **'İçerik cezası'**
  String get scoreBreakdownPenalty;

  /// No description provided for @scoreBreakdownPenaltySub.
  ///
  /// In tr, this message translates to:
  /// **'Rafine karbonhidrat / tatlı-yağlı atıştırmalık'**
  String get scoreBreakdownPenaltySub;

  /// No description provided for @scoreBreakdownResult.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç'**
  String get scoreBreakdownResult;

  /// No description provided for @scoreBreakdownCritical.
  ///
  /// In tr, this message translates to:
  /// **'Kritik içerik (ör. palm yağı, glikoz şurubu) tespit edildi — puan otomatik en düşük seviyeye sabitlendi.'**
  String get scoreBreakdownCritical;

  /// No description provided for @nova1Label.
  ///
  /// In tr, this message translates to:
  /// **'İşlenmemiş / minimal işlenmiş'**
  String get nova1Label;

  /// No description provided for @nova2Label.
  ///
  /// In tr, this message translates to:
  /// **'İşlenmiş mutfak malzemesi'**
  String get nova2Label;

  /// No description provided for @nova3Label.
  ///
  /// In tr, this message translates to:
  /// **'İşlenmiş gıda'**
  String get nova3Label;

  /// No description provided for @nova4Label.
  ///
  /// In tr, this message translates to:
  /// **'Ultra işlenmiş'**
  String get nova4Label;

  /// No description provided for @novaUnknownLabel.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmiyor'**
  String get novaUnknownLabel;

  /// No description provided for @novaEstimated.
  ///
  /// In tr, this message translates to:
  /// **'tahmini'**
  String get novaEstimated;

  /// No description provided for @hundredIsBest.
  ///
  /// In tr, this message translates to:
  /// **'(100 EN İYİ)'**
  String get hundredIsBest;

  /// No description provided for @bestScore.
  ///
  /// In tr, this message translates to:
  /// **'EN İYİ'**
  String get bestScore;

  /// No description provided for @worstScore.
  ///
  /// In tr, this message translates to:
  /// **'EN KÖTÜ'**
  String get worstScore;

  /// No description provided for @contentAnalysis.
  ///
  /// In tr, this message translates to:
  /// **'İçerik Analizi'**
  String get contentAnalysis;

  /// No description provided for @eCodeAnalysis.
  ///
  /// In tr, this message translates to:
  /// **'E-Kod Analizi'**
  String get eCodeAnalysis;

  /// No description provided for @risky.
  ///
  /// In tr, this message translates to:
  /// **'RİSKLİ'**
  String get risky;

  /// No description provided for @caution.
  ///
  /// In tr, this message translates to:
  /// **'DİKKAT'**
  String get caution;

  /// No description provided for @safeLabel.
  ///
  /// In tr, this message translates to:
  /// **'GÜVENLİ'**
  String get safeLabel;

  /// No description provided for @naturalLabel.
  ///
  /// In tr, this message translates to:
  /// **'DOĞAL'**
  String get naturalLabel;

  /// No description provided for @ultraProcessed.
  ///
  /// In tr, this message translates to:
  /// **'Ultra işlenmiş ve ultra katkılı ürün'**
  String get ultraProcessed;

  /// No description provided for @highSugar.
  ///
  /// In tr, this message translates to:
  /// **'Aşırı şekerli !'**
  String get highSugar;

  /// No description provided for @moderateSugar.
  ///
  /// In tr, this message translates to:
  /// **'Orta düzey şeker içeriği'**
  String get moderateSugar;

  /// No description provided for @highSaturatedFat.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla doymuş yağ !'**
  String get highSaturatedFat;

  /// No description provided for @containsPalmOil.
  ///
  /// In tr, this message translates to:
  /// **'Palm yağı (Hurma yağı) içerir'**
  String get containsPalmOil;

  /// No description provided for @mayContainTransFat.
  ///
  /// In tr, this message translates to:
  /// **'Trans yağ içerebilir'**
  String get mayContainTransFat;

  /// No description provided for @containsFlavoring.
  ///
  /// In tr, this message translates to:
  /// **'Aroma vericiler içerir'**
  String get containsFlavoring;

  /// No description provided for @highSalt.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek tuz içeriği'**
  String get highSalt;

  /// No description provided for @energyValue.
  ///
  /// In tr, this message translates to:
  /// **'Enerji Değeri'**
  String get energyValue;

  /// No description provided for @fatLabel.
  ///
  /// In tr, this message translates to:
  /// **'Yağ'**
  String get fatLabel;

  /// No description provided for @sugarLabel.
  ///
  /// In tr, this message translates to:
  /// **'Şeker'**
  String get sugarLabel;

  /// No description provided for @saturatedFatLabel.
  ///
  /// In tr, this message translates to:
  /// **'Doymuş yağ'**
  String get saturatedFatLabel;

  /// No description provided for @transFatLabel.
  ///
  /// In tr, this message translates to:
  /// **'Trans yağ'**
  String get transFatLabel;

  /// No description provided for @saltLabel.
  ///
  /// In tr, this message translates to:
  /// **'Tuz'**
  String get saltLabel;

  /// No description provided for @lowLevel.
  ///
  /// In tr, this message translates to:
  /// **'DÜŞÜK'**
  String get lowLevel;

  /// No description provided for @moderateLevel.
  ///
  /// In tr, this message translates to:
  /// **'ORTA DERECE'**
  String get moderateLevel;

  /// No description provided for @highLevel.
  ///
  /// In tr, this message translates to:
  /// **'YÜKSEK'**
  String get highLevel;

  /// No description provided for @criticalLevel.
  ///
  /// In tr, this message translates to:
  /// **'KRİTİK'**
  String get criticalLevel;

  /// No description provided for @veryHighLevel.
  ///
  /// In tr, this message translates to:
  /// **'ÇOK YÜKSEK'**
  String get veryHighLevel;

  /// No description provided for @dailyValue.
  ///
  /// In tr, this message translates to:
  /// **'Günlük Değer'**
  String get dailyValue;

  /// No description provided for @detailedContent.
  ///
  /// In tr, this message translates to:
  /// **'Detaylı İçerik (100g)'**
  String get detailedContent;

  /// No description provided for @fiberLabel.
  ///
  /// In tr, this message translates to:
  /// **'Lif'**
  String get fiberLabel;

  /// No description provided for @proteinLabel.
  ///
  /// In tr, this message translates to:
  /// **'Protein'**
  String get proteinLabel;

  /// No description provided for @carbohydrateLabel.
  ///
  /// In tr, this message translates to:
  /// **'Karbonhidrat'**
  String get carbohydrateLabel;

  /// No description provided for @dailyValueNote.
  ///
  /// In tr, this message translates to:
  /// **'* Yüzdelik değerler 2000 kalorilik bir yetişkin diyeti baz alınarak hesaplanmıştır.'**
  String get dailyValueNote;

  /// No description provided for @didYouKnow.
  ///
  /// In tr, this message translates to:
  /// **'Biliyor muydunuz?'**
  String get didYouKnow;

  /// No description provided for @alternativesTip.
  ///
  /// In tr, this message translates to:
  /// **'Sağlık skoru 100\'e ne kadar yakınsa ürünün içeriği ve besin değerleri o kadar iyi demektir. Alternatiflere bakarken daha yüksek puanlı olanları seç.'**
  String get alternativesTip;

  /// No description provided for @alternativesComingSoon.
  ///
  /// In tr, this message translates to:
  /// **'Daha sağlıklı alternatifler yakında eklenecek'**
  String get alternativesComingSoon;

  /// No description provided for @noAdditives.
  ///
  /// In tr, this message translates to:
  /// **'Bu üründe katkı maddesi bulunmuyor'**
  String get noAdditives;

  /// No description provided for @noNutrientData.
  ///
  /// In tr, this message translates to:
  /// **'Besin değeri bilgisi mevcut değil'**
  String get noNutrientData;

  /// No description provided for @portion100g.
  ///
  /// In tr, this message translates to:
  /// **'100g'**
  String get portion100g;

  /// No description provided for @nutritionBasisPortion.
  ///
  /// In tr, this message translates to:
  /// **'porsiyon'**
  String get nutritionBasisPortion;

  /// No description provided for @nutritionBasisGrams.
  ///
  /// In tr, this message translates to:
  /// **'{grams} g'**
  String nutritionBasisGrams(int grams);

  /// No description provided for @dailyValueNotePersonal.
  ///
  /// In tr, this message translates to:
  /// **'* Yüzdelik değerler günlük {kcal} kcal\'lik kişisel hedefinize göre hesaplanmıştır.'**
  String dailyValueNotePersonal(int kcal);

  /// No description provided for @foodCategory.
  ///
  /// In tr, this message translates to:
  /// **'GIDA'**
  String get foodCategory;

  /// No description provided for @delete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get edit;

  /// No description provided for @addedToFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favorilere eklendi'**
  String get addedToFavorites;

  /// No description provided for @removedFromFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favorilerden çıkarıldı'**
  String get removedFromFavorites;

  /// No description provided for @deletedFromHistory.
  ///
  /// In tr, this message translates to:
  /// **'Geçmişten silindi'**
  String get deletedFromHistory;

  /// No description provided for @alreadyInFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Zaten favorilerde'**
  String get alreadyInFavorites;

  /// No description provided for @editProduct.
  ///
  /// In tr, this message translates to:
  /// **'Ürün Bilgilerini Düzenle'**
  String get editProduct;

  /// No description provided for @productName.
  ///
  /// In tr, this message translates to:
  /// **'Ürün Adı'**
  String get productName;

  /// No description provided for @brandName.
  ///
  /// In tr, this message translates to:
  /// **'Marka'**
  String get brandName;

  /// No description provided for @ingredientsTextLabel.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler'**
  String get ingredientsTextLabel;

  /// No description provided for @takePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf Çek'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In tr, this message translates to:
  /// **'Galeriden Seç'**
  String get chooseFromGallery;

  /// No description provided for @productPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Ürün Fotoğrafı'**
  String get productPhoto;

  /// No description provided for @saveChanges.
  ///
  /// In tr, this message translates to:
  /// **'Değişiklikleri Kaydet'**
  String get saveChanges;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get cancel;

  /// No description provided for @saving.
  ///
  /// In tr, this message translates to:
  /// **'Kaydediliyor...'**
  String get saving;

  /// No description provided for @savedSuccessfully.
  ///
  /// In tr, this message translates to:
  /// **'Başarıyla kaydedildi'**
  String get savedSuccessfully;

  /// No description provided for @contributionCreditsEarned.
  ///
  /// In tr, this message translates to:
  /// **'Kaydedildi — katkın için +{count} tarama hakkı kazandın'**
  String contributionCreditsEarned(int count);

  /// No description provided for @saveFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kaydetme başarısız'**
  String get saveFailed;

  /// No description provided for @privacy.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik'**
  String get privacy;

  /// No description provided for @analyticsSharing.
  ///
  /// In tr, this message translates to:
  /// **'Kullanım verilerini paylaş'**
  String get analyticsSharing;

  /// No description provided for @analyticsSharingDescription.
  ///
  /// In tr, this message translates to:
  /// **'Uygulamanın nerede zorlaştığını görmemize yardım eder. Kişisel bilgilerin ve taradığın ürünler gönderilmez.'**
  String get analyticsSharingDescription;

  /// No description provided for @dataManagement.
  ///
  /// In tr, this message translates to:
  /// **'Veri Yönetimi'**
  String get dataManagement;

  /// No description provided for @deleteAllData.
  ///
  /// In tr, this message translates to:
  /// **'Tüm verileri sil'**
  String get deleteAllData;

  /// No description provided for @userData.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı verileri'**
  String get userData;

  /// No description provided for @deleteAllDataTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tüm veriler silinsin mi?'**
  String get deleteAllDataTitle;

  /// No description provided for @deleteAllDataMessage.
  ///
  /// In tr, this message translates to:
  /// **'Tarama geçmişi, favoriler, kara liste, öğünler ve profil filtrelerin silinir. Kullanıcı tarafından eklenen ürünler uygulama veritabanında kalır.'**
  String get deleteAllDataMessage;

  /// No description provided for @keepData.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get keepData;

  /// No description provided for @userDataDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı verilerin silindi.'**
  String get userDataDeleted;

  /// No description provided for @deleteDataFailed.
  ///
  /// In tr, this message translates to:
  /// **'Veriler silinemedi: {error}'**
  String deleteDataFailed(Object error);

  /// No description provided for @deleteAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabımı sil'**
  String get deleteAccount;

  /// No description provided for @permanent.
  ///
  /// In tr, this message translates to:
  /// **'Kalıcı'**
  String get permanent;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesap kalıcı silinsin mi?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In tr, this message translates to:
  /// **'Önce kişisel verilerin temizlenir, ardından hesabın kalıcı olarak silinir. Kullanıcı tarafından eklenen ürünler uygulama veritabanında kalır.'**
  String get deleteAccountMessage;

  /// No description provided for @deleteAccountButton.
  ///
  /// In tr, this message translates to:
  /// **'Hesabı sil'**
  String get deleteAccountButton;

  /// No description provided for @accountDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın silindi.'**
  String get accountDeleted;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In tr, this message translates to:
  /// **'Hesap silinemedi: {error}'**
  String deleteAccountFailed(Object error);

  /// No description provided for @missingInfo.
  ///
  /// In tr, this message translates to:
  /// **'Eksik bilgiler tamamlanabilir'**
  String get missingInfo;

  /// No description provided for @noProductName.
  ///
  /// In tr, this message translates to:
  /// **'İsimsiz Ürün'**
  String get noProductName;

  /// No description provided for @fieldRequired.
  ///
  /// In tr, this message translates to:
  /// **'Bu alan zorunludur'**
  String get fieldRequired;

  /// No description provided for @newProductHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürün henüz veritabanımızda yok. Bir kez kaydetmen yeterli — sonraki taramalarda anında açılır, diğer kullanıcılar da yararlanır.'**
  String get newProductHint;

  /// No description provided for @completeProductInfo.
  ///
  /// In tr, this message translates to:
  /// **'Bazı bilgiler eksik. Lütfen zorunlu alanları tamamlayın.'**
  String get completeProductInfo;

  /// No description provided for @noHealthierAlternative.
  ///
  /// In tr, this message translates to:
  /// **'Bu kategoride daha sağlıklı bir alternatif bulunamadı.'**
  String get noHealthierAlternative;

  /// No description provided for @share.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get share;

  /// No description provided for @shareScannedWith.
  ///
  /// In tr, this message translates to:
  /// **'NutriLens ile tarandı'**
  String get shareScannedWith;

  /// No description provided for @shareCalculatedWith.
  ///
  /// In tr, this message translates to:
  /// **'NutriLens ile hesaplandı'**
  String get shareCalculatedWith;

  /// No description provided for @shareFailed.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşım başarısız'**
  String get shareFailed;

  /// No description provided for @shareCompared.
  ///
  /// In tr, this message translates to:
  /// **'NutriLens ile karşılaştırıldı'**
  String get shareCompared;

  /// No description provided for @shareHealthier.
  ///
  /// In tr, this message translates to:
  /// **'Daha sağlıklı'**
  String get shareHealthier;

  /// No description provided for @compare.
  ///
  /// In tr, this message translates to:
  /// **'Kıyasla'**
  String get compare;

  /// No description provided for @comparePickSecond.
  ///
  /// In tr, this message translates to:
  /// **'Karşılaştırılacak ikinci ürünü seç'**
  String get comparePickSecond;

  /// No description provided for @compareMaxTwo.
  ///
  /// In tr, this message translates to:
  /// **'En fazla 2 ürün seçebilirsin'**
  String get compareMaxTwo;

  /// No description provided for @comparePickerEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Kıyaslanacak ürün bulunamadı'**
  String get comparePickerEmpty;

  /// No description provided for @compareHintStrip.
  ///
  /// In tr, this message translates to:
  /// **'İpucu: İki ürünü yan yana kıyaslayabilirsin — ALTERNATİF sekmesine bak.'**
  String get compareHintStrip;

  /// No description provided for @compareCaption.
  ///
  /// In tr, this message translates to:
  /// **'İki ürünün besin değerlerini, katkılarını ve skorlarını yan yana gör.'**
  String get compareCaption;

  /// No description provided for @compareHintDismiss.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get compareHintDismiss;

  /// No description provided for @mealSyncBannerText.
  ///
  /// In tr, this message translates to:
  /// **'Öğünlerin sadece bu cihazda kayıtlı. Premium\'a geç, tüm cihazlarında senkronize olsun.'**
  String get mealSyncBannerText;

  /// No description provided for @nutriScoreLabel.
  ///
  /// In tr, this message translates to:
  /// **'Nutri-Score'**
  String get nutriScoreLabel;

  /// No description provided for @compareLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Ürünler yüklenemedi'**
  String get compareLoadError;

  /// No description provided for @category.
  ///
  /// In tr, this message translates to:
  /// **'Kategori'**
  String get category;

  /// No description provided for @saveAndView.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet ve Görüntüle'**
  String get saveAndView;

  /// No description provided for @invalidBarcode.
  ///
  /// In tr, this message translates to:
  /// **'Bu bir ürün barkodu değil. Lütfen bir ürün barkodu tarayın.'**
  String get invalidBarcode;

  /// No description provided for @ingredientsPhoto.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler Fotoğrafı'**
  String get ingredientsPhoto;

  /// No description provided for @ingredientsPhotoHint.
  ///
  /// In tr, this message translates to:
  /// **'Ambalajdaki içindekiler listesinin fotoğrafını çekin'**
  String get ingredientsPhotoHint;

  /// No description provided for @nutritionPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Besin Değerleri Fotoğrafı'**
  String get nutritionPhoto;

  /// No description provided for @nutritionPhotoHint.
  ///
  /// In tr, this message translates to:
  /// **'Ambalajdaki besin değerleri tablosunun fotoğrafını çekin'**
  String get nutritionPhotoHint;

  /// No description provided for @photoAdded.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf eklendi'**
  String get photoAdded;

  /// No description provided for @tapToAddPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf eklemek için dokunun'**
  String get tapToAddPhoto;

  /// No description provided for @scanIngredients.
  ///
  /// In tr, this message translates to:
  /// **'İçindekileri Fotoğraftan Tara'**
  String get scanIngredients;

  /// No description provided for @scanNutrition.
  ///
  /// In tr, this message translates to:
  /// **'Besin Değerlerini Fotoğraftan Tara'**
  String get scanNutrition;

  /// No description provided for @ocrProcessing.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraftan metin okunuyor...'**
  String get ocrProcessing;

  /// No description provided for @ocrSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Metin başarıyla çıkarıldı'**
  String get ocrSuccess;

  /// No description provided for @ocrFailed.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraftan metin okunamadı. Lütfen elle girin.'**
  String get ocrFailed;

  /// No description provided for @ocrNoText.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafta metin bulunamadı. Daha net bir fotoğraf deneyin.'**
  String get ocrNoText;

  /// No description provided for @saveFailedAuth.
  ///
  /// In tr, this message translates to:
  /// **'Kaydetmek için giriş yapmalısınız.'**
  String get saveFailedAuth;

  /// No description provided for @saveFailedUpload.
  ///
  /// In tr, this message translates to:
  /// **'Ürün fotoğrafı yüklenemedi.'**
  String get saveFailedUpload;

  /// No description provided for @saveFailedDatabase.
  ///
  /// In tr, this message translates to:
  /// **'Veritabanına kaydedilemedi. Lütfen tekrar deneyin.'**
  String get saveFailedDatabase;

  /// No description provided for @saveFailedNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Ağ hatası. Bağlantınızı kontrol edip tekrar deneyin.'**
  String get saveFailedNetwork;

  /// No description provided for @filterGluten.
  ///
  /// In tr, this message translates to:
  /// **'Gluten'**
  String get filterGluten;

  /// No description provided for @filterGlutenDesc.
  ///
  /// In tr, this message translates to:
  /// **'Buğday, arpa, yulaf, çavdar içeriklerini filtreler.'**
  String get filterGlutenDesc;

  /// No description provided for @filterLactose.
  ///
  /// In tr, this message translates to:
  /// **'Laktoz'**
  String get filterLactose;

  /// No description provided for @filterLactoseDesc.
  ///
  /// In tr, this message translates to:
  /// **'Süt ürünleri içerdiğinde uyarır.'**
  String get filterLactoseDesc;

  /// No description provided for @filterPeanut.
  ///
  /// In tr, this message translates to:
  /// **'Yer Fıstığı'**
  String get filterPeanut;

  /// No description provided for @filterPeanutDesc.
  ///
  /// In tr, this message translates to:
  /// **'Yer fıstığı içerdiğinde uyarır.'**
  String get filterPeanutDesc;

  /// No description provided for @filterSoy.
  ///
  /// In tr, this message translates to:
  /// **'Soya'**
  String get filterSoy;

  /// No description provided for @filterSoyDesc.
  ///
  /// In tr, this message translates to:
  /// **'Soya ve soya lesitini içeriklerini filtreler.'**
  String get filterSoyDesc;

  /// No description provided for @filterEgg.
  ///
  /// In tr, this message translates to:
  /// **'Yumurta'**
  String get filterEgg;

  /// No description provided for @filterEggDesc.
  ///
  /// In tr, this message translates to:
  /// **'Yumurta içerdiğinde uyarır.'**
  String get filterEggDesc;

  /// No description provided for @filterFish.
  ///
  /// In tr, this message translates to:
  /// **'Balık ve Deniz Ürünleri'**
  String get filterFish;

  /// No description provided for @filterFishDesc.
  ///
  /// In tr, this message translates to:
  /// **'Balık, karides ve diğer su ürünlerini belirtir.'**
  String get filterFishDesc;

  /// No description provided for @filterVegan.
  ///
  /// In tr, this message translates to:
  /// **'Vegan'**
  String get filterVegan;

  /// No description provided for @filterVeganDesc.
  ///
  /// In tr, this message translates to:
  /// **'Hayvansal içerikleri (süt, et, bal, yumurta) engeller.'**
  String get filterVeganDesc;

  /// No description provided for @filterVegetarian.
  ///
  /// In tr, this message translates to:
  /// **'Vejetaryen'**
  String get filterVegetarian;

  /// No description provided for @filterVegetarianDesc.
  ///
  /// In tr, this message translates to:
  /// **'Tüm et ürünlerini filtreler.'**
  String get filterVegetarianDesc;

  /// No description provided for @filterHalal.
  ///
  /// In tr, this message translates to:
  /// **'Helal Hassasiyeti'**
  String get filterHalal;

  /// No description provided for @filterHalalDesc.
  ///
  /// In tr, this message translates to:
  /// **'Domuz ürünleri ve alkol içeriklerini filtreler.'**
  String get filterHalalDesc;

  /// No description provided for @filterPalmOil.
  ///
  /// In tr, this message translates to:
  /// **'Palm Yağı'**
  String get filterPalmOil;

  /// No description provided for @filterPalmOilDesc.
  ///
  /// In tr, this message translates to:
  /// **'Palm / Hurma yağı içeriklerini filtreler.'**
  String get filterPalmOilDesc;

  /// No description provided for @filterTransFat.
  ///
  /// In tr, this message translates to:
  /// **'Trans Yağ / Margarin'**
  String get filterTransFat;

  /// No description provided for @filterTransFatDesc.
  ///
  /// In tr, this message translates to:
  /// **'Trans ve hidrojene yağları filtreler.'**
  String get filterTransFatDesc;

  /// No description provided for @filterCanola.
  ///
  /// In tr, this message translates to:
  /// **'Kanola Yağı'**
  String get filterCanola;

  /// No description provided for @filterCanolaDesc.
  ///
  /// In tr, this message translates to:
  /// **'Kanola / Kolza yağını filtreler.'**
  String get filterCanolaDesc;

  /// No description provided for @filterMsg.
  ///
  /// In tr, this message translates to:
  /// **'Çin Tuzu (MSG)'**
  String get filterMsg;

  /// No description provided for @filterMsgDesc.
  ///
  /// In tr, this message translates to:
  /// **'Monosodyum glutamat vb. aroma artırıcılar.'**
  String get filterMsgDesc;

  /// No description provided for @filterAspartame.
  ///
  /// In tr, this message translates to:
  /// **'Yapay Tatlandırıcı (Aspartam vb.)'**
  String get filterAspartame;

  /// No description provided for @filterAspartameDesc.
  ///
  /// In tr, this message translates to:
  /// **'Aspartam, sukraloz, asesülfam vb. tatlandırıcılar.'**
  String get filterAspartameDesc;

  /// No description provided for @filterHfcs.
  ///
  /// In tr, this message translates to:
  /// **'Nişasta Bazlı Şeker (NBŞ)'**
  String get filterHfcs;

  /// No description provided for @filterHfcsDesc.
  ///
  /// In tr, this message translates to:
  /// **'Mısır şurubu, glikoz-fruktoz şurubu.'**
  String get filterHfcsDesc;

  /// No description provided for @filterNitrite.
  ///
  /// In tr, this message translates to:
  /// **'Nitrit / Nitrat (Koruyucular)'**
  String get filterNitrite;

  /// No description provided for @filterNitriteDesc.
  ///
  /// In tr, this message translates to:
  /// **'E250 vb. işlenmiş et koruyucuları.'**
  String get filterNitriteDesc;

  /// No description provided for @filterColorant.
  ///
  /// In tr, this message translates to:
  /// **'Yapay Renklendiriciler'**
  String get filterColorant;

  /// No description provided for @filterColorantDesc.
  ///
  /// In tr, this message translates to:
  /// **'E1 serisi renklendiriciler ve boyalar.'**
  String get filterColorantDesc;

  /// No description provided for @tabBarcode.
  ///
  /// In tr, this message translates to:
  /// **'Barkod'**
  String get tabBarcode;

  /// No description provided for @tabAiAnalysis.
  ///
  /// In tr, this message translates to:
  /// **'AI Analiz'**
  String get tabAiAnalysis;

  /// No description provided for @aiAnalysisHint.
  ///
  /// In tr, this message translates to:
  /// **'Yemeği çerçeve içine alın'**
  String get aiAnalysisHint;

  /// No description provided for @aiAnalyzing.
  ///
  /// In tr, this message translates to:
  /// **'AI analiz ediyor...'**
  String get aiAnalyzing;

  /// No description provided for @aiAnalysisResult.
  ///
  /// In tr, this message translates to:
  /// **'AI Analiz Sonucu'**
  String get aiAnalysisResult;

  /// No description provided for @aiEstimatedPortion.
  ///
  /// In tr, this message translates to:
  /// **'Tahmini porsiyon'**
  String get aiEstimatedPortion;

  /// No description provided for @aiConfidence.
  ///
  /// In tr, this message translates to:
  /// **'AI Doğruluk Tahmini'**
  String get aiConfidence;

  /// No description provided for @aiSaveToHistory.
  ///
  /// In tr, this message translates to:
  /// **'Geçmişe Kaydet'**
  String get aiSaveToHistory;

  /// No description provided for @aiRetake.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Çek'**
  String get aiRetake;

  /// No description provided for @aiSaved.
  ///
  /// In tr, this message translates to:
  /// **'AI analiz sonucu kaydedildi'**
  String get aiSaved;

  /// No description provided for @aiFailed.
  ///
  /// In tr, this message translates to:
  /// **'AI analiz başarısız oldu. Tekrar deneyin.'**
  String get aiFailed;

  /// No description provided for @aiServiceUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'AI servisi şu an çalışmıyor — yedek tarama kullanılıyor, sonuçlar daha az hassas olabilir.'**
  String get aiServiceUnavailable;

  /// No description provided for @aiServiceUnavailableNoFallback.
  ///
  /// In tr, this message translates to:
  /// **'AI servisi şu an çalışmıyor. Lütfen birkaç dakika sonra tekrar deneyin.'**
  String get aiServiceUnavailableNoFallback;

  /// No description provided for @aiNetworkError.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.'**
  String get aiNetworkError;

  /// No description provided for @aiConsentTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zekâ analizine izin veriyor musun?'**
  String get aiConsentTitle;

  /// No description provided for @aiConsentBody.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zekâ özelliklerini kullandığında çektiğin ya da seçtiğin fotoğraf, yazdığın öğün ve ürün metinleri ve Günlük Beslenme Koçu\'na sorduğun sorular; koç için ayrıca son 7 günün öğün özeti ve beslenme önceliklerin, OpenRouter üzerinden Google\'ın Gemini yapay zekâ modeline gönderilir. Adın ve e-postan gönderilmez.\n\nİzin vermezsen barkod okutma ve elle ekleme çalışmaya devam eder. İznini Profil > Gizlilik bölümünden geri alabilirsin.'**
  String get aiConsentBody;

  /// No description provided for @aiConsentAllow.
  ///
  /// In tr, this message translates to:
  /// **'İzin ver'**
  String get aiConsentAllow;

  /// No description provided for @aiConsentDecline.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi değil'**
  String get aiConsentDecline;

  /// No description provided for @aiConsentRequired.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zekâ analizi için izin vermedin; hiçbir veri gönderilmedi.'**
  String get aiConsentRequired;

  /// No description provided for @aiConsentSetting.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zekâ analizi'**
  String get aiConsentSetting;

  /// No description provided for @aiConsentSettingDescription.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafların, yazdığın metinler ve koç soruların OpenRouter üzerinden Google Gemini\'ye gönderilir. Kapatırsan gönderilmez.'**
  String get aiConsentSettingDescription;

  /// No description provided for @deleteAccountAppleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Apple onayı alınamadı'**
  String get deleteAccountAppleTitle;

  /// No description provided for @deleteAccountAppleMessage.
  ///
  /// In tr, this message translates to:
  /// **'Hesabını yine de silebilirsin, ama Apple hesabındaki NutriLens bağlantısı kalır. Onu iPhone\'da Ayarlar > adın > Apple ile Giriş Yap bölümünden kaldırabilirsin.'**
  String get deleteAccountAppleMessage;

  /// No description provided for @aiServiceDownTitle.
  ///
  /// In tr, this message translates to:
  /// **'AI Servisi Çalışmıyor'**
  String get aiServiceDownTitle;

  /// No description provided for @aiServiceDownBody.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler okuma servisi şu an yanıt vermiyor. Birkaç dakika sonra tekrar deneyin ya da içindekileri elle girin.'**
  String get aiServiceDownBody;

  /// No description provided for @tryAgain.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Dene'**
  String get tryAgain;

  /// No description provided for @aiLowConfidence.
  ///
  /// In tr, this message translates to:
  /// **'Düşük güven — sonuçlar tahminidir'**
  String get aiLowConfidence;

  /// No description provided for @aiEstimate.
  ///
  /// In tr, this message translates to:
  /// **'AI Tahmin'**
  String get aiEstimate;

  /// No description provided for @aiPackagedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Paketli Ürün Algılandı'**
  String get aiPackagedTitle;

  /// No description provided for @aiPackagedBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu bir paketli market ürünü gibi görünüyor. Doğru sağlık puanı için barkodunu okutmanı öneririz. Yine de yemek olarak analiz etmek istersen devam edebilirsin.'**
  String get aiPackagedBody;

  /// No description provided for @aiAnalyzeAnyway.
  ///
  /// In tr, this message translates to:
  /// **'Yine de analiz et'**
  String get aiAnalyzeAnyway;

  /// No description provided for @aiNotFoodTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yemek bulunamadı'**
  String get aiNotFoodTitle;

  /// No description provided for @aiNotFoodBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu fotoğrafta yiyecek ya da içecek göremedik, bu yüzden öğün olarak kaydetmiyoruz. Tabağını çerçeveye alıp tekrar çek.'**
  String get aiNotFoodBody;

  /// No description provided for @carbohydrates.
  ///
  /// In tr, this message translates to:
  /// **'Karbonhidrat'**
  String get carbohydrates;

  /// No description provided for @description.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama'**
  String get description;

  /// No description provided for @turkishCodex.
  ///
  /// In tr, this message translates to:
  /// **'Türk Kodeksi'**
  String get turkishCodex;

  /// No description provided for @riskLevel.
  ///
  /// In tr, this message translates to:
  /// **'Risk Seviyesi'**
  String get riskLevel;

  /// No description provided for @dietarySuitability.
  ///
  /// In tr, this message translates to:
  /// **'Diyet Uygunluğu'**
  String get dietarySuitability;

  /// No description provided for @vegan.
  ///
  /// In tr, this message translates to:
  /// **'Vegan'**
  String get vegan;

  /// No description provided for @vegetarian.
  ///
  /// In tr, this message translates to:
  /// **'Vejetaryen'**
  String get vegetarian;

  /// No description provided for @halal.
  ///
  /// In tr, this message translates to:
  /// **'Helal'**
  String get halal;

  /// No description provided for @bannedAdditive.
  ///
  /// In tr, this message translates to:
  /// **'Bu katkı maddesi EFSA veya Türk Gıda Kodeksi tarafından yasaklanmıştır.'**
  String get bannedAdditive;

  /// No description provided for @counterfeitWarningTitle.
  ///
  /// In tr, this message translates to:
  /// **'UYARI: Taklit/Tağşiş Listesinde!'**
  String get counterfeitWarningTitle;

  /// No description provided for @counterfeitViewSource.
  ///
  /// In tr, this message translates to:
  /// **'Tarım Bakanlığı kaynağını görüntüle'**
  String get counterfeitViewSource;

  /// No description provided for @counterfeitShareSource.
  ///
  /// In tr, this message translates to:
  /// **'Kaynak: T.C. Tarım ve Orman Bakanlığı'**
  String get counterfeitShareSource;

  /// No description provided for @counterfeitSyncing.
  ///
  /// In tr, this message translates to:
  /// **'Taklit ürün listesi güncelleniyor...'**
  String get counterfeitSyncing;

  /// No description provided for @noCounterfeitFound.
  ///
  /// In tr, this message translates to:
  /// **'Taklit ürün listesinde bulunamadı'**
  String get noCounterfeitFound;

  /// No description provided for @gaugeExcellent.
  ///
  /// In tr, this message translates to:
  /// **'Mükemmel'**
  String get gaugeExcellent;

  /// No description provided for @gaugeGood.
  ///
  /// In tr, this message translates to:
  /// **'İyi'**
  String get gaugeGood;

  /// No description provided for @gaugeModerate.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get gaugeModerate;

  /// No description provided for @gaugeWeak.
  ///
  /// In tr, this message translates to:
  /// **'Zayıf'**
  String get gaugeWeak;

  /// No description provided for @gaugeBad.
  ///
  /// In tr, this message translates to:
  /// **'Kötü'**
  String get gaugeBad;

  /// No description provided for @hpScoreLabel.
  ///
  /// In tr, this message translates to:
  /// **'HP Puanı'**
  String get hpScoreLabel;

  /// No description provided for @allergenWarningTitle.
  ///
  /// In tr, this message translates to:
  /// **'UYARI: Alerjen İçeriyor'**
  String get allergenWarningTitle;

  /// No description provided for @continueAsGuest.
  ///
  /// In tr, this message translates to:
  /// **'Misafir olarak devam et'**
  String get continueAsGuest;

  /// No description provided for @guestUser.
  ///
  /// In tr, this message translates to:
  /// **'Misafir Kullanıcısı'**
  String get guestUser;

  /// No description provided for @guestDataLocal.
  ///
  /// In tr, this message translates to:
  /// **'Verilerin sadece bu cihazda'**
  String get guestDataLocal;

  /// No description provided for @createAccountBackupTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesap aç, verilerini yedekle'**
  String get createAccountBackupTitle;

  /// No description provided for @createAccountBackupSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Tarama geçmişin, öğünlerin her cihazda'**
  String get createAccountBackupSubtitle;

  /// No description provided for @guestLastFreeScan.
  ///
  /// In tr, this message translates to:
  /// **'Son ücretsiz taraman. Kayıt olursan tüm geçmişin saklanır.'**
  String get guestLastFreeScan;

  /// No description provided for @guestLastDailyScan.
  ///
  /// In tr, this message translates to:
  /// **'Bugünün son taraması! Yarın 2 hak daha kazanırsın.'**
  String get guestLastDailyScan;

  /// No description provided for @cameraRationaleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kamera izni gerekiyor'**
  String get cameraRationaleTitle;

  /// No description provided for @cameraRationaleBody.
  ///
  /// In tr, this message translates to:
  /// **'Tabağını ya da ürün barkodunu çekebilmemiz için kamera erişimi gerekiyor. Kamerayı yalnızca sen tarama yaparken kullanırız.'**
  String get cameraRationaleBody;

  /// No description provided for @cameraRationaleContinue.
  ///
  /// In tr, this message translates to:
  /// **'Devam et'**
  String get cameraRationaleContinue;

  /// No description provided for @cameraRationaleNotNow.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi değil'**
  String get cameraRationaleNotNow;

  /// No description provided for @guestScanLimitTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü tarama hakkın bitti'**
  String get guestScanLimitTitle;

  /// No description provided for @guestScanLimitMessage.
  ///
  /// In tr, this message translates to:
  /// **'Yarın 2 ücretsiz tarama daha kazanırsın. Hesap açarsan tarama geçmişin her cihazda görünür.'**
  String get guestScanLimitMessage;

  /// No description provided for @guestFeatureLockedTitle.
  ///
  /// In tr, this message translates to:
  /// **'{feature} için hesap gerekli'**
  String guestFeatureLockedTitle(String feature);

  /// No description provided for @guestFeatureLockedMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bu özellik bulutta saklanır. Hesap açıp giriş yapınca aktif olur.'**
  String get guestFeatureLockedMessage;

  /// No description provided for @createAccountCta.
  ///
  /// In tr, this message translates to:
  /// **'Hesap aç'**
  String get createAccountCta;

  /// No description provided for @notNow.
  ///
  /// In tr, this message translates to:
  /// **'Şu an değil'**
  String get notNow;

  /// No description provided for @guestValueCtaTitle.
  ///
  /// In tr, this message translates to:
  /// **'Öğünün kaydedildi 🎉'**
  String get guestValueCtaTitle;

  /// No description provided for @guestValueCtaMessage.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz hesap açarsan tarama geçmişin her cihazda seninle olur; favorilerini ve kara listeni de kullanabilirsin. Öğün yedeği Premium\'da.'**
  String get guestValueCtaMessage;

  /// No description provided for @guestValueCtaAction.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz hesap aç'**
  String get guestValueCtaAction;

  /// No description provided for @featureFavorites.
  ///
  /// In tr, this message translates to:
  /// **'Favoriler'**
  String get featureFavorites;

  /// No description provided for @featureProductInfo.
  ///
  /// In tr, this message translates to:
  /// **'Bilgi ekleme'**
  String get featureProductInfo;

  /// No description provided for @featureBlacklist.
  ///
  /// In tr, this message translates to:
  /// **'Kara liste'**
  String get featureBlacklist;

  /// No description provided for @featurePremium.
  ///
  /// In tr, this message translates to:
  /// **'Premium'**
  String get featurePremium;

  /// No description provided for @migrationTitle.
  ///
  /// In tr, this message translates to:
  /// **'Misafir verilerin var'**
  String get migrationTitle;

  /// No description provided for @migrationMessage.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazda {dataLine} bulunuyor. Bunları yeni hesabına yükleyelim mi?'**
  String migrationMessage(String dataLine);

  /// No description provided for @migrationYes.
  ///
  /// In tr, this message translates to:
  /// **'Evet, hesabıma yükle'**
  String get migrationYes;

  /// No description provided for @migrationNo.
  ///
  /// In tr, this message translates to:
  /// **'Sıfırdan başla'**
  String get migrationNo;

  /// No description provided for @scanCountUnit.
  ///
  /// In tr, this message translates to:
  /// **'{count} tarama'**
  String scanCountUnit(int count);

  /// No description provided for @mealCountUnit.
  ///
  /// In tr, this message translates to:
  /// **'{count} öğün'**
  String mealCountUnit(int count);

  /// No description provided for @forgotPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifremi unuttum'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In tr, this message translates to:
  /// **'Şifreni mi unuttun?'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesabına bağlı email adresini gir, sıfırlama bağlantısı gönderelim.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @sendResetLink.
  ///
  /// In tr, this message translates to:
  /// **'Sıfırlama bağlantısı gönder'**
  String get sendResetLink;

  /// No description provided for @resetLinkSentTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı gönderildi'**
  String get resetLinkSentTitle;

  /// No description provided for @resetLinkSentMessage.
  ///
  /// In tr, this message translates to:
  /// **'Email kutunu kontrol et. Bağlantıya dokunarak yeni şifreni belirleyebilirsin.'**
  String get resetLinkSentMessage;

  /// No description provided for @backToLogin.
  ///
  /// In tr, this message translates to:
  /// **'Girişe dön'**
  String get backToLogin;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre belirle'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesabını korumak için güçlü bir şifre seç.'**
  String get resetPasswordSubtitle;

  /// No description provided for @newPassword.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifre'**
  String get newPassword;

  /// No description provided for @updatePassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifreyi güncelle'**
  String get updatePassword;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In tr, this message translates to:
  /// **'Şifreler eşleşmiyor'**
  String get passwordsDontMatch;

  /// No description provided for @passwordUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Şifren güncellendi'**
  String get passwordUpdated;

  /// No description provided for @enterPasswordAgain.
  ///
  /// In tr, this message translates to:
  /// **'Şifre tekrar girin'**
  String get enterPasswordAgain;

  /// No description provided for @guestScanCounter.
  ///
  /// In tr, this message translates to:
  /// **'{remaining}/5 ücretsiz tarama'**
  String guestScanCounter(int remaining);

  /// No description provided for @guestScanCounterDaily.
  ///
  /// In tr, this message translates to:
  /// **'Bugün {remaining}/2 tarama hakkı'**
  String guestScanCounterDaily(int remaining);

  /// No description provided for @appVersion.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm'**
  String get appVersion;

  /// No description provided for @testCrashReporting.
  ///
  /// In tr, this message translates to:
  /// **'Crash raporlamayı test et'**
  String get testCrashReporting;

  /// No description provided for @myMeals.
  ///
  /// In tr, this message translates to:
  /// **'Öğünlerim'**
  String get myMeals;

  /// No description provided for @productsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ürünler'**
  String get productsTitle;

  /// No description provided for @trendsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Trendler'**
  String get trendsTitle;

  /// No description provided for @allMeals.
  ///
  /// In tr, this message translates to:
  /// **'Tüm öğünler'**
  String get allMeals;

  /// No description provided for @trendsWaterValue.
  ///
  /// In tr, this message translates to:
  /// **'{value} bardak'**
  String trendsWaterValue(String value);

  /// No description provided for @trendsNoRecord.
  ///
  /// In tr, this message translates to:
  /// **'Bu dönemde kayıt yok'**
  String get trendsNoRecord;

  /// No description provided for @trendsWeightChange.
  ///
  /// In tr, this message translates to:
  /// **'Bu dönemde {change} kg'**
  String trendsWeightChange(String change);

  /// No description provided for @feedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Akışım'**
  String get feedTitle;

  /// No description provided for @feedYesterday.
  ///
  /// In tr, this message translates to:
  /// **'Dün'**
  String get feedYesterday;

  /// No description provided for @feedEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bugün henüz bir şey yok. İlk öğününü ya da bir bardak suyu ekle.'**
  String get feedEmpty;

  /// No description provided for @feedKcal.
  ///
  /// In tr, this message translates to:
  /// **'{value} kcal'**
  String feedKcal(String value);

  /// No description provided for @mealsLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Öğünler yüklenemedi.'**
  String get mealsLoadError;

  /// No description provided for @scoreLabel.
  ///
  /// In tr, this message translates to:
  /// **'Skor'**
  String get scoreLabel;

  /// No description provided for @deleteMealTitle.
  ///
  /// In tr, this message translates to:
  /// **'Öğünü sil'**
  String get deleteMealTitle;

  /// No description provided for @deleteMealConfirm.
  ///
  /// In tr, this message translates to:
  /// **'\"{name}\" silinsin mi?'**
  String deleteMealConfirm(String name);

  /// No description provided for @noMealsYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz öğün yok'**
  String get noMealsYet;

  /// No description provided for @noMealsHint.
  ///
  /// In tr, this message translates to:
  /// **'Tarama ekranındaki AI Analizi ile yemeğini fotoğraflayıp buraya kaydedebilirsin.'**
  String get noMealsHint;

  /// No description provided for @dailyCalorieSummary.
  ///
  /// In tr, this message translates to:
  /// **'{consumed} / {target} kcal'**
  String dailyCalorieSummary(int consumed, int target);

  /// No description provided for @dailyCalorieOver.
  ///
  /// In tr, this message translates to:
  /// **'Hedefin {over} kcal üzerindesin'**
  String dailyCalorieOver(int over);

  /// No description provided for @ingredientsTitle.
  ///
  /// In tr, this message translates to:
  /// **'İçerik'**
  String get ingredientsTitle;

  /// No description provided for @confidenceSuffix.
  ///
  /// In tr, this message translates to:
  /// **'güven'**
  String get confidenceSuffix;

  /// No description provided for @aiConfidenceHint.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zekânın tespit ettiği yemek, porsiyon ve kalori tahmininden ne kadar emin olduğunu gösterir.'**
  String get aiConfidenceHint;

  /// No description provided for @risk1.
  ///
  /// In tr, this message translates to:
  /// **'Risksiz'**
  String get risk1;

  /// No description provided for @risk2.
  ///
  /// In tr, this message translates to:
  /// **'Az riskli'**
  String get risk2;

  /// No description provided for @risk3.
  ///
  /// In tr, this message translates to:
  /// **'Orta riskli'**
  String get risk3;

  /// No description provided for @risk4.
  ///
  /// In tr, this message translates to:
  /// **'Riskli'**
  String get risk4;

  /// No description provided for @risk5.
  ///
  /// In tr, this message translates to:
  /// **'Çok riskli'**
  String get risk5;

  /// No description provided for @mealSavedToast.
  ///
  /// In tr, this message translates to:
  /// **'Öğün kaydedildi'**
  String get mealSavedToast;

  /// No description provided for @mealReminderTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bugün ne yedin?'**
  String get mealReminderTitle;

  /// No description provided for @mealReminderBody.
  ///
  /// In tr, this message translates to:
  /// **'Öğününü ekle, HP Skor\'unu takip et.'**
  String get mealReminderBody;

  /// No description provided for @mealNameLabel.
  ///
  /// In tr, this message translates to:
  /// **'Öğün adı'**
  String get mealNameLabel;

  /// No description provided for @mealSourceLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kaynak'**
  String get mealSourceLabel;

  /// No description provided for @editMeal.
  ///
  /// In tr, this message translates to:
  /// **'Öğünü Düzenle'**
  String get editMeal;

  /// No description provided for @caloriesLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kalori'**
  String get caloriesLabel;

  /// No description provided for @mealUpdatedToast.
  ///
  /// In tr, this message translates to:
  /// **'Öğün güncellendi'**
  String get mealUpdatedToast;

  /// No description provided for @estimatedContent.
  ///
  /// In tr, this message translates to:
  /// **'Tahmini içerik'**
  String get estimatedContent;

  /// No description provided for @recalculate.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden Hesapla'**
  String get recalculate;

  /// No description provided for @recalcHint.
  ///
  /// In tr, this message translates to:
  /// **'İçeriği düzenle ve/veya porsiyon notu ekle; ikisini de hesaba katar.'**
  String get recalcHint;

  /// No description provided for @saveToMeals.
  ///
  /// In tr, this message translates to:
  /// **'Öğünlere kaydet'**
  String get saveToMeals;

  /// No description provided for @portionQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Ne kadar yedin?'**
  String get portionQuestion;

  /// No description provided for @portionLittle.
  ///
  /// In tr, this message translates to:
  /// **'Az'**
  String get portionLittle;

  /// No description provided for @portionNormal.
  ///
  /// In tr, this message translates to:
  /// **'Normal'**
  String get portionNormal;

  /// No description provided for @portionLots.
  ///
  /// In tr, this message translates to:
  /// **'Bol'**
  String get portionLots;

  /// No description provided for @portionTwoServings.
  ///
  /// In tr, this message translates to:
  /// **'İki kişilik'**
  String get portionTwoServings;

  /// No description provided for @recalcFailedNutrition.
  ///
  /// In tr, this message translates to:
  /// **'Besin değerleri hesaplanamadı, tekrar dene.'**
  String get recalcFailedNutrition;

  /// No description provided for @recalcFailed.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden hesaplama başarısız.'**
  String get recalcFailed;

  /// No description provided for @mealTypeBreakfast.
  ///
  /// In tr, this message translates to:
  /// **'Kahvaltı'**
  String get mealTypeBreakfast;

  /// No description provided for @mealTypeLunch.
  ///
  /// In tr, this message translates to:
  /// **'Öğlen Yemeği'**
  String get mealTypeLunch;

  /// No description provided for @mealTypeDinner.
  ///
  /// In tr, this message translates to:
  /// **'Akşam Yemeği'**
  String get mealTypeDinner;

  /// No description provided for @mealTypeSnack.
  ///
  /// In tr, this message translates to:
  /// **'Ara Öğün'**
  String get mealTypeSnack;

  /// No description provided for @caloriePeriodWeek.
  ///
  /// In tr, this message translates to:
  /// **'Hafta'**
  String get caloriePeriodWeek;

  /// No description provided for @caloriePeriodMonth.
  ///
  /// In tr, this message translates to:
  /// **'Ay'**
  String get caloriePeriodMonth;

  /// No description provided for @caloriePeriodYear.
  ///
  /// In tr, this message translates to:
  /// **'Yıl'**
  String get caloriePeriodYear;

  /// No description provided for @macroProtein.
  ///
  /// In tr, this message translates to:
  /// **'Protein'**
  String get macroProtein;

  /// No description provided for @macroCarbs.
  ///
  /// In tr, this message translates to:
  /// **'Karbonhidrat'**
  String get macroCarbs;

  /// No description provided for @macroFat.
  ///
  /// In tr, this message translates to:
  /// **'Yağ'**
  String get macroFat;

  /// No description provided for @macroLevelLow.
  ///
  /// In tr, this message translates to:
  /// **'Düşük'**
  String get macroLevelLow;

  /// No description provided for @macroLevelNormal.
  ///
  /// In tr, this message translates to:
  /// **'Normal'**
  String get macroLevelNormal;

  /// No description provided for @macroLevelHigh.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek'**
  String get macroLevelHigh;

  /// No description provided for @calorieChartEmptyPeriod.
  ///
  /// In tr, this message translates to:
  /// **'Bu dönemde kayıtlı öğün yok'**
  String get calorieChartEmptyPeriod;

  /// No description provided for @calorieCardAverageDaily.
  ///
  /// In tr, this message translates to:
  /// **'Günlük ortalama'**
  String get calorieCardAverageDaily;

  /// No description provided for @mealBrandHomemade.
  ///
  /// In tr, this message translates to:
  /// **'Ev yapımı'**
  String get mealBrandHomemade;

  /// No description provided for @mealBrandReadyMade.
  ///
  /// In tr, this message translates to:
  /// **'Hazır Gıda'**
  String get mealBrandReadyMade;

  /// No description provided for @additiveNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu katkı maddesi hakkında bilgi bulunamadı.'**
  String get additiveNotFound;

  /// No description provided for @dietarySuitabilityNote.
  ///
  /// In tr, this message translates to:
  /// **'Tespit edilen katkı ve içeriklerden tahmin edilmiştir — sertifika değildir.'**
  String get dietarySuitabilityNote;

  /// No description provided for @aiQuotaExhausted.
  ///
  /// In tr, this message translates to:
  /// **'AI analizi yoğunluk nedeniyle geçici olarak kullanılamıyor. Lütfen daha sonra tekrar deneyin.'**
  String get aiQuotaExhausted;

  /// No description provided for @emailAlreadyRegistered.
  ///
  /// In tr, this message translates to:
  /// **'Bu e-posta zaten kayıtlı — giriş yapmayı veya \'Şifremi unuttum\'u deneyin.'**
  String get emailAlreadyRegistered;

  /// No description provided for @verificationEmailResent.
  ///
  /// In tr, this message translates to:
  /// **'Yeni doğrulama maili gönderildi'**
  String get verificationEmailResent;

  /// No description provided for @emailSendFailed.
  ///
  /// In tr, this message translates to:
  /// **'Mail gönderilemedi: {error}'**
  String emailSendFailed(Object error);

  /// No description provided for @emailHint.
  ///
  /// In tr, this message translates to:
  /// **'ornek@email.com'**
  String get emailHint;

  /// No description provided for @orSeparator.
  ///
  /// In tr, this message translates to:
  /// **'ya da'**
  String get orSeparator;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In tr, this message translates to:
  /// **'Zaten hesabın var mı?'**
  String get alreadyHaveAccount;

  /// No description provided for @verifyYourEmail.
  ///
  /// In tr, this message translates to:
  /// **'Email adresini doğrula'**
  String get verifyYourEmail;

  /// No description provided for @verificationLinkPrefix.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama bağlantısı '**
  String get verificationLinkPrefix;

  /// No description provided for @verificationLinkSuffix.
  ///
  /// In tr, this message translates to:
  /// **' adresine gönderildi. Bağlantıya **telefonundan** dokun, hesabın aktif olsun.'**
  String get verificationLinkSuffix;

  /// No description provided for @checkSpamFolder.
  ///
  /// In tr, this message translates to:
  /// **'Spam / Gereksiz klasörünü de kontrol et. Yeni gönderici domaini olduğu için bazı sağlayıcılar ilk maili oraya atabilir.'**
  String get checkSpamFolder;

  /// No description provided for @resendEmail.
  ///
  /// In tr, this message translates to:
  /// **'Maili tekrar gönder'**
  String get resendEmail;

  /// No description provided for @scanLimitNetworkError.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı kurulamadı. Tarama limitini doğrulamak için internete bağlan.'**
  String get scanLimitNetworkError;

  /// No description provided for @editIngredientsHint.
  ///
  /// In tr, this message translates to:
  /// **'İçerik ekle veya düzenle...'**
  String get editIngredientsHint;

  /// No description provided for @portionNoteLabel.
  ///
  /// In tr, this message translates to:
  /// **'Porsiyon notu (opsiyonel)'**
  String get portionNoteLabel;

  /// No description provided for @portionNoteHint.
  ///
  /// In tr, this message translates to:
  /// **'Örn: \"yarım porsiyon\" · \"tabağın yarısı kaldı, full hesapla\" · \"300 g yedim\"'**
  String get portionNoteHint;

  /// No description provided for @favoritesLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Favoriler yüklenemedi'**
  String get favoritesLoadError;

  /// No description provided for @ocrPreparingImage.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf hazırlanıyor...'**
  String get ocrPreparingImage;

  /// No description provided for @ocrAnalyzingWithAi.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zeka ile analiz ediliyor...'**
  String get ocrAnalyzingWithAi;

  /// No description provided for @ocrFillingForm.
  ///
  /// In tr, this message translates to:
  /// **'Sonuçlar forma yazılıyor...'**
  String get ocrFillingForm;

  /// No description provided for @premiumTitle.
  ///
  /// In tr, this message translates to:
  /// **'NutriLens Premium'**
  String get premiumTitle;

  /// No description provided for @premiumRestore.
  ///
  /// In tr, this message translates to:
  /// **'Geri Yükle'**
  String get premiumRestore;

  /// No description provided for @premiumActivated.
  ///
  /// In tr, this message translates to:
  /// **'Premium aktif! 🎉'**
  String get premiumActivated;

  /// No description provided for @premiumFeatureUnlimitedScans.
  ///
  /// In tr, this message translates to:
  /// **'Sınırsız tarama'**
  String get premiumFeatureUnlimitedScans;

  /// No description provided for @premiumFeatureNoAds.
  ///
  /// In tr, this message translates to:
  /// **'Reklamsız deneyim'**
  String get premiumFeatureNoAds;

  /// No description provided for @premiumFeatureUnlimitedAi.
  ///
  /// In tr, this message translates to:
  /// **'Sınırsız AI tarama'**
  String get premiumFeatureUnlimitedAi;

  /// No description provided for @premiumFeaturePrioritySupport.
  ///
  /// In tr, this message translates to:
  /// **'Öncelikli destek'**
  String get premiumFeaturePrioritySupport;

  /// No description provided for @premiumFeatureCloudSync.
  ///
  /// In tr, this message translates to:
  /// **'Öğünler cihazlar arası senkronize olsun'**
  String get premiumFeatureCloudSync;

  /// No description provided for @premiumFeatureComparison.
  ///
  /// In tr, this message translates to:
  /// **'Ürünleri detaylı kıyasla'**
  String get premiumFeatureComparison;

  /// No description provided for @premiumFeatureDetailedNutrition.
  ///
  /// In tr, this message translates to:
  /// **'Ayrıntılı besin değerleri tablosu'**
  String get premiumFeatureDetailedNutrition;

  /// No description provided for @premiumPlanAnnual.
  ///
  /// In tr, this message translates to:
  /// **'Yıllık'**
  String get premiumPlanAnnual;

  /// No description provided for @premiumPlanMonthly.
  ///
  /// In tr, this message translates to:
  /// **'Aylık'**
  String get premiumPlanMonthly;

  /// No description provided for @premiumPerMonth.
  ///
  /// In tr, this message translates to:
  /// **'{price}/ay'**
  String premiumPerMonth(Object price);

  /// No description provided for @premiumBilledAnnually.
  ///
  /// In tr, this message translates to:
  /// **'Yıllık {price} olarak faturalandırılır'**
  String premiumBilledAnnually(Object price);

  /// No description provided for @premiumSaveBadge.
  ///
  /// In tr, this message translates to:
  /// **'%{percent} tasarruf'**
  String premiumSaveBadge(Object percent);

  /// No description provided for @premiumMostPopular.
  ///
  /// In tr, this message translates to:
  /// **'En popüler'**
  String get premiumMostPopular;

  /// No description provided for @premiumTrialBadge.
  ///
  /// In tr, this message translates to:
  /// **'{days} gün ücretsiz'**
  String premiumTrialBadge(Object days);

  /// No description provided for @premiumTrialCta.
  ///
  /// In tr, this message translates to:
  /// **'{days} Gün Ücretsiz Dene'**
  String premiumTrialCta(Object days);

  /// No description provided for @premiumContinueCta.
  ///
  /// In tr, this message translates to:
  /// **'Premium\'a Geç'**
  String get premiumContinueCta;

  /// No description provided for @premiumFeatureLockedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu özellik Premium\'da'**
  String get premiumFeatureLockedTitle;

  /// No description provided for @premiumAutoRenewNote.
  ///
  /// In tr, this message translates to:
  /// **'Abonelik otomatik yenilenir. İstediğin zaman iptal edebilirsin.'**
  String get premiumAutoRenewNote;

  /// No description provided for @premiumTrialAutoRenewNote.
  ///
  /// In tr, this message translates to:
  /// **'Deneme bittiğinde ücretli aboneliğe geçer. Deneme süresince istediğin zaman iptal edebilirsin.'**
  String get premiumTrialAutoRenewNote;

  /// No description provided for @premiumTrustCancelAnytime.
  ///
  /// In tr, this message translates to:
  /// **'İstediğin an iptal'**
  String get premiumTrustCancelAnytime;

  /// No description provided for @premiumTrustSecurePayment.
  ///
  /// In tr, this message translates to:
  /// **'Güvenli ödeme'**
  String get premiumTrustSecurePayment;

  /// No description provided for @premiumTrustInstantAccess.
  ///
  /// In tr, this message translates to:
  /// **'Anında erişim'**
  String get premiumTrustInstantAccess;

  /// No description provided for @premiumPackagesLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Abonelik paketleri yüklenemedi.\nİnternet bağlantınızı kontrol edin.'**
  String get premiumPackagesLoadError;

  /// No description provided for @premiumPackagesUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Paketler yüklenemedi.'**
  String get premiumPackagesUnavailable;

  /// No description provided for @premiumPurchaseFailed.
  ///
  /// In tr, this message translates to:
  /// **'Satın alma tamamlanamadı. Lütfen tekrar deneyin.'**
  String get premiumPurchaseFailed;

  /// No description provided for @premiumPurchaseUnexpectedError.
  ///
  /// In tr, this message translates to:
  /// **'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.'**
  String get premiumPurchaseUnexpectedError;

  /// No description provided for @premiumRestored.
  ///
  /// In tr, this message translates to:
  /// **'Abonelik geri yüklendi!'**
  String get premiumRestored;

  /// No description provided for @premiumNoActiveSubscription.
  ///
  /// In tr, this message translates to:
  /// **'Aktif abonelik bulunamadı.'**
  String get premiumNoActiveSubscription;

  /// No description provided for @premiumErrorNetwork.
  ///
  /// In tr, this message translates to:
  /// **'İnternet bağlantınızı kontrol edin.'**
  String get premiumErrorNetwork;

  /// No description provided for @premiumErrorPaymentPending.
  ///
  /// In tr, this message translates to:
  /// **'Ödeme onay bekliyor. Birkaç dakika içinde aktifleşecek.'**
  String get premiumErrorPaymentPending;

  /// No description provided for @premiumErrorProductUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürün şu anda satın alınamıyor.'**
  String get premiumErrorProductUnavailable;

  /// No description provided for @premiumErrorAlreadyPurchased.
  ///
  /// In tr, this message translates to:
  /// **'Bu abonelik zaten aktif. \"Geri Yükle\" seçeneğini deneyin.'**
  String get premiumErrorAlreadyPurchased;

  /// No description provided for @premiumErrorStoreProblem.
  ///
  /// In tr, this message translates to:
  /// **'Mağaza geçici bir sorun yaşıyor. Lütfen tekrar deneyin.'**
  String get premiumErrorStoreProblem;

  /// No description provided for @premiumPrivacyPolicy.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik Politikası'**
  String get premiumPrivacyPolicy;

  /// No description provided for @premiumTermsOfUse.
  ///
  /// In tr, this message translates to:
  /// **'Kullanım Koşulları'**
  String get premiumTermsOfUse;

  /// No description provided for @scanLimitTitle.
  ///
  /// In tr, this message translates to:
  /// **'Günlük Tarama Hakkın Doldu'**
  String get scanLimitTitle;

  /// No description provided for @scanLimitSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Premium üyelikle sınırsız tarama yapabilirsin.'**
  String get scanLimitSubtitle;

  /// No description provided for @scanLimitGoPremium.
  ///
  /// In tr, this message translates to:
  /// **'Premium\'a Geç'**
  String get scanLimitGoPremium;

  /// No description provided for @scanLimitWatchAd.
  ///
  /// In tr, this message translates to:
  /// **'Reklam İzle → +1 Tarama'**
  String get scanLimitWatchAd;

  /// No description provided for @scanLimitClose.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get scanLimitClose;

  /// No description provided for @enterBarcodeManually.
  ///
  /// In tr, this message translates to:
  /// **'Barkodu El ile Girin'**
  String get enterBarcodeManually;

  /// No description provided for @noBarcodeInPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Bu fotoğrafta barkod bulunamadı. Barkodun net göründüğü bir fotoğraf seçin.'**
  String get noBarcodeInPhoto;

  /// No description provided for @galleryPhotoError.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf açılamadı. Lütfen başka bir fotoğraf deneyin.'**
  String get galleryPhotoError;

  /// No description provided for @barcodeInputHint.
  ///
  /// In tr, this message translates to:
  /// **'8 veya 13 haneli barkod girin'**
  String get barcodeInputHint;

  /// No description provided for @barcodeInputLabel.
  ///
  /// In tr, this message translates to:
  /// **'Barkod'**
  String get barcodeInputLabel;

  /// No description provided for @search.
  ///
  /// In tr, this message translates to:
  /// **'Ara'**
  String get search;

  /// No description provided for @startFree.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz başla'**
  String get startFree;

  /// No description provided for @alreadyHaveAccountSignIn.
  ///
  /// In tr, this message translates to:
  /// **'Zaten hesabım var'**
  String get alreadyHaveAccountSignIn;

  /// No description provided for @verifyIngredientsTitle.
  ///
  /// In tr, this message translates to:
  /// **'İçerik Doğrulama'**
  String get verifyIngredientsTitle;

  /// No description provided for @ocrIngredientsHint.
  ///
  /// In tr, this message translates to:
  /// **'OCR ile okunan içindekiler metni...'**
  String get ocrIngredientsHint;

  /// No description provided for @hideRawOcr.
  ///
  /// In tr, this message translates to:
  /// **'Ham OCR metnini gizle'**
  String get hideRawOcr;

  /// No description provided for @showRawOcr.
  ///
  /// In tr, this message translates to:
  /// **'Ham OCR metnini göster'**
  String get showRawOcr;

  /// No description provided for @detectedAdditives.
  ///
  /// In tr, this message translates to:
  /// **'Tespit Edilen Katkı Maddeleri'**
  String get detectedAdditives;

  /// No description provided for @unknownECodes.
  ///
  /// In tr, this message translates to:
  /// **'Veritabanında Bulunamayan E Kodları'**
  String get unknownECodes;

  /// No description provided for @ocrConfidence.
  ///
  /// In tr, this message translates to:
  /// **'OCR Güvenilirlik: %{percent}'**
  String ocrConfidence(String percent);

  /// No description provided for @retakePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Çek'**
  String get retakePhoto;

  /// No description provided for @confirmAndSave.
  ///
  /// In tr, this message translates to:
  /// **'Onayla ve Kaydet'**
  String get confirmAndSave;

  /// No description provided for @ingredientsSectionNotFound.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler Bölümü Bulunamadı'**
  String get ingredientsSectionNotFound;

  /// No description provided for @ingredientsSectionNotFoundBody.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafta \"İçindekiler:\" yazan bölüm okunamadı. Lütfen:\n\n• Paketi düz tutun (yazılar yatay olsun)\n• İçindekiler yazan kısmı ortalayın\n• Işık yansımasından kaçının\n• Yazı net ve okunabilir mesafede olsun'**
  String get ingredientsSectionNotFoundBody;

  /// No description provided for @textUnreadable.
  ///
  /// In tr, this message translates to:
  /// **'Metin Okunamadı'**
  String get textUnreadable;

  /// No description provided for @textUnreadableBody.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler listesi okunamadı. Lütfen daha yakın ve net bir fotoğraf çekin.'**
  String get textUnreadableBody;

  /// No description provided for @ingredientsPhotoTitle.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler Fotoğrafı'**
  String get ingredientsPhotoTitle;

  /// No description provided for @analyzingIngredients.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler analiz ediliyor...'**
  String get analyzingIngredients;

  /// No description provided for @photographIngredientsList.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler listesinin fotoğrafını çekin'**
  String get photographIngredientsList;

  /// No description provided for @tipHoldFlat.
  ///
  /// In tr, this message translates to:
  /// **'Paketi düz tutun, yazılar yatay olsun'**
  String get tipHoldFlat;

  /// No description provided for @tipCenterIngredients.
  ///
  /// In tr, this message translates to:
  /// **'\"İçindekiler\" yazan bölümü ortalayın'**
  String get tipCenterIngredients;

  /// No description provided for @tipAvoidGlare.
  ///
  /// In tr, this message translates to:
  /// **'Parlama/yansımadan kaçının'**
  String get tipAvoidGlare;

  /// No description provided for @tipZoomIn.
  ///
  /// In tr, this message translates to:
  /// **'Yazılar net okunabilsin — yakınlaşın'**
  String get tipZoomIn;

  /// No description provided for @welcomeBack.
  ///
  /// In tr, this message translates to:
  /// **'Hoş geldin'**
  String get welcomeBack;

  /// No description provided for @nutritionFacts100g.
  ///
  /// In tr, this message translates to:
  /// **'Besin Değerleri (100g)'**
  String get nutritionFacts100g;

  /// No description provided for @energyLabel.
  ///
  /// In tr, this message translates to:
  /// **'Enerji'**
  String get energyLabel;

  /// No description provided for @carbohydrateShort.
  ///
  /// In tr, this message translates to:
  /// **'Karbonhidrat'**
  String get carbohydrateShort;

  /// No description provided for @noIngredientInfo.
  ///
  /// In tr, this message translates to:
  /// **'İçerik bilgisi mevcut değil'**
  String get noIngredientInfo;

  /// No description provided for @collapse.
  ///
  /// In tr, this message translates to:
  /// **'Daralt'**
  String get collapse;

  /// No description provided for @expand.
  ///
  /// In tr, this message translates to:
  /// **'Genişlet'**
  String get expand;

  /// No description provided for @riskLow.
  ///
  /// In tr, this message translates to:
  /// **'Düşük Risk'**
  String get riskLow;

  /// No description provided for @riskAcceptable.
  ///
  /// In tr, this message translates to:
  /// **'Kabul Edilebilir'**
  String get riskAcceptable;

  /// No description provided for @riskModerate.
  ///
  /// In tr, this message translates to:
  /// **'Orta Risk'**
  String get riskModerate;

  /// No description provided for @riskHigh.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek Risk'**
  String get riskHigh;

  /// No description provided for @riskDangerous.
  ///
  /// In tr, this message translates to:
  /// **'Tehlikeli'**
  String get riskDangerous;

  /// No description provided for @unknownProduct.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen Ürün'**
  String get unknownProduct;

  /// No description provided for @communityContribution.
  ///
  /// In tr, this message translates to:
  /// **'Topluluk Katkısı'**
  String get communityContribution;

  /// No description provided for @partialAnalysisNoNutrition.
  ///
  /// In tr, this message translates to:
  /// **'Besin değerleri bilinmediği için kısmi analiz'**
  String get partialAnalysisNoNutrition;

  /// No description provided for @premiumBenefits.
  ///
  /// In tr, this message translates to:
  /// **'Sınırsız tarama, reklamsız'**
  String get premiumBenefits;

  /// No description provided for @catMilk.
  ///
  /// In tr, this message translates to:
  /// **'Süt'**
  String get catMilk;

  /// No description provided for @catYogurt.
  ///
  /// In tr, this message translates to:
  /// **'Yoğurt'**
  String get catYogurt;

  /// No description provided for @catCheese.
  ///
  /// In tr, this message translates to:
  /// **'Peynir'**
  String get catCheese;

  /// No description provided for @catButterMargarine.
  ///
  /// In tr, this message translates to:
  /// **'Tereyağı / Margarin'**
  String get catButterMargarine;

  /// No description provided for @catBiscuitCracker.
  ///
  /// In tr, this message translates to:
  /// **'Bisküvi / Kraker'**
  String get catBiscuitCracker;

  /// No description provided for @catChocolate.
  ///
  /// In tr, this message translates to:
  /// **'Çikolata'**
  String get catChocolate;

  /// No description provided for @catCandy.
  ///
  /// In tr, this message translates to:
  /// **'Şekerleme'**
  String get catCandy;

  /// No description provided for @catChipsSnack.
  ///
  /// In tr, this message translates to:
  /// **'Cips / Atıştırmalık'**
  String get catChipsSnack;

  /// No description provided for @catNuts.
  ///
  /// In tr, this message translates to:
  /// **'Kuruyemiş'**
  String get catNuts;

  /// No description provided for @catSoda.
  ///
  /// In tr, this message translates to:
  /// **'Gazlı içecek'**
  String get catSoda;

  /// No description provided for @catJuice.
  ///
  /// In tr, this message translates to:
  /// **'Meyve suyu'**
  String get catJuice;

  /// No description provided for @catWater.
  ///
  /// In tr, this message translates to:
  /// **'Su / Maden suyu'**
  String get catWater;

  /// No description provided for @catCoffeeTea.
  ///
  /// In tr, this message translates to:
  /// **'Kahve / Çay'**
  String get catCoffeeTea;

  /// No description provided for @catBread.
  ///
  /// In tr, this message translates to:
  /// **'Ekmek / Unlu mamul'**
  String get catBread;

  /// No description provided for @catCereal.
  ///
  /// In tr, this message translates to:
  /// **'Kahvaltılık gevrek'**
  String get catCereal;

  /// No description provided for @catReadyMeal.
  ///
  /// In tr, this message translates to:
  /// **'Hazır yemek / Konserve'**
  String get catReadyMeal;

  /// No description provided for @catSauce.
  ///
  /// In tr, this message translates to:
  /// **'Sos'**
  String get catSauce;

  /// No description provided for @catJamHoney.
  ///
  /// In tr, this message translates to:
  /// **'Reçel / Bal'**
  String get catJamHoney;

  /// No description provided for @catMeatDeli.
  ///
  /// In tr, this message translates to:
  /// **'Et / Şarküteri'**
  String get catMeatDeli;

  /// No description provided for @catOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get catOther;

  /// No description provided for @catPastaLegumes.
  ///
  /// In tr, this message translates to:
  /// **'Makarna / Bakliyat'**
  String get catPastaLegumes;

  /// No description provided for @catIceCream.
  ///
  /// In tr, this message translates to:
  /// **'Dondurma'**
  String get catIceCream;

  /// No description provided for @subscription.
  ///
  /// In tr, this message translates to:
  /// **'Abonelik'**
  String get subscription;

  /// No description provided for @premiumActive.
  ///
  /// In tr, this message translates to:
  /// **'Premium Aktif'**
  String get premiumActive;

  /// No description provided for @activeStatus.
  ///
  /// In tr, this message translates to:
  /// **'Aktif'**
  String get activeStatus;

  /// No description provided for @subscriptionMineTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aboneliğim'**
  String get subscriptionMineTitle;

  /// No description provided for @subscriptionCurrentPlan.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut planın'**
  String get subscriptionCurrentPlan;

  /// No description provided for @subscriptionRenewsOn.
  ///
  /// In tr, this message translates to:
  /// **'{date} tarihinde yenilenir'**
  String subscriptionRenewsOn(Object date);

  /// No description provided for @subscriptionEndsOn.
  ///
  /// In tr, this message translates to:
  /// **'{date} tarihinde sona erecek'**
  String subscriptionEndsOn(Object date);

  /// No description provided for @subscriptionLifetime.
  ///
  /// In tr, this message translates to:
  /// **'Süresiz erişim'**
  String get subscriptionLifetime;

  /// No description provided for @subscriptionCancelledBadge.
  ///
  /// In tr, this message translates to:
  /// **'İptal edildi'**
  String get subscriptionCancelledBadge;

  /// No description provided for @subscriptionManage.
  ///
  /// In tr, this message translates to:
  /// **'Aboneliği yönet'**
  String get subscriptionManage;

  /// No description provided for @subscriptionManageNote.
  ///
  /// In tr, this message translates to:
  /// **'İptal ve plan değişikliği mağaza üzerinden yapılır.'**
  String get subscriptionManageNote;

  /// No description provided for @subscriptionManageFailed.
  ///
  /// In tr, this message translates to:
  /// **'Mağaza sayfası açılamadı.'**
  String get subscriptionManageFailed;

  /// No description provided for @subscriptionUpgradeSection.
  ///
  /// In tr, this message translates to:
  /// **'Daha uygun plan'**
  String get subscriptionUpgradeSection;

  /// No description provided for @subscriptionUpgradeCta.
  ///
  /// In tr, this message translates to:
  /// **'Yıllık plana geç'**
  String get subscriptionUpgradeCta;

  /// No description provided for @subscriptionGrantNote.
  ///
  /// In tr, this message translates to:
  /// **'Premium erişimin hesabına doğrudan tanımlı. Mağazada iptal edilecek bir abonelik yok.'**
  String get subscriptionGrantNote;

  /// No description provided for @sentryTestEventSent.
  ///
  /// In tr, this message translates to:
  /// **'Sentry test olayı gönderildi ✓'**
  String get sentryTestEventSent;

  /// No description provided for @sentryTestFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sentry testi başarısız: {error}'**
  String sentryTestFailed(String error);

  /// No description provided for @scanFood.
  ///
  /// In tr, this message translates to:
  /// **'Yemek Tara'**
  String get scanFood;

  /// No description provided for @scanAction.
  ///
  /// In tr, this message translates to:
  /// **'Tara'**
  String get scanAction;

  /// No description provided for @noHistoryScanCta.
  ///
  /// In tr, this message translates to:
  /// **'Barkod Tara'**
  String get noHistoryScanCta;

  /// No description provided for @historyLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş yüklenemedi.'**
  String get historyLoadError;

  /// No description provided for @metricsSexStepTitle.
  ///
  /// In tr, this message translates to:
  /// **'Cinsiyetin nedir?'**
  String get metricsSexStepTitle;

  /// No description provided for @metricsSexStepSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Kalori hesabı biyolojik cinsiyete göre ayarlanır.'**
  String get metricsSexStepSubtitle;

  /// No description provided for @metricsSexFemale.
  ///
  /// In tr, this message translates to:
  /// **'Kadın'**
  String get metricsSexFemale;

  /// No description provided for @metricsSexMale.
  ///
  /// In tr, this message translates to:
  /// **'Erkek'**
  String get metricsSexMale;

  /// No description provided for @metricsSexUnspecified.
  ///
  /// In tr, this message translates to:
  /// **'Belirtmek istemiyorum'**
  String get metricsSexUnspecified;

  /// No description provided for @metricsBodyStepTitle.
  ///
  /// In tr, this message translates to:
  /// **'Vücut ölçülerin'**
  String get metricsBodyStepTitle;

  /// No description provided for @metricsBodyStepSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgiler cihazında kalır, yalnızca hedefini tahmin etmek için kullanılır.'**
  String get metricsBodyStepSubtitle;

  /// No description provided for @metricsAgeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Yaş'**
  String get metricsAgeLabel;

  /// No description provided for @metricsHeightLabel.
  ///
  /// In tr, this message translates to:
  /// **'Boy (cm)'**
  String get metricsHeightLabel;

  /// No description provided for @metricsWeightLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kilo (kg)'**
  String get metricsWeightLabel;

  /// No description provided for @metricsRangeError.
  ///
  /// In tr, this message translates to:
  /// **'{min}-{max} arasında bir değer gir'**
  String metricsRangeError(int min, int max);

  /// No description provided for @metricsTargetStepTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hedef kilon'**
  String get metricsTargetStepTitle;

  /// No description provided for @metricsTargetStepSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Hedefine göre günlük kalori hedefini ayarlarız.'**
  String get metricsTargetStepSubtitle;

  /// No description provided for @metricsTargetWeightLabel.
  ///
  /// In tr, this message translates to:
  /// **'Hedef kilo (kg)'**
  String get metricsTargetWeightLabel;

  /// No description provided for @metricsMaintainWeightOption.
  ///
  /// In tr, this message translates to:
  /// **'Şu anki kilomu korumak istiyorum'**
  String get metricsMaintainWeightOption;

  /// No description provided for @metricsActivityStepTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aktivite seviyen'**
  String get metricsActivityStepTitle;

  /// No description provided for @metricsActivityStepSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hareket düzeyine en yakın olanı seç.'**
  String get metricsActivityStepSubtitle;

  /// No description provided for @metricsActivitySedentary.
  ///
  /// In tr, this message translates to:
  /// **'Hareketsiz'**
  String get metricsActivitySedentary;

  /// No description provided for @metricsActivitySedentaryDesc.
  ///
  /// In tr, this message translates to:
  /// **'Masa başı iş, egzersiz yok'**
  String get metricsActivitySedentaryDesc;

  /// No description provided for @metricsActivityLight.
  ///
  /// In tr, this message translates to:
  /// **'Az hareketli'**
  String get metricsActivityLight;

  /// No description provided for @metricsActivityLightDesc.
  ///
  /// In tr, this message translates to:
  /// **'Haftada 1-3 gün hafif egzersiz'**
  String get metricsActivityLightDesc;

  /// No description provided for @metricsActivityModerate.
  ///
  /// In tr, this message translates to:
  /// **'Orta hareketli'**
  String get metricsActivityModerate;

  /// No description provided for @metricsActivityModerateDesc.
  ///
  /// In tr, this message translates to:
  /// **'Haftada 3-5 gün egzersiz'**
  String get metricsActivityModerateDesc;

  /// No description provided for @metricsActivityActive.
  ///
  /// In tr, this message translates to:
  /// **'Çok hareketli'**
  String get metricsActivityActive;

  /// No description provided for @metricsActivityActiveDesc.
  ///
  /// In tr, this message translates to:
  /// **'Haftada 6-7 gün yoğun egzersiz'**
  String get metricsActivityActiveDesc;

  /// No description provided for @metricsResultStepTitle.
  ///
  /// In tr, this message translates to:
  /// **'İşte tahmini günlük hedefin'**
  String get metricsResultStepTitle;

  /// No description provided for @metricsResultKcalPerDay.
  ///
  /// In tr, this message translates to:
  /// **'kcal / gün'**
  String get metricsResultKcalPerDay;

  /// No description provided for @metricsMedicalDisclaimer.
  ///
  /// In tr, this message translates to:
  /// **'Tahmini değerdir, tıbbi tavsiye yerine geçmez.'**
  String get metricsMedicalDisclaimer;

  /// No description provided for @metricsSaveToAccountCta.
  ///
  /// In tr, this message translates to:
  /// **'Hesaba Kaydet'**
  String get metricsSaveToAccountCta;

  /// No description provided for @metricsCloseTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get metricsCloseTooltip;

  /// No description provided for @metricsBackTooltip.
  ///
  /// In tr, this message translates to:
  /// **'Geri'**
  String get metricsBackTooltip;

  /// No description provided for @calorieTargetCardTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kişisel kalori hedefi'**
  String get calorieTargetCardTitle;

  /// No description provided for @calorieTargetCardSubtitleSet.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hedefin {target} kcal'**
  String calorieTargetCardSubtitleSet(int target);

  /// No description provided for @calorieTargetCardSubtitleUnset.
  ///
  /// In tr, this message translates to:
  /// **'Kişisel kalori hedefini hesapla'**
  String get calorieTargetCardSubtitleUnset;

  /// No description provided for @profileSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Deneyimini kişiselleştir, daha sağlıklı bir sen için'**
  String get profileSubtitle;

  /// No description provided for @themeSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Uygulamanın görünümünü seç'**
  String get themeSubtitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Tercih ettiğin dili ayarla'**
  String get languageSubtitle;

  /// No description provided for @mealsSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Bugünün öğünleri ve kalori dengen'**
  String get mealsSubtitle;

  /// No description provided for @historySubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Taradığın tüm ürünler burada'**
  String get historySubtitle;

  /// No description provided for @favoritesSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar tekrar döndüğün ürünler'**
  String get favoritesSubtitle;

  /// No description provided for @filterSelectionSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Seçtiklerin taradığın üründe bulunursa uyarılırsın'**
  String get filterSelectionSubtitle;

  /// No description provided for @waterTitle.
  ///
  /// In tr, this message translates to:
  /// **'Su'**
  String get waterTitle;

  /// No description provided for @waterGlassesProgress.
  ///
  /// In tr, this message translates to:
  /// **'{count} / {goal} bardak'**
  String waterGlassesProgress(int count, int goal);

  /// No description provided for @waterAddGlass.
  ///
  /// In tr, this message translates to:
  /// **'+1 bardak'**
  String get waterAddGlass;

  /// No description provided for @waterRemoveGlass.
  ///
  /// In tr, this message translates to:
  /// **'Bir bardak çıkar'**
  String get waterRemoveGlass;

  /// No description provided for @waterGoalReached.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hedefe ulaştın'**
  String get waterGoalReached;

  /// No description provided for @waterLast7Days.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 gün'**
  String get waterLast7Days;

  /// No description provided for @waterDailyGoal.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hedef'**
  String get waterDailyGoal;

  /// No description provided for @waterGoalValue.
  ///
  /// In tr, this message translates to:
  /// **'{glasses} bardak ({liters} L)'**
  String waterGoalValue(int glasses, String liters);

  /// No description provided for @waterDecreaseGoal.
  ///
  /// In tr, this message translates to:
  /// **'Hedefi azalt'**
  String get waterDecreaseGoal;

  /// No description provided for @waterIncreaseGoal.
  ///
  /// In tr, this message translates to:
  /// **'Hedefi artır'**
  String get waterIncreaseGoal;

  /// No description provided for @waterGoalFromWeight.
  ///
  /// In tr, this message translates to:
  /// **'Kiloma göre ayarla'**
  String get waterGoalFromWeight;

  /// No description provided for @waterReminderSwitch.
  ///
  /// In tr, this message translates to:
  /// **'Su hatırlatıcısı'**
  String get waterReminderSwitch;

  /// No description provided for @waterReminderSchedule.
  ///
  /// In tr, this message translates to:
  /// **'Gerideysen günde en fazla 4 kez (10:00–19:00)'**
  String get waterReminderSchedule;

  /// No description provided for @waterReminderPrompt.
  ///
  /// In tr, this message translates to:
  /// **'Gerideysen hatırlatayım mı?'**
  String get waterReminderPrompt;

  /// No description provided for @waterReminderEnable.
  ///
  /// In tr, this message translates to:
  /// **'Aç'**
  String get waterReminderEnable;

  /// No description provided for @waterPermissionDenied.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim izni verilmedi. Ayarlardan açabilirsin.'**
  String get waterPermissionDenied;

  /// No description provided for @waterReminderTitle.
  ///
  /// In tr, this message translates to:
  /// **'Su içme zamanı'**
  String get waterReminderTitle;

  /// No description provided for @waterReminderBody.
  ///
  /// In tr, this message translates to:
  /// **'Bir bardak su iç, bugünkü hedefine yaklaş.'**
  String get waterReminderBody;

  /// No description provided for @waterDayCountUnit.
  ///
  /// In tr, this message translates to:
  /// **'{count} günlük su kaydı'**
  String waterDayCountUnit(int count);

  /// No description provided for @ramadanOfferTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ramazan modu'**
  String get ramadanOfferTitle;

  /// No description provided for @ramadanOfferBody.
  ///
  /// In tr, this message translates to:
  /// **'Sahur ve iftar sayacı, iftar–sahur arası su hatırlatması.'**
  String get ramadanOfferBody;

  /// No description provided for @ramadanOfferCta.
  ///
  /// In tr, this message translates to:
  /// **'Aç'**
  String get ramadanOfferCta;

  /// No description provided for @ramadanUntilIftar.
  ///
  /// In tr, this message translates to:
  /// **'İftara {h} sa {m} dk'**
  String ramadanUntilIftar(int h, int m);

  /// No description provided for @ramadanUntilSahur.
  ///
  /// In tr, this message translates to:
  /// **'Sahura {h} sa {m} dk'**
  String ramadanUntilSahur(int h, int m);

  /// No description provided for @ramadanImsakIftar.
  ///
  /// In tr, this message translates to:
  /// **'İmsak {imsak} · İftar {iftar}'**
  String ramadanImsakIftar(String imsak, String iftar);

  /// No description provided for @ramadanFastingToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugün oruçluyum'**
  String get ramadanFastingToday;

  /// No description provided for @ramadanNotificationsOff.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimler kapalı — aç'**
  String get ramadanNotificationsOff;

  /// No description provided for @ramadanChooseLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konum seç'**
  String get ramadanChooseLocation;

  /// No description provided for @ramadanUseMyLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumumu kullan'**
  String get ramadanUseMyLocation;

  /// No description provided for @ramadanMyLocationLabel.
  ///
  /// In tr, this message translates to:
  /// **'Konumum'**
  String get ramadanMyLocationLabel;

  /// No description provided for @ramadanLocationFailed.
  ///
  /// In tr, this message translates to:
  /// **'Konum alınamadı, listeden ilini seç.'**
  String get ramadanLocationFailed;

  /// No description provided for @ramadanSearchCity.
  ///
  /// In tr, this message translates to:
  /// **'İl ara'**
  String get ramadanSearchCity;

  /// No description provided for @ramadanTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ramazan'**
  String get ramadanTitle;

  /// No description provided for @ramadanDaysProgress.
  ///
  /// In tr, this message translates to:
  /// **'{n}/{total} gün'**
  String ramadanDaysProgress(int n, int total);

  /// No description provided for @ramadanStreak.
  ///
  /// In tr, this message translates to:
  /// **'{n} gün seri'**
  String ramadanStreak(int n);

  /// No description provided for @ramadanModeSwitch.
  ///
  /// In tr, this message translates to:
  /// **'Ramazan modu'**
  String get ramadanModeSwitch;

  /// No description provided for @ramadanSahurOffset.
  ///
  /// In tr, this message translates to:
  /// **'Sahur hatırlatması'**
  String get ramadanSahurOffset;

  /// No description provided for @ramadanMinutesBefore.
  ///
  /// In tr, this message translates to:
  /// **'{min} dk önce'**
  String ramadanMinutesBefore(int min);

  /// No description provided for @ramadanShareSummary.
  ///
  /// In tr, this message translates to:
  /// **'Ramazan özetimi paylaş'**
  String get ramadanShareSummary;

  /// No description provided for @ramadanShareFasted.
  ///
  /// In tr, this message translates to:
  /// **'{n} gün oruç'**
  String ramadanShareFasted(int n);

  /// No description provided for @ramadanShareWater.
  ///
  /// In tr, this message translates to:
  /// **'{liters} L su'**
  String ramadanShareWater(String liters);

  /// No description provided for @ramadanTimesDisclaimer.
  ///
  /// In tr, this message translates to:
  /// **'Vakitler hesaplamadır; kendi imsakiyeni esas al.'**
  String get ramadanTimesDisclaimer;

  /// No description provided for @ramadanSahurTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sahur vakti yaklaşıyor'**
  String get ramadanSahurTitle;

  /// No description provided for @ramadanSahurBody.
  ///
  /// In tr, this message translates to:
  /// **'İmsak {time}. Sahurda 2 bardak su içmeyi unutma.'**
  String ramadanSahurBody(String time);

  /// No description provided for @ramadanIftarTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hayırlı iftarlar'**
  String get ramadanIftarTitle;

  /// No description provided for @ramadanIftarBody.
  ///
  /// In tr, this message translates to:
  /// **'Orucunu bir bardak suyla aç.'**
  String get ramadanIftarBody;

  /// No description provided for @ramadanEnabledConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Ramazan modu açıldı. Ayarlar: Profil › Ramazan'**
  String get ramadanEnabledConfirm;

  /// No description provided for @fastingDayCountUnit.
  ///
  /// In tr, this message translates to:
  /// **'{count} günlük oruç kaydı'**
  String fastingDayCountUnit(int count);

  /// No description provided for @migrationMessageGeneric.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazda kayıtlı verilerin var. Yeni hesabına taşıyalım mı?'**
  String get migrationMessageGeneric;

  /// No description provided for @fastingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aralıklı Oruç'**
  String get fastingTitle;

  /// No description provided for @fastingSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'16:8 ve diğer protokollerle oruç sayacı'**
  String get fastingSubtitle;

  /// No description provided for @fastingStart.
  ///
  /// In tr, this message translates to:
  /// **'Orucu başlat'**
  String get fastingStart;

  /// No description provided for @fastingEnd.
  ///
  /// In tr, this message translates to:
  /// **'Orucu bitir'**
  String get fastingEnd;

  /// No description provided for @fastingElapsed.
  ///
  /// In tr, this message translates to:
  /// **'Geçen: {time}'**
  String fastingElapsed(String time);

  /// No description provided for @fastingRemaining.
  ///
  /// In tr, this message translates to:
  /// **'Kalan: {time}'**
  String fastingRemaining(String time);

  /// No description provided for @fastingGoalReached.
  ///
  /// In tr, this message translates to:
  /// **'Hedefe ulaştın 🎉'**
  String get fastingGoalReached;

  /// No description provided for @fastingEndEarlyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Orucu erken bitir?'**
  String get fastingEndEarlyTitle;

  /// No description provided for @fastingEndEarlyBody.
  ///
  /// In tr, this message translates to:
  /// **'Hedefe {time} kaldı. Yine de bitirilsin mi?'**
  String fastingEndEarlyBody(String time);

  /// No description provided for @fastingNotificationTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oruç tamamlandı'**
  String get fastingNotificationTitle;

  /// No description provided for @fastingNotificationBody.
  ///
  /// In tr, this message translates to:
  /// **'{hours} saatlik orucunu tamamladın.'**
  String fastingNotificationBody(int hours);

  /// No description provided for @fastingBlockedByRamadan.
  ///
  /// In tr, this message translates to:
  /// **'Ramazan modu açıkken aralıklı oruç duraklatılır.'**
  String get fastingBlockedByRamadan;

  /// No description provided for @fastingLastFast.
  ///
  /// In tr, this message translates to:
  /// **'Son oruç: {time}'**
  String fastingLastFast(String time);

  /// No description provided for @fastingStreak.
  ///
  /// In tr, this message translates to:
  /// **'{count} gün seri'**
  String fastingStreak(int count);

  /// No description provided for @fastingAverage.
  ///
  /// In tr, this message translates to:
  /// **'Ortalama: {time}'**
  String fastingAverage(String time);

  /// No description provided for @fastingHistory.
  ///
  /// In tr, this message translates to:
  /// **'Son oruçlar'**
  String get fastingHistory;

  /// No description provided for @fastingPremiumTeaser.
  ///
  /// In tr, this message translates to:
  /// **'Seri ve geçmiş Premium ile'**
  String get fastingPremiumTeaser;

  /// No description provided for @fastingMealWarningTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oruçtasın'**
  String get fastingMealWarningTitle;

  /// No description provided for @fastingMealWarningBody.
  ///
  /// In tr, this message translates to:
  /// **'{time} süredir oruçtasın. Bu öğünü kaydetmek orucunu bitirir.'**
  String fastingMealWarningBody(String time);

  /// No description provided for @fastingMealWarningConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Orucu bitir ve kaydet'**
  String get fastingMealWarningConfirm;

  /// No description provided for @completedFastCountUnit.
  ///
  /// In tr, this message translates to:
  /// **'{count} oruç'**
  String completedFastCountUnit(int count);

  /// No description provided for @authErrorPasswordPwned.
  ///
  /// In tr, this message translates to:
  /// **'Bu şifre veri sızıntılarında görülmüş ve tahmin edilmesi kolay. Lütfen farklı bir şifre seçin.'**
  String get authErrorPasswordPwned;

  /// No description provided for @authErrorPasswordWeak.
  ///
  /// In tr, this message translates to:
  /// **'Bu şifre çok zayıf. Harf, rakam ve sembol karışık, daha uzun bir şifre seçin.'**
  String get authErrorPasswordWeak;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In tr, this message translates to:
  /// **'E-posta veya şifre hatalı.'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorEmailNotConfirmed.
  ///
  /// In tr, this message translates to:
  /// **'Önce e-postanızı doğrulayın — gelen kutunuza gönderdiğimiz bağlantıya dokunun (spam klasörüne de bakın).'**
  String get authErrorEmailNotConfirmed;

  /// No description provided for @authErrorRateLimited.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla deneme yapıldı. Birkaç dakika bekleyip tekrar deneyin.'**
  String get authErrorRateLimited;

  /// No description provided for @authErrorSamePassword.
  ///
  /// In tr, this message translates to:
  /// **'Yeni şifreniz mevcut şifrenizden farklı olmalı.'**
  String get authErrorSamePassword;

  /// No description provided for @authErrorNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı kurulamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.'**
  String get authErrorNetwork;

  /// No description provided for @authErrorAppleSignIn.
  ///
  /// In tr, this message translates to:
  /// **'Apple ile giriş tamamlanamadı. Ayarlar\'da iCloud\'a giriş yaptığınızdan emin olup tekrar deneyin ya da Google veya e-postayla devam edin.'**
  String get authErrorAppleSignIn;

  /// No description provided for @authErrorGeneric.
  ///
  /// In tr, this message translates to:
  /// **'Bir şeyler ters gitti. Lütfen tekrar deneyin.'**
  String get authErrorGeneric;

  /// No description provided for @digitalLinkLot.
  ///
  /// In tr, this message translates to:
  /// **'Parti: {lot}'**
  String digitalLinkLot(String lot);

  /// No description provided for @digitalLinkExpiry.
  ///
  /// In tr, this message translates to:
  /// **'SKT: {date}'**
  String digitalLinkExpiry(String date);

  /// No description provided for @digitalLinkExpired.
  ///
  /// In tr, this message translates to:
  /// **'Süresi geçmiş'**
  String get digitalLinkExpired;

  /// No description provided for @digitalLinkProducerPage.
  ///
  /// In tr, this message translates to:
  /// **'Üretici sayfası'**
  String get digitalLinkProducerPage;

  /// No description provided for @digitalLinkOpenFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı açılamadı'**
  String get digitalLinkOpenFailed;

  /// No description provided for @todayTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get todayTitle;

  /// No description provided for @todayMealCount.
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, =0{Bugün henüz öğün yok} =1{1 öğün} other{{count} öğün}}'**
  String todayMealCount(int count);

  /// No description provided for @reportProduct.
  ///
  /// In tr, this message translates to:
  /// **'Hatalı veya uygunsuz bildir'**
  String get reportProduct;

  /// No description provided for @reportProductTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürünü bildir'**
  String get reportProductTitle;

  /// No description provided for @reportProductBody.
  ///
  /// In tr, this message translates to:
  /// **'Ürün bilgisi hatalı, yanıltıcı ya da uygunsuz mu? Bildirimin incelemeye alınır; yeterince bildirilen ürün otomatik olarak gizlenir.'**
  String get reportProductBody;

  /// No description provided for @reportProductConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Bildir'**
  String get reportProductConfirm;

  /// No description provided for @reportProductThanks.
  ///
  /// In tr, this message translates to:
  /// **'Teşekkürler, bildirimin alındı.'**
  String get reportProductThanks;

  /// No description provided for @reportProductAlready.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürünü zaten bildirmiştin.'**
  String get reportProductAlready;

  /// No description provided for @reportProductUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürün harici bir veritabanından geliyor; düzeltme için destek sayfamızdan bize yazabilirsin.'**
  String get reportProductUnavailable;

  /// No description provided for @reportProductFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim gönderilemedi. Lütfen tekrar dene.'**
  String get reportProductFailed;

  /// No description provided for @nutrientGuideTitle.
  ///
  /// In tr, this message translates to:
  /// **'Besin Rehberi'**
  String get nutrientGuideTitle;

  /// No description provided for @nutrientGuideSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Vitamin, mineral ve amino asitler'**
  String get nutrientGuideSubtitle;

  /// No description provided for @nutrientTabVitamins.
  ///
  /// In tr, this message translates to:
  /// **'Vitaminler'**
  String get nutrientTabVitamins;

  /// No description provided for @nutrientTabMinerals.
  ///
  /// In tr, this message translates to:
  /// **'Mineraller'**
  String get nutrientTabMinerals;

  /// No description provided for @nutrientTabAminoAcids.
  ///
  /// In tr, this message translates to:
  /// **'Amino asitler'**
  String get nutrientTabAminoAcids;

  /// No description provided for @nutrientSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Besin ara'**
  String get nutrientSearchHint;

  /// No description provided for @nutrientNoResults.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç bulunamadı'**
  String get nutrientNoResults;

  /// No description provided for @nutrientSectionFunction.
  ///
  /// In tr, this message translates to:
  /// **'Ne işe yarar'**
  String get nutrientSectionFunction;

  /// No description provided for @nutrientSectionDeficiency.
  ///
  /// In tr, this message translates to:
  /// **'Eksikse'**
  String get nutrientSectionDeficiency;

  /// No description provided for @nutrientSectionExcess.
  ///
  /// In tr, this message translates to:
  /// **'Fazlaysa'**
  String get nutrientSectionExcess;

  /// No description provided for @nutrientSectionSources.
  ///
  /// In tr, this message translates to:
  /// **'Nerede bulunur'**
  String get nutrientSectionSources;

  /// No description provided for @nutrientSectionDailyNeed.
  ///
  /// In tr, this message translates to:
  /// **'Günlük ihtiyaç (yetişkin)'**
  String get nutrientSectionDailyNeed;

  /// No description provided for @nutrientUpperLimitLabel.
  ///
  /// In tr, this message translates to:
  /// **'Üst sınır'**
  String get nutrientUpperLimitLabel;

  /// No description provided for @nutrientDisclaimer.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgiler genel bilgilendirme amaçlıdır, tıbbi tavsiye değildir. Sağlık sorunları için bir hekime danışın.'**
  String get nutrientDisclaimer;

  /// No description provided for @nutrientSourceLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kaynak: {source}'**
  String nutrientSourceLabel(String source);

  /// No description provided for @nutrientLoadError.
  ///
  /// In tr, this message translates to:
  /// **'İçerik yüklenemedi'**
  String get nutrientLoadError;

  /// No description provided for @nutrientRetry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get nutrientRetry;

  /// No description provided for @nutrientNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu besin bulunamadı'**
  String get nutrientNotFound;

  /// No description provided for @nutrientAminoEssential.
  ///
  /// In tr, this message translates to:
  /// **'Temel · besinle alınmalı'**
  String get nutrientAminoEssential;

  /// No description provided for @nutrientAminoConditional.
  ///
  /// In tr, this message translates to:
  /// **'Şartlı temel · bazen besinle alınmalı'**
  String get nutrientAminoConditional;

  /// No description provided for @nutrientAminoNonEssential.
  ///
  /// In tr, this message translates to:
  /// **'Temel değil · vücut üretir'**
  String get nutrientAminoNonEssential;

  /// No description provided for @nutrientNoDailyNeed.
  ///
  /// In tr, this message translates to:
  /// **'Vücut ürettiği için belirlenmiş bir günlük ihtiyaç yoktur.'**
  String get nutrientNoDailyNeed;

  /// No description provided for @exactAlarmTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tam zamanlı sahur & iftar bildirimi'**
  String get exactAlarmTitle;

  /// No description provided for @exactAlarmBody.
  ///
  /// In tr, this message translates to:
  /// **'Android 14+ cihazlarda sahur ve iftar hatırlatıcılarının gecikmeden çalması için \"Alarmlar ve hatırlatıcılar\" izni gerekir. İstemezseniz bildirimler yine gelir ancak birkaç dakika gecikebilir.'**
  String get exactAlarmBody;

  /// No description provided for @personalPriorities.
  ///
  /// In tr, this message translates to:
  /// **'Önceliklerim'**
  String get personalPriorities;

  /// No description provided for @personalPrioritiesTileSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Şeker, tuz, lif, protein'**
  String get personalPrioritiesTileSubtitle;

  /// No description provided for @personalPrioritiesSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Seçtiklerine göre ürünün sana uygunluğu ayrıca gösterilir. Genel HP Score değişmez.'**
  String get personalPrioritiesSubtitle;

  /// No description provided for @priorityLowSugar.
  ///
  /// In tr, this message translates to:
  /// **'Az şeker'**
  String get priorityLowSugar;

  /// No description provided for @priorityLowSugarDesc.
  ///
  /// In tr, this message translates to:
  /// **'100 g\'da 5 g ve altı iyi, 22,5 g üstü yüksek'**
  String get priorityLowSugarDesc;

  /// No description provided for @priorityLowSalt.
  ///
  /// In tr, this message translates to:
  /// **'Az tuz'**
  String get priorityLowSalt;

  /// No description provided for @priorityLowSaltDesc.
  ///
  /// In tr, this message translates to:
  /// **'100 g\'da 0,3 g ve altı iyi, 1,5 g üstü yüksek'**
  String get priorityLowSaltDesc;

  /// No description provided for @priorityLowSatFat.
  ///
  /// In tr, this message translates to:
  /// **'Az doymuş yağ'**
  String get priorityLowSatFat;

  /// No description provided for @priorityLowSatFatDesc.
  ///
  /// In tr, this message translates to:
  /// **'100 g\'da 1,5 g ve altı iyi, 5 g üstü yüksek'**
  String get priorityLowSatFatDesc;

  /// No description provided for @priorityHighFiber.
  ///
  /// In tr, this message translates to:
  /// **'Bol lif'**
  String get priorityHighFiber;

  /// No description provided for @priorityHighFiberDesc.
  ///
  /// In tr, this message translates to:
  /// **'100 g\'da 6 g ve üstü iyi, 3 g altı düşük'**
  String get priorityHighFiberDesc;

  /// No description provided for @priorityHighProtein.
  ///
  /// In tr, this message translates to:
  /// **'Bol protein'**
  String get priorityHighProtein;

  /// No description provided for @priorityHighProteinDesc.
  ///
  /// In tr, this message translates to:
  /// **'100 g\'da 10 g ve üstü iyi, 5 g altı düşük'**
  String get priorityHighProteinDesc;

  /// No description provided for @priorityAvoidAdditives.
  ///
  /// In tr, this message translates to:
  /// **'Katkı maddesiz'**
  String get priorityAvoidAdditives;

  /// No description provided for @priorityAvoidAdditivesDesc.
  ///
  /// In tr, this message translates to:
  /// **'Katkı maddesi (E-kodu) içerenler işaretlenir'**
  String get priorityAvoidAdditivesDesc;

  /// No description provided for @personalFitTitle.
  ///
  /// In tr, this message translates to:
  /// **'Senin için'**
  String get personalFitTitle;

  /// No description provided for @personalFitGood.
  ///
  /// In tr, this message translates to:
  /// **'Önceliklerine uygun'**
  String get personalFitGood;

  /// No description provided for @personalFitCaution.
  ///
  /// In tr, this message translates to:
  /// **'Dikkat'**
  String get personalFitCaution;

  /// No description provided for @personalFitNotSuitable.
  ///
  /// In tr, this message translates to:
  /// **'Sana uygun değil'**
  String get personalFitNotSuitable;

  /// No description provided for @personalFitCta.
  ///
  /// In tr, this message translates to:
  /// **'Önceliklerini seç, ürünün sana uygunluğunu gör'**
  String get personalFitCta;

  /// No description provided for @personalFitReasonGrams.
  ///
  /// In tr, this message translates to:
  /// **'{name}: {value} g / 100 g'**
  String personalFitReasonGrams(String name, String value);

  /// No description provided for @personalFitAdditivesFound.
  ///
  /// In tr, this message translates to:
  /// **'{count} katkı maddesi'**
  String personalFitAdditivesFound(int count);

  /// No description provided for @personalFitNoAdditives.
  ///
  /// In tr, this message translates to:
  /// **'Katkı maddesi yok'**
  String get personalFitNoAdditives;

  /// No description provided for @personalFitNotCompatible.
  ///
  /// In tr, this message translates to:
  /// **'{name}: uygun değil'**
  String personalFitNotCompatible(String name);

  /// No description provided for @personalFitContains.
  ///
  /// In tr, this message translates to:
  /// **'İçeriyor: {name}'**
  String personalFitContains(String name);

  /// No description provided for @openFoodFactsAttribution.
  ///
  /// In tr, this message translates to:
  /// **'Ürün verileri: Open Food Facts (ODbL)'**
  String get openFoodFactsAttribution;

  /// No description provided for @shoppingList.
  ///
  /// In tr, this message translates to:
  /// **'Alışveriş Listem'**
  String get shoppingList;

  /// No description provided for @shoppingListSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Akıllı ürün önerileri ve sağlık özeti'**
  String get shoppingListSubtitle;

  /// No description provided for @shoppingAddHint.
  ///
  /// In tr, this message translates to:
  /// **'Ürün ekle (ör. süt, ekmek, yoğurt)'**
  String get shoppingAddHint;

  /// No description provided for @shoppingEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Alışveriş listen boş'**
  String get shoppingEmptyTitle;

  /// No description provided for @shoppingEmptySubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Ürün adı yaz ya da taradığın ürünü listeye ekle; senin için en uygun 3 seçeneği gösterelim.'**
  String get shoppingEmptySubtitle;

  /// No description provided for @shoppingAddedToList.
  ///
  /// In tr, this message translates to:
  /// **'Alışveriş listesine eklendi'**
  String get shoppingAddedToList;

  /// No description provided for @shoppingViewList.
  ///
  /// In tr, this message translates to:
  /// **'Listeyi gör'**
  String get shoppingViewList;

  /// No description provided for @shoppingBestForYou.
  ///
  /// In tr, this message translates to:
  /// **'Senin için en uygun 3 ürün'**
  String get shoppingBestForYou;

  /// No description provided for @shoppingSelectItem.
  ///
  /// In tr, this message translates to:
  /// **'Seç'**
  String get shoppingSelectItem;

  /// No description provided for @shoppingAvgHpScore.
  ///
  /// In tr, this message translates to:
  /// **'Ortalama HP Puanı'**
  String get shoppingAvgHpScore;

  /// No description provided for @shoppingUnsuitableWarning.
  ///
  /// In tr, this message translates to:
  /// **'{count} ürün filtrelerine uygun değil'**
  String shoppingUnsuitableWarning(int count);

  /// No description provided for @shoppingClearChecked.
  ///
  /// In tr, this message translates to:
  /// **'Alınanları temizle'**
  String get shoppingClearChecked;

  /// No description provided for @addToShoppingList.
  ///
  /// In tr, this message translates to:
  /// **'Alışveriş listesine ekle'**
  String get addToShoppingList;

  /// No description provided for @ingredientChangeTitle.
  ///
  /// In tr, this message translates to:
  /// **'İçerik değişmiş olabilir'**
  String get ingredientChangeTitle;

  /// No description provided for @ingredientChangeNewAllergen.
  ///
  /// In tr, this message translates to:
  /// **'Yeni alerjen: {name}'**
  String ingredientChangeNewAllergen(String name);

  /// No description provided for @ingredientChangeSugarUp.
  ///
  /// In tr, this message translates to:
  /// **'Şeker arttı: {oldVal} g → {newVal} g / 100 g'**
  String ingredientChangeSugarUp(String oldVal, String newVal);

  /// No description provided for @ingredientChangeSaltUp.
  ///
  /// In tr, this message translates to:
  /// **'Tuz arttı: {oldVal} g → {newVal} g / 100 g'**
  String ingredientChangeSaltUp(String oldVal, String newVal);

  /// No description provided for @ingredientChangeSatFatUp.
  ///
  /// In tr, this message translates to:
  /// **'Doymuş yağ arttı: {oldVal} g → {newVal} g / 100 g'**
  String ingredientChangeSatFatUp(String oldVal, String newVal);

  /// No description provided for @ingredientChangeNewAdditive.
  ///
  /// In tr, this message translates to:
  /// **'Yeni katkı maddesi: {code}'**
  String ingredientChangeNewAdditive(String code);

  /// No description provided for @ingredientChangeTextChanged.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler listesi belirgin şekilde değişti'**
  String get ingredientChangeTextChanged;

  /// No description provided for @ingredientChangeMeta.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt: {date} · Kaynak: {source}'**
  String ingredientChangeMeta(String date, String source);

  /// No description provided for @ingredientChangeAcknowledge.
  ///
  /// In tr, this message translates to:
  /// **'Güncel içeriği onayla'**
  String get ingredientChangeAcknowledge;

  /// No description provided for @shoppingTotalCost.
  ///
  /// In tr, this message translates to:
  /// **'Toplam Maliyet'**
  String get shoppingTotalCost;

  /// No description provided for @shoppingSetPrice.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat ekle'**
  String get shoppingSetPrice;

  /// No description provided for @shoppingPriceHint.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat (₺)'**
  String get shoppingPriceHint;

  /// No description provided for @shoppingCostPer10gProtein.
  ///
  /// In tr, this message translates to:
  /// **'10 g protein: ₺{cost}'**
  String shoppingCostPer10gProtein(String cost);

  /// No description provided for @shoppingCostPer10gFiber.
  ///
  /// In tr, this message translates to:
  /// **'10 g lif: ₺{cost}'**
  String shoppingCostPer10gFiber(String cost);

  /// No description provided for @weeklySummaryTitle.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 Gün Özeti'**
  String get weeklySummaryTitle;

  /// No description provided for @weeklySummaryDaysBadge.
  ///
  /// In tr, this message translates to:
  /// **'{days}/7 gün'**
  String weeklySummaryDaysBadge(int days);

  /// No description provided for @weeklySummarySparseNote.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlar eksik ({days} gün) — kesin günlük tüketim yerine kayıtlı öğünlerin özeti.'**
  String weeklySummarySparseNote(int days);

  /// No description provided for @weeklySummaryTopSugar.
  ///
  /// In tr, this message translates to:
  /// **'En yüksek şeker kaynağı: {meal}'**
  String weeklySummaryTopSugar(String meal);

  /// No description provided for @weeklyInsightLowFiber.
  ///
  /// In tr, this message translates to:
  /// **'Lif tüketimin düşük görünüyor; öğünlerine baklagil veya sebze eklemeyi değerlendirebilirsin.'**
  String get weeklyInsightLowFiber;

  /// No description provided for @weeklyInsightHighSugar.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı öğünlerde şeker ortalaması yüksek; şekersiz alternatifleri inceleyebilirsin.'**
  String get weeklyInsightHighSugar;

  /// No description provided for @weeklyInsightLowProtein.
  ///
  /// In tr, this message translates to:
  /// **'Protein ortalaması düşük görünüyor; öğünlere yumurta, yoğurt veya baklagil ekleyebilirsin.'**
  String get weeklyInsightLowProtein;

  /// No description provided for @weeklyInsightSteady.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 gündeki kayıt düzenin gayet tutarlı görünüyor.'**
  String get weeklyInsightSteady;

  /// No description provided for @familyProfilesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aile Profilleri'**
  String get familyProfilesTitle;

  /// No description provided for @familyProfilesSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Yetişkin aile bireyleri için ortak ürün uygunluğu'**
  String get familyProfilesSubtitle;

  /// No description provided for @familyAddMember.
  ///
  /// In tr, this message translates to:
  /// **'Üye ekle'**
  String get familyAddMember;

  /// No description provided for @familyAdultOnlyNote.
  ///
  /// In tr, this message translates to:
  /// **'Yetişkin aile profilleri için tasarlanmıştır. Çocuklara yönelik beslenme değerlendirmesi uzman onayı gerektirdiğinden henüz desteklenmez.'**
  String get familyAdultOnlyNote;

  /// No description provided for @familyEmptyState.
  ///
  /// In tr, this message translates to:
  /// **'Henüz aile üyesi eklenmedi. Eklediğin yetişkin bireylerin alerjen ve öncelikleri ürün detayında birlikte değerlendirilir.'**
  String get familyEmptyState;

  /// No description provided for @familyMemberSummary.
  ///
  /// In tr, this message translates to:
  /// **'{allergens} alerjen · {priorities} öncelik'**
  String familyMemberSummary(int allergens, int priorities);

  /// No description provided for @familyNameHint.
  ///
  /// In tr, this message translates to:
  /// **'Ad (ör. Eşim, Anne)'**
  String get familyNameHint;

  /// No description provided for @familyPrimaryProfileName.
  ///
  /// In tr, this message translates to:
  /// **'Sen'**
  String get familyPrimaryProfileName;

  /// No description provided for @familyFitSummary.
  ///
  /// In tr, this message translates to:
  /// **'Ailede {compatible}/{total} profile uygun'**
  String familyFitSummary(int compatible, int total);

  /// No description provided for @shoppingDefaultList.
  ///
  /// In tr, this message translates to:
  /// **'Genel'**
  String get shoppingDefaultList;

  /// No description provided for @shoppingNewList.
  ///
  /// In tr, this message translates to:
  /// **'Yeni liste'**
  String get shoppingNewList;

  /// No description provided for @shoppingNewListHint.
  ///
  /// In tr, this message translates to:
  /// **'Liste adı (ör. Haftalık Market)'**
  String get shoppingNewListHint;

  /// No description provided for @shoppingWeeklyBudget.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık Bütçe'**
  String get shoppingWeeklyBudget;

  /// No description provided for @shoppingSetBudget.
  ///
  /// In tr, this message translates to:
  /// **'Bütçe belirle'**
  String get shoppingSetBudget;

  /// No description provided for @shoppingBudgetHint.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık bütçe (₺)'**
  String get shoppingBudgetHint;

  /// No description provided for @dailyCoachTitle.
  ///
  /// In tr, this message translates to:
  /// **'Günlük Beslenme Koçu'**
  String get dailyCoachTitle;

  /// No description provided for @dailyCoachSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca NutriLens\'teki kayıtlı öğünlerine dayanarak kısa ve net yanıtlar verir.'**
  String get dailyCoachSubtitle;

  /// No description provided for @dailyCoachInputHint.
  ///
  /// In tr, this message translates to:
  /// **'Beslenmen hakkında bir soru sor...'**
  String get dailyCoachInputHint;

  /// No description provided for @dailyCoachQToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugün nasıl beslendim?'**
  String get dailyCoachQToday;

  /// No description provided for @dailyCoachQFiber.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 günde lif tüketimim nasıl?'**
  String get dailyCoachQFiber;

  /// No description provided for @dailyCoachQSugar.
  ///
  /// In tr, this message translates to:
  /// **'En çok hangi öğünlerden şeker alıyorum?'**
  String get dailyCoachQSugar;

  /// No description provided for @dailyCoachQProtein.
  ///
  /// In tr, this message translates to:
  /// **'Bugün protein hedefim için ne yemeliyim?'**
  String get dailyCoachQProtein;

  /// No description provided for @dailyCoachError.
  ///
  /// In tr, this message translates to:
  /// **'Koç şu an yanıt veremedi, lütfen tekrar dene.'**
  String get dailyCoachError;

  /// No description provided for @weightTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kilo'**
  String get weightTitle;

  /// No description provided for @weightAdd.
  ///
  /// In tr, this message translates to:
  /// **'Ekle'**
  String get weightAdd;

  /// No description provided for @weightAddTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü kilon'**
  String get weightAddTitle;

  /// No description provided for @weightEditTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı düzelt'**
  String get weightEditTitle;

  /// No description provided for @weightValue.
  ///
  /// In tr, this message translates to:
  /// **'{value} kg'**
  String weightValue(String value);

  /// No description provided for @weightGoalValue.
  ///
  /// In tr, this message translates to:
  /// **'Hedef {value} kg'**
  String weightGoalValue(String value);

  /// No description provided for @weightGoalProgress.
  ///
  /// In tr, this message translates to:
  /// **'{done} / {total} kg'**
  String weightGoalProgress(String done, String total);

  /// No description provided for @weightLast30Days.
  ///
  /// In tr, this message translates to:
  /// **'Son 30 gün: {change} kg'**
  String weightLast30Days(String change);

  /// No description provided for @weightGoalReached.
  ///
  /// In tr, this message translates to:
  /// **'Hedefine ulaştın'**
  String get weightGoalReached;

  /// No description provided for @weightSetupTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kilonu takip et'**
  String get weightSetupTitle;

  /// No description provided for @weightSetupBody.
  ///
  /// In tr, this message translates to:
  /// **'Kilonu ve hedefini gir, ilerlemeni burada gör.'**
  String get weightSetupBody;

  /// No description provided for @weightSetGoal.
  ///
  /// In tr, this message translates to:
  /// **'Hedef belirle'**
  String get weightSetGoal;

  /// No description provided for @weightChangeGoal.
  ///
  /// In tr, this message translates to:
  /// **'Hedefi değiştir'**
  String get weightChangeGoal;

  /// No description provided for @weightRemoveGoal.
  ///
  /// In tr, this message translates to:
  /// **'Hedefi kaldır'**
  String get weightRemoveGoal;

  /// No description provided for @weightLast90Days.
  ///
  /// In tr, this message translates to:
  /// **'Son 90 gün'**
  String get weightLast90Days;

  /// No description provided for @weightChartEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir gün de kilonu ekleyince grafik burada görünür.'**
  String get weightChartEmpty;

  /// No description provided for @weightHistory.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş'**
  String get weightHistory;

  /// No description provided for @weightDeleteConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Bu kilo kaydı silinsin mi?'**
  String get weightDeleteConfirm;

  /// No description provided for @weightReminderSwitch.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık kilo hatırlatması'**
  String get weightReminderSwitch;

  /// No description provided for @weightReminderSchedule.
  ///
  /// In tr, this message translates to:
  /// **'Son kaydından bir hafta sonra, 09:00\'da'**
  String get weightReminderSchedule;

  /// No description provided for @weightReminderTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kilonu kaydet'**
  String get weightReminderTitle;

  /// No description provided for @weightReminderBody.
  ///
  /// In tr, this message translates to:
  /// **'Bir dakikan varsa bu haftaki kilonu ekle.'**
  String get weightReminderBody;

  /// No description provided for @weightLowGoalNote.
  ///
  /// In tr, this message translates to:
  /// **'Bu hedef, boyuna göre sağlıklı aralığın altında. Günlük kalori hedefini bu yüzden düşürmüyoruz. Bir sağlık uzmanına danışmanı öneririz.'**
  String get weightLowGoalNote;

  /// No description provided for @activityTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü hareket'**
  String get activityTitle;

  /// No description provided for @activityRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get activityRefresh;

  /// No description provided for @activityDisconnect.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantıyı kes'**
  String get activityDisconnect;

  /// No description provided for @activityNoData.
  ///
  /// In tr, this message translates to:
  /// **'Bugün için henüz hareket verisi yok.'**
  String get activityNoData;

  /// No description provided for @activityStepsLabel.
  ///
  /// In tr, this message translates to:
  /// **'Adım'**
  String get activityStepsLabel;

  /// No description provided for @activityBurnedLabel.
  ///
  /// In tr, this message translates to:
  /// **'Yakılan aktif kalori'**
  String get activityBurnedLabel;

  /// No description provided for @activityNotAddedNote.
  ///
  /// In tr, this message translates to:
  /// **'Yemek bütçesine eklenmez, yalnızca bilgi amaçlıdır.'**
  String get activityNotAddedNote;

  /// No description provided for @activityConnectBody.
  ///
  /// In tr, this message translates to:
  /// **'Adım, uyku, nabız ve antrenmanı cihazından salt okuma ile gör.'**
  String get activityConnectBody;

  /// No description provided for @activityConnectFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sağlık verisi izni verilmedi veya cihazda kullanılamıyor.'**
  String get activityConnectFailed;

  /// No description provided for @activityConnectCta.
  ///
  /// In tr, this message translates to:
  /// **'Bağla'**
  String get activityConnectCta;

  /// No description provided for @healthAccessTitle.
  ///
  /// In tr, this message translates to:
  /// **'Neleri okuyacağız?'**
  String get healthAccessTitle;

  /// No description provided for @healthAccessActivity.
  ///
  /// In tr, this message translates to:
  /// **'Adım ve aktif kalori'**
  String get healthAccessActivity;

  /// No description provided for @healthAccessSleep.
  ///
  /// In tr, this message translates to:
  /// **'Uyku süresi'**
  String get healthAccessSleep;

  /// No description provided for @healthAccessHeart.
  ///
  /// In tr, this message translates to:
  /// **'Dinlenik nabız ve HRV'**
  String get healthAccessHeart;

  /// No description provided for @healthAccessWorkouts.
  ///
  /// In tr, this message translates to:
  /// **'Antrenman: tür, süre, mesafe, kalori'**
  String get healthAccessWorkouts;

  /// No description provided for @healthAccessPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Yalnız okunur ve telefonunda kalır. Sunucuya, reklama veya yapay zekâya gitmez. Hangilerini paylaşacağını sonraki ekranda seçersin.'**
  String get healthAccessPrivacy;

  /// No description provided for @healthOffer.
  ///
  /// In tr, this message translates to:
  /// **'Uyku, nabız ve antrenmanı da göster'**
  String get healthOffer;

  /// No description provided for @healthAddMore.
  ///
  /// In tr, this message translates to:
  /// **'Uyku, nabız ve antrenmanı ekle'**
  String get healthAddMore;

  /// No description provided for @healthPermissionHint.
  ///
  /// In tr, this message translates to:
  /// **'Eksik izinleri telefon ayarlarında Health Connect › NutriLens\'ten açabilirsin.'**
  String get healthPermissionHint;

  /// No description provided for @healthDurationHm.
  ///
  /// In tr, this message translates to:
  /// **'{h} sa {m} dk'**
  String healthDurationHm(String h, String m);

  /// No description provided for @healthDurationM.
  ///
  /// In tr, this message translates to:
  /// **'{m} dk'**
  String healthDurationM(String m);

  /// No description provided for @healthDistanceKm.
  ///
  /// In tr, this message translates to:
  /// **'{km} km'**
  String healthDistanceKm(String km);

  /// No description provided for @healthSleepLabel.
  ///
  /// In tr, this message translates to:
  /// **'Dün gece uyku'**
  String get healthSleepLabel;

  /// No description provided for @healthRestingLabel.
  ///
  /// In tr, this message translates to:
  /// **'Dinlenik nabız'**
  String get healthRestingLabel;

  /// No description provided for @healthBpm.
  ///
  /// In tr, this message translates to:
  /// **'{n} atım/dk'**
  String healthBpm(String n);

  /// No description provided for @workoutWalking.
  ///
  /// In tr, this message translates to:
  /// **'Yürüyüş'**
  String get workoutWalking;

  /// No description provided for @workoutRunning.
  ///
  /// In tr, this message translates to:
  /// **'Koşu'**
  String get workoutRunning;

  /// No description provided for @workoutCycling.
  ///
  /// In tr, this message translates to:
  /// **'Bisiklet'**
  String get workoutCycling;

  /// No description provided for @workoutSwimming.
  ///
  /// In tr, this message translates to:
  /// **'Yüzme'**
  String get workoutSwimming;

  /// No description provided for @workoutHiking.
  ///
  /// In tr, this message translates to:
  /// **'Doğa yürüyüşü'**
  String get workoutHiking;

  /// No description provided for @workoutStrength.
  ///
  /// In tr, this message translates to:
  /// **'Kuvvet'**
  String get workoutStrength;

  /// No description provided for @workoutYoga.
  ///
  /// In tr, this message translates to:
  /// **'Yoga'**
  String get workoutYoga;

  /// No description provided for @workoutOther.
  ///
  /// In tr, this message translates to:
  /// **'Antrenman'**
  String get workoutOther;

  /// No description provided for @healthTrendTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hareket ve sağlık'**
  String get healthTrendTitle;

  /// No description provided for @healthChipSteps.
  ///
  /// In tr, this message translates to:
  /// **'Adım'**
  String get healthChipSteps;

  /// No description provided for @healthChipCalories.
  ///
  /// In tr, this message translates to:
  /// **'Kalori'**
  String get healthChipCalories;

  /// No description provided for @healthChipSleep.
  ///
  /// In tr, this message translates to:
  /// **'Uyku'**
  String get healthChipSleep;

  /// No description provided for @healthChipPulse.
  ///
  /// In tr, this message translates to:
  /// **'Nabız'**
  String get healthChipPulse;

  /// No description provided for @healthChipHrv.
  ///
  /// In tr, this message translates to:
  /// **'HRV'**
  String get healthChipHrv;

  /// No description provided for @healthMs.
  ///
  /// In tr, this message translates to:
  /// **'{n} ms'**
  String healthMs(String n);

  /// No description provided for @healthTodayExcluded.
  ///
  /// In tr, this message translates to:
  /// **'Bugün ortalamaya girmez, gün bitmedi.'**
  String get healthTodayExcluded;

  /// No description provided for @healthSleepNote.
  ///
  /// In tr, this message translates to:
  /// **'Gece, uyandığın güne yazılır.'**
  String get healthSleepNote;

  /// No description provided for @healthInfoOnly.
  ///
  /// In tr, this message translates to:
  /// **'Bilgi amaçlıdır, tıbbi değerlendirme değildir.'**
  String get healthInfoOnly;

  /// No description provided for @healthHrvNote.
  ///
  /// In tr, this message translates to:
  /// **'{measure} ölçümü. Yalnız kendi geçmişinle karşılaştır.'**
  String healthHrvNote(String measure);

  /// No description provided for @healthTooOld.
  ///
  /// In tr, this message translates to:
  /// **'Daha eski veri okunamıyor.'**
  String get healthTooOld;

  /// No description provided for @healthNoData.
  ///
  /// In tr, this message translates to:
  /// **'Okunabilen veri yok. İzin verilmemiş ya da telefonunda kayıt olmayabilir.'**
  String get healthNoData;

  /// No description provided for @healthWorkoutCount.
  ///
  /// In tr, this message translates to:
  /// **'{n, plural, other{{n} antrenman}}'**
  String healthWorkoutCount(int n);

  /// No description provided for @adaptiveCalorieTitle.
  ///
  /// In tr, this message translates to:
  /// **'Uyarlanan kalori hedefi'**
  String get adaptiveCalorieTitle;

  /// No description provided for @adaptiveCalorieBody.
  ///
  /// In tr, this message translates to:
  /// **'Son öğün ortalaman {avgIntakeKcal} kcal ve kilo gidişatına göre günlük hedefin {suggestedTargetKcal} kcal ({deltaText}) olarak güncellenebilir.'**
  String adaptiveCalorieBody(
    int avgIntakeKcal,
    int suggestedTargetKcal,
    String deltaText,
  );

  /// No description provided for @adaptiveCalorieApply.
  ///
  /// In tr, this message translates to:
  /// **'{kcal} kcal uygula'**
  String adaptiveCalorieApply(int kcal);

  /// No description provided for @adaptiveCalorieDismiss.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi değil'**
  String get adaptiveCalorieDismiss;

  /// No description provided for @adaptiveCalorieActive.
  ///
  /// In tr, this message translates to:
  /// **'Uyarlanmış hedef aktif: {kcal} kcal'**
  String adaptiveCalorieActive(int kcal);

  /// No description provided for @adaptiveCalorieReset.
  ///
  /// In tr, this message translates to:
  /// **'Formüle dön'**
  String get adaptiveCalorieReset;

  /// No description provided for @weeklySummaryNotifTitle.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık özetin hazır'**
  String get weeklySummaryNotifTitle;

  /// No description provided for @weeklySummaryNotifBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu hafta {meals} öğün ve {glasses} bardak su kaydettin.'**
  String weeklySummaryNotifBody(int meals, int glasses);

  /// No description provided for @dormantReengageTitle.
  ///
  /// In tr, this message translates to:
  /// **'NutriLens\'te kaldığın yerden devam et'**
  String get dormantReengageTitle;

  /// No description provided for @dormantReengageBody.
  ///
  /// In tr, this message translates to:
  /// **'Bugün bir öğün veya su kaydı eklemek istersen buradayız.'**
  String get dormantReengageBody;

  /// No description provided for @weeklySummaryShareMeals.
  ///
  /// In tr, this message translates to:
  /// **'{count} öğün'**
  String weeklySummaryShareMeals(int count);

  /// No description provided for @weeklySummaryShareAvgKcal.
  ///
  /// In tr, this message translates to:
  /// **'Günlük ortalama kalori'**
  String get weeklySummaryShareAvgKcal;

  /// No description provided for @updateBannerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yeni sürüm hazır ({version})'**
  String updateBannerTitle(String version);

  /// No description provided for @updateBannerBody.
  ///
  /// In tr, this message translates to:
  /// **'Güncel özellikler ve iyileştirmeler için uygulamayı güncelleyebilirsin.'**
  String get updateBannerBody;

  /// No description provided for @updateBannerAction.
  ///
  /// In tr, this message translates to:
  /// **'Güncelle'**
  String get updateBannerAction;

  /// No description provided for @updateBannerLater.
  ///
  /// In tr, this message translates to:
  /// **'Sonra'**
  String get updateBannerLater;

  /// No description provided for @pastScanCounterfeitTitle.
  ///
  /// In tr, this message translates to:
  /// **'Taradığın bir ürün resmi listede'**
  String get pastScanCounterfeitTitle;

  /// No description provided for @pastScanCounterfeitBody.
  ///
  /// In tr, this message translates to:
  /// **'{product} ({brand}) Tarım Bakanlığı listesinde eşleşti.'**
  String pastScanCounterfeitBody(String product, String brand);

  /// No description provided for @firstContributorThanks.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürünü ekleyen ilk kişisin! Sonraki tarayanlar bundan faydalanacak.'**
  String get firstContributorThanks;

  /// No description provided for @firstContributorWithCredits.
  ///
  /// In tr, this message translates to:
  /// **'Bu ürünü ekleyen ilk kişisin! Sonraki tarayanlar bundan faydalanacak (+{credits} tarama hakkı).'**
  String firstContributorWithCredits(int credits);

  /// No description provided for @customThresholdsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Özel besin eşikleri (Premium)'**
  String get customThresholdsTitle;

  /// No description provided for @customThresholdsReset.
  ///
  /// In tr, this message translates to:
  /// **'Varsayılana dön'**
  String get customThresholdsReset;

  /// No description provided for @customThresholdsSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'100 g başına kişisel sınırlarını belirle (sıvılarda yarıya iner).'**
  String get customThresholdsSubtitle;

  /// No description provided for @thresholdMaxSugar.
  ///
  /// In tr, this message translates to:
  /// **'Maks. şeker (100 g)'**
  String get thresholdMaxSugar;

  /// No description provided for @thresholdMaxSalt.
  ///
  /// In tr, this message translates to:
  /// **'Maks. tuz (100 g)'**
  String get thresholdMaxSalt;

  /// No description provided for @thresholdMaxSatFat.
  ///
  /// In tr, this message translates to:
  /// **'Maks. doymuş yağ (100 g)'**
  String get thresholdMaxSatFat;

  /// No description provided for @thresholdMinFiber.
  ///
  /// In tr, this message translates to:
  /// **'Min. lif (100 g)'**
  String get thresholdMinFiber;

  /// No description provided for @thresholdMinProtein.
  ///
  /// In tr, this message translates to:
  /// **'Min. protein (100 g)'**
  String get thresholdMinProtein;

  /// No description provided for @healthSafetyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bunlardan biri sende var mı?'**
  String get healthSafetyTitle;

  /// No description provided for @healthSafetyConditions.
  ///
  /// In tr, this message translates to:
  /// **'• Hamilelik veya emzirme\n• Diyabet\n• Düzenli ilaç kullanımı\n• Geçmişte veya şu an yeme bozukluğu\n• 18 yaşından küçük olmak'**
  String get healthSafetyConditions;

  /// No description provided for @healthSafetyPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Hangisi olduğunu sormuyoruz. Cevabın sunucularımıza gönderilmez.'**
  String get healthSafetyPrivacy;

  /// No description provided for @healthSafetyYes.
  ///
  /// In tr, this message translates to:
  /// **'Evet, en az biri var'**
  String get healthSafetyYes;

  /// No description provided for @healthSafetyNo.
  ///
  /// In tr, this message translates to:
  /// **'Hayır, hiçbiri yok'**
  String get healthSafetyNo;

  /// No description provided for @healthSafetyCalorieNote.
  ///
  /// In tr, this message translates to:
  /// **'Verdiğin bilgilere göre kalori açığı önermiyoruz; hedefin kilo vermek için düşürülmedi. Sana uygun hedefi hekiminle belirle.'**
  String get healthSafetyCalorieNote;

  /// No description provided for @healthSafetyFastingNote.
  ///
  /// In tr, this message translates to:
  /// **'Verdiğin bilgilere göre aralıklı oruç önermiyoruz. Oruç tutmadan önce hekimine danış.'**
  String get healthSafetyFastingNote;

  /// No description provided for @healthSafetyChange.
  ///
  /// In tr, this message translates to:
  /// **'Cevabımı değiştir'**
  String get healthSafetyChange;

  /// No description provided for @quickAddTextAction.
  ///
  /// In tr, this message translates to:
  /// **'Ne yedin? Yaz, hesaplayalım'**
  String get quickAddTextAction;

  /// No description provided for @quickAddRecentTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aynısından mı yedin? Dokun, eklensin'**
  String get quickAddRecentTitle;

  /// No description provided for @mealRepeatAction.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar ekle'**
  String get mealRepeatAction;

  /// No description provided for @mealRepeatNamed.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar ekle: {name}'**
  String mealRepeatNamed(String name);

  /// No description provided for @mealAddedToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugüne eklendi: {name}'**
  String mealAddedToday(String name);

  /// No description provided for @undo.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get undo;

  /// No description provided for @mealTextTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yazarak ekle'**
  String get mealTextTitle;

  /// No description provided for @mealTextHint.
  ///
  /// In tr, this message translates to:
  /// **'Örn: 2 yumurta, 1 dilim ekmek, 5 zeytin'**
  String get mealTextHint;

  /// No description provided for @mealTextHelp.
  ///
  /// In tr, this message translates to:
  /// **'Miktarı da yazarsan sonuç daha doğru olur.'**
  String get mealTextHelp;

  /// No description provided for @mealTextCalculate.
  ///
  /// In tr, this message translates to:
  /// **'Hesapla'**
  String get mealTextCalculate;

  /// No description provided for @mealTextEmptyResult.
  ///
  /// In tr, this message translates to:
  /// **'Bu yazıdan besin değeri çıkaramadık. Yiyecekleri ve miktarlarını yazıp tekrar dene.'**
  String get mealTextEmptyResult;

  /// No description provided for @mealTextEstimateNote.
  ///
  /// In tr, this message translates to:
  /// **'Bunlar yaklaşık değerler. Kaydettikten sonra düzenleyebilirsin.'**
  String get mealTextEstimateNote;

  /// No description provided for @mealTypeQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Hangi öğün?'**
  String get mealTypeQuestion;

  /// No description provided for @productAddToDiary.
  ///
  /// In tr, this message translates to:
  /// **'Günlüğe ekle'**
  String get productAddToDiary;

  /// No description provided for @productAmountField.
  ///
  /// In tr, this message translates to:
  /// **'Miktar (g veya ml)'**
  String get productAmountField;

  /// No description provided for @productAmountInvalid.
  ///
  /// In tr, this message translates to:
  /// **'1 ile 2000 arasında bir miktar yaz.'**
  String get productAmountInvalid;

  /// No description provided for @nutrientDataMissing.
  ///
  /// In tr, this message translates to:
  /// **'Bazı öğünlerin protein veya lif bilgisi eksik; gerçek değer daha yüksek olabilir.'**
  String get nutrientDataMissing;

  /// No description provided for @nutrientTargetsInfo.
  ///
  /// In tr, this message translates to:
  /// **'Genel günlük öneri: protein için kilo başına 0,83 g (kilonu girmediysen 50 g), lif için en az 25 g. Tıbbi tavsiye değildir.'**
  String get nutrientTargetsInfo;

  /// No description provided for @dietReportTitle.
  ///
  /// In tr, this message translates to:
  /// **'Diyetisyen raporu'**
  String get dietReportTitle;

  /// No description provided for @dietReportSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Öğünlerini PDF olarak paylaş'**
  String get dietReportSubtitle;

  /// No description provided for @dietReportHeading.
  ///
  /// In tr, this message translates to:
  /// **'Beslenme raporu'**
  String get dietReportHeading;

  /// No description provided for @dietReportPeriod.
  ///
  /// In tr, this message translates to:
  /// **'Son {days} gün'**
  String dietReportPeriod(int days);

  /// No description provided for @dietReportLogged.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı gün: {logged} / {days} · Öğün: {meals}'**
  String dietReportLogged(int logged, int days, int meals);

  /// No description provided for @dietReportAverage.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı günlerin ortalaması'**
  String get dietReportAverage;

  /// No description provided for @dietReportDaily.
  ///
  /// In tr, this message translates to:
  /// **'Gün gün toplam'**
  String get dietReportDaily;

  /// No description provided for @dietReportMeals.
  ///
  /// In tr, this message translates to:
  /// **'Yenilenler'**
  String get dietReportMeals;

  /// No description provided for @dietReportDay.
  ///
  /// In tr, this message translates to:
  /// **'Gün'**
  String get dietReportDay;

  /// No description provided for @dietReportMeal.
  ///
  /// In tr, this message translates to:
  /// **'Öğün'**
  String get dietReportMeal;

  /// No description provided for @dietReportTime.
  ///
  /// In tr, this message translates to:
  /// **'Saat'**
  String get dietReportTime;

  /// No description provided for @dietReportFood.
  ///
  /// In tr, this message translates to:
  /// **'Yiyecek'**
  String get dietReportFood;

  /// No description provided for @dietReportAmount.
  ///
  /// In tr, this message translates to:
  /// **'Miktar'**
  String get dietReportAmount;

  /// No description provided for @dietReportWeightChange.
  ///
  /// In tr, this message translates to:
  /// **'Dönemdeki değişim (kg)'**
  String get dietReportWeightChange;

  /// No description provided for @dietReportPartial.
  ///
  /// In tr, this message translates to:
  /// **'* Bazı öğünlerde bu bilgi eksik; gerçek değer daha yüksek olabilir.'**
  String get dietReportPartial;

  /// No description provided for @dietReportNote.
  ///
  /// In tr, this message translates to:
  /// **'Değerler fotoğraftan, yazıdan ve ürün etiketinden alınan tahminlerdir. Tıbbi belge değildir.'**
  String get dietReportNote;

  /// No description provided for @dietReportIncludeBody.
  ///
  /// In tr, this message translates to:
  /// **'Yaş, boy ve kilomu ekle'**
  String get dietReportIncludeBody;

  /// No description provided for @dietReportPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Rapor telefonunda hazırlanır, yalnızca senin seçtiğin kişiye gönderilir.'**
  String get dietReportPrivacy;

  /// No description provided for @dietReportShare.
  ///
  /// In tr, this message translates to:
  /// **'PDF olarak paylaş'**
  String get dietReportShare;

  /// No description provided for @productMissingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eksik bilgi: {fields}'**
  String productMissingTitle(String fields);

  /// No description provided for @productMissingScoreNote.
  ///
  /// In tr, this message translates to:
  /// **'Sağlık puanı hesaplanamadı.'**
  String get productMissingScoreNote;

  /// No description provided for @productMissingIngredientsNote.
  ///
  /// In tr, this message translates to:
  /// **'Alerjen ve katkı kontrolü yapılamadı. Ambalajdaki listeye bak.'**
  String get productMissingIngredientsNote;

  /// No description provided for @productMissingEnergyNote.
  ///
  /// In tr, this message translates to:
  /// **'Kalori bilinmediği için günlüğe eklenemiyor.'**
  String get productMissingEnergyNote;

  /// No description provided for @productCompleteInfo.
  ///
  /// In tr, this message translates to:
  /// **'Bilgileri tamamla'**
  String get productCompleteInfo;

  /// No description provided for @productAdditivesUnknown.
  ///
  /// In tr, this message translates to:
  /// **'İçindekiler bilinmediği için katkı maddeleri de bilinmiyor.'**
  String get productAdditivesUnknown;

  /// No description provided for @breathingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Nefes egzersizi'**
  String get breathingTitle;

  /// No description provided for @breathingProgress.
  ///
  /// In tr, this message translates to:
  /// **'{done} / {goal} set'**
  String breathingProgress(int done, int goal);

  /// No description provided for @breathingMethodEven.
  ///
  /// In tr, this message translates to:
  /// **'Günlük denge'**
  String get breathingMethodEven;

  /// No description provided for @breathingMethodLongExhale.
  ///
  /// In tr, this message translates to:
  /// **'Stres anında sakinleşme'**
  String get breathingMethodLongExhale;

  /// No description provided for @breathingMethodBox.
  ///
  /// In tr, this message translates to:
  /// **'Odaklanma'**
  String get breathingMethodBox;

  /// No description provided for @breathingMethodFourSevenEight.
  ///
  /// In tr, this message translates to:
  /// **'Uykuya geçiş'**
  String get breathingMethodFourSevenEight;

  /// No description provided for @breathingMethodOneOneTwo.
  ///
  /// In tr, this message translates to:
  /// **'Gevşeme'**
  String get breathingMethodOneOneTwo;

  /// No description provided for @breathingRhythm.
  ///
  /// In tr, this message translates to:
  /// **'{pattern} sn · {rounds} tur'**
  String breathingRhythm(String pattern, int rounds);

  /// No description provided for @breathingEasy.
  ///
  /// In tr, this message translates to:
  /// **'Kolay ritim'**
  String get breathingEasy;

  /// No description provided for @breathingEasyBody.
  ///
  /// In tr, this message translates to:
  /// **'Nefesler biraz daha kısa olur.'**
  String get breathingEasyBody;

  /// No description provided for @breathingInhale.
  ///
  /// In tr, this message translates to:
  /// **'Nefes al'**
  String get breathingInhale;

  /// No description provided for @breathingHold.
  ///
  /// In tr, this message translates to:
  /// **'Tut'**
  String get breathingHold;

  /// No description provided for @breathingExhale.
  ///
  /// In tr, this message translates to:
  /// **'Nefes ver'**
  String get breathingExhale;

  /// No description provided for @breathingRound.
  ///
  /// In tr, this message translates to:
  /// **'Tur {round} / {total}'**
  String breathingRound(int round, int total);

  /// No description provided for @breathingSetDone.
  ///
  /// In tr, this message translates to:
  /// **'Set tamamlandı'**
  String get breathingSetDone;

  /// No description provided for @breathingAgain.
  ///
  /// In tr, this message translates to:
  /// **'Bir set daha'**
  String get breathingAgain;

  /// No description provided for @breathingInterrupted.
  ///
  /// In tr, this message translates to:
  /// **'Egzersiz yarıda kaldı, bu set sayılmadı.'**
  String get breathingInterrupted;

  /// No description provided for @breathingRestart.
  ///
  /// In tr, this message translates to:
  /// **'Baştan başla'**
  String get breathingRestart;

  /// No description provided for @breathingFinish.
  ///
  /// In tr, this message translates to:
  /// **'Bitir'**
  String get breathingFinish;

  /// No description provided for @breathingSafetyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Başlamadan önce'**
  String get breathingSafetyTitle;

  /// No description provided for @breathingSafetyBody.
  ///
  /// In tr, this message translates to:
  /// **'Araç kullanırken ya da sudayken yapma. Başın dönerse bırak ve normal nefes al. Hamileysen ya da kalp, tansiyon veya solunum rahatsızlığın varsa önce doktoruna danış.'**
  String get breathingSafetyBody;

  /// No description provided for @breathingSafetyAccept.
  ///
  /// In tr, this message translates to:
  /// **'Anladım'**
  String get breathingSafetyAccept;

  /// No description provided for @breathingReminderSwitch.
  ///
  /// In tr, this message translates to:
  /// **'Nefes hatırlatıcısı'**
  String get breathingReminderSwitch;

  /// No description provided for @breathingReminderTime.
  ///
  /// In tr, this message translates to:
  /// **'Hatırlatma saati'**
  String get breathingReminderTime;

  /// No description provided for @breathingReminderTitle.
  ///
  /// In tr, this message translates to:
  /// **'Nefes molası'**
  String get breathingReminderTitle;

  /// No description provided for @breathingReminderBody.
  ///
  /// In tr, this message translates to:
  /// **'Birkaç dakikan varsa bir nefes seti yap.'**
  String get breathingReminderBody;

  /// No description provided for @breathingDayCountUnit.
  ///
  /// In tr, this message translates to:
  /// **'{count} günlük nefes kaydı'**
  String breathingDayCountUnit(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'en',
    'es',
    'pt',
    'tr',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
    case 'tr':
      return AppLocalizationsTr();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
