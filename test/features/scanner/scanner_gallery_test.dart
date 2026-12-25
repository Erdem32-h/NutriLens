import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/services/scan_limit_service.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_colors.dart';
import 'package:nutrilens/features/scanner/presentation/providers/scanner_mode_provider.dart';
import 'package:nutrilens/features/scanner/presentation/screens/scanner_screen.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

class _UnusedClient extends Mock implements SupabaseClient {}

const _pickerChannel = MethodChannel('plugins.flutter.io/image_picker');
const _cameraChannel = MethodChannel('plugins.flutter.io/camera');

const _galleryLabel = 'Galeriden Seç';
const _manualLabel = 'Barkodu El ile Girin';

/// Only the hardware boundary is fake, as in scanner_route_return_test.
class _ScannerHardware extends MobileScannerPlatform {
  final captures = StreamController<BarcodeCapture?>.broadcast();
  bool running = false;
  String? analyzedPath;
  BarcodeCapture? photoResult;
  Object? photoError;

  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    running = true;
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      size: Size(640, 480),
    );
  }

  @override
  Future<BarcodeCapture?> analyzeImage(
    String path, {
    List<BarcodeFormat> formats = const <BarcodeFormat>[],
  }) async {
    analyzedPath = path;
    if (photoError case final error?) throw error;
    return photoResult;
  }

  @override
  Future<void> stop() async => running = false;
  @override
  Future<void> dispose() async => running = false;
  @override
  Widget buildCameraView() => const ColoredBox(color: Colors.green);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Mounts the real scanner in [mode] (0 barcode, 1 food). [pick] answers the
/// system photo picker with a file path, or null for "backed out".
Future<_ScannerHardware> _pumpScanner(
  WidgetTester tester, {
  required int mode,
  Future<String?> Function()? pick,
  Locale locale = const Locale('tr'),
}) async {
  final original = MobileScannerPlatform.instance;
  final hardware = _ScannerHardware();
  MobileScannerPlatform.instance = hardware;
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    _cameraChannel,
    (call) async => call.method == 'availableCameras' ? <Object>[] : null,
  );
  messenger.setMockMethodCallHandler(_pickerChannel, (call) async {
    expect(call.method, 'pickImage');
    return pick?.call();
  });
  SharedPreferences.setMockInitialValues({'scanner.camera_worked_v1': true});
  final prefs = await SharedPreferences.getInstance();
  final router = GoRouter(
    initialLocation: '/scanner',
    routes: [
      GoRoute(path: '/scanner', builder: (_, _) => const ScannerScreen()),
      GoRoute(
        path: '/product/:barcode',
        builder: (_, state) =>
            Scaffold(body: Text('product ${state.pathParameters['barcode']}')),
      ),
      GoRoute(
        path: '/food-result',
        builder: (_, state) =>
            Scaffold(body: Text('meal ${state.extra! as Uint8List}')),
      ),
    ],
  );
  addTearDown(() {
    MobileScannerPlatform.instance = original;
    messenger.setMockMethodCallHandler(_cameraChannel, null);
    messenger.setMockMethodCallHandler(_pickerChannel, null);
    router.dispose();
    unawaited(hardware.captures.close());
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        pendingScannerModeProvider.overrideWith((ref) => mode),
        isGuestProvider.overrideWithValue(false),
        // Premium short-circuits the scan check, so the client is never used.
        isPremiumProvider.overrideWithValue(true),
        scanLimitServiceProvider.overrideWithValue(
          ScanLimitService(_UnusedClient()),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(extensions: const [AppColorsExtension.light]),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await _settle(tester);
  return hardware;
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await _settle(tester);
}

void main() {
  group('barcode mode', () {
    testWidgets('opens the product read from a gallery photo', (tester) async {
      final hardware = await _pumpScanner(
        tester,
        mode: 0,
        pick: () async => '/photos/pack.jpg',
      );
      hardware.photoResult = const BarcodeCapture(
        barcodes: [
          Barcode(rawValue: 'https://example.com/promo'),
          Barcode(rawValue: '8000500310427'),
        ],
      );

      await tester.tap(find.text(_galleryLabel));
      await _settle(tester);

      expect(hardware.analyzedPath, '/photos/pack.jpg');
      expect(find.text('product 8000500310427'), findsOneWidget);
      expect(hardware.running, isFalse);

      GoRouter.of(tester.element(find.textContaining('product'))).pop();
      await _settle(tester);
      expect(hardware.running, isTrue);
      await _unmount(tester);
    });

    testWidgets('says so and resumes when the photo has no barcode', (
      tester,
    ) async {
      final hardware = await _pumpScanner(
        tester,
        mode: 0,
        pick: () async => '/photos/cat.jpg',
      );

      await tester.tap(find.text(_galleryLabel));
      await _settle(tester);

      expect(
        find.textContaining('Bu fotoğrafta barkod bulunamadı'),
        findsOneWidget,
      );
      expect(find.byType(ScannerScreen), findsOneWidget);
      expect(hardware.running, isTrue);
      await _unmount(tester);
    });

    testWidgets('reports an unreadable photo as such', (tester) async {
      final hardware = await _pumpScanner(
        tester,
        mode: 0,
        pick: () async => '/photos/broken.jpg',
      );
      hardware.photoError = const MobileScannerBarcodeException('bad image');

      await tester.tap(find.text(_galleryLabel));
      await _settle(tester);

      expect(find.textContaining('Fotoğraf açılamadı'), findsOneWidget);
      expect(hardware.running, isTrue);
      await _unmount(tester);
    });

    testWidgets('backing out of the picker resumes scanning silently', (
      tester,
    ) async {
      final hardware = await _pumpScanner(tester, mode: 0);

      await tester.tap(find.text(_galleryLabel));
      await _settle(tester);

      expect(find.byType(SnackBar), findsNothing);
      expect(hardware.analyzedPath, isNull);
      expect(hardware.running, isTrue);

      hardware.captures.add(
        const BarcodeCapture(barcodes: [Barcode(rawValue: '8695077002334')]),
      );
      await _settle(tester);
      expect(find.text('product 8695077002334'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the camera is off while the picker is open', (tester) async {
      final picker = Completer<String?>();
      final hardware = await _pumpScanner(
        tester,
        mode: 0,
        pick: () => picker.future,
      );

      await tester.tap(find.text(_galleryLabel));
      await _settle(tester);
      expect(hardware.running, isFalse);

      // Android backgrounds the app for the picker; coming back must not
      // restart the scanner before the photo has been handled.
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await _settle(tester);
      expect(hardware.running, isFalse);

      picker.complete(null);
      await _settle(tester);
      expect(hardware.running, isTrue);
      await _unmount(tester);
    });

    testWidgets('a typed barcode opens the product', (tester) async {
      await _pumpScanner(tester, mode: 0);

      await tester.tap(find.text(_manualLabel));
      await _settle(tester);
      expect(
        tester.testTextInput.isVisible,
        isTrue,
        reason: 'The keyboard must open without an extra tap on the field',
      );
      await tester.enterText(find.byType(TextFormField), '8695077002334');
      await tester.tap(find.text('Ara'));
      await _settle(tester);

      expect(find.text('product 8695077002334'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('food mode', () {
    testWidgets('sends the picked photo to meal analysis', (tester) async {
      final dir = Directory.systemTemp.createTempSync('scanner_gallery');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = File('${dir.path}/meal.jpg')..writeAsBytesSync([1, 2, 3]);
      await _pumpScanner(tester, mode: 1, pick: () async => photo.path);

      await tester.tap(find.text(_galleryLabel));
      await _settle(tester);

      expect(find.text('meal [1, 2, 3]'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('backing out of the picker stays on the scanner', (
      tester,
    ) async {
      await _pumpScanner(tester, mode: 1);

      await tester.tap(find.text(_galleryLabel));
      await _settle(tester);

      expect(find.byType(ScannerScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await _unmount(tester);
    });
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('buttons fit a small phone in $locale', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await _pumpScanner(tester, mode: 0, locale: locale);

      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });
  }
}
