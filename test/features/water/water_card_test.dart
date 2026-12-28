import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/features/water/presentation/providers/water_provider.dart';
import 'package:nutrilens/features/water/presentation/widgets/water_card.dart';

import 'water_widget_harness.dart';

void main() {
  testWidgets('baslangicta 0 / 10, eksi pasif', (tester) async {
    await pumpWaterWidget(tester, const WaterCard());

    expect(find.text('0 / 10 bardak'), findsOneWidget);
    final minus = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.remove_rounded),
    );
    expect(minus.onPressed, isNull);
  });

  testWidgets('+1 sayar, ilk seferde hatirlatma sorusu cikar', (tester) async {
    await pumpWaterWidget(tester, const WaterCard());

    await tester.tap(find.text('+1 bardak'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 10 bardak'), findsOneWidget);
    expect(find.text('Gerideysen hatırlatayım mı?'), findsOneWidget);
  });

  testWidgets('soru ikinci bardakta tekrar cikmaz', (tester) async {
    final h = await pumpWaterWidget(tester, const WaterCard());
    await h.prefs.setBool('water_reminder_prompt_shown', true);

    await tester.tap(find.text('+1 bardak'));
    await tester.pumpAndSettle();

    expect(find.text('Gerideysen hatırlatayım mı?'), findsNothing);
  });

  testWidgets('soru aksiyonu izin ister ve hatirlatmayi kurar', (tester) async {
    final h = await pumpWaterWidget(tester, const WaterCard());

    await tester.tap(find.text('+1 bardak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();

    verify(() => h.notifications.requestPermission()).called(1);
    expect(h.prefs.getBool('water_reminder_enabled'), isTrue);
  });

  testWidgets('eksi bir bardak geri alir', (tester) async {
    await pumpWaterWidget(tester, const WaterCard());
    await tester.tap(find.text('+1 bardak'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bir bardak çıkar'));
    await tester.pumpAndSettle();

    expect(find.text('0 / 10 bardak'), findsOneWidget);
  });

  group('+1 bardak butonu', () {
    Finder button() => find.widgetWithText(FilledButton, '+1 bardak');

    testWidgets('bir bardak ekler, kaynagi card_button', (tester) async {
      await pumpWaterWidget(tester, const WaterCard());

      await tester.tap(button());
      await tester.pumpAndSettle();

      expect(find.text('1 / 10 bardak'), findsOneWidget);
      final analytics =
          ProviderScope.containerOf(
                tester.element(find.byType(WaterCard)),
              ).read(analyticsServiceProvider)
              as RecordingAnalytics;
      expect(analytics.props[FunnelEvents.waterGlassAdded], {
        'source': 'card_button',
      });
    });

    testWidgets('hedef asilinca da ekler', (tester) async {
      await pumpWaterWidget(tester, const WaterCard());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WaterCard)),
      );
      await container.read(waterControllerProvider).setGoal(1, (
        title: 't',
        body: 'b',
      ));
      await tester.pumpAndSettle();

      await tester.tap(button());
      await tester.pumpAndSettle();
      await tester.tap(button());
      await tester.pumpAndSettle();

      expect(find.text('2 / 1 bardak'), findsOneWidget);
    });

    // The card's own onTap pushes the water route; the harness has no
    // GoRouter, so if the tap leaked to the card this would throw.
    testWidgets('su ekranini acmaz', (tester) async {
      await pumpWaterWidget(tester, const WaterCard());

      await tester.tap(button());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(WaterCard), findsOneWidget);
    });

    testWidgets('ilk bardakta hatirlatma sorusu cikar', (tester) async {
      await pumpWaterWidget(tester, const WaterCard());

      await tester.tap(button());
      await tester.pumpAndSettle();

      expect(find.text('Gerideysen hatırlatayım mı?'), findsOneWidget);
    });
  });

  testWidgets('hedefe ulasinca mesaj gorunur', (tester) async {
    await pumpWaterWidget(tester, const WaterCard());
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WaterCard)),
    );
    await container.read(waterControllerProvider).setGoal(1, (
      title: 't',
      body: 'b',
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('+1 bardak'));
    await tester.pumpAndSettle();

    expect(find.text('Günlük hedefe ulaştın'), findsOneWidget);
  });

  Future<void> setGoal(WidgetTester tester, int goal) async {
    await ProviderScope.containerOf(
      tester.element(find.byType(WaterCard)),
    ).read(waterControllerProvider).setGoal(goal, (title: 't', body: 'b'));
    await tester.pumpAndSettle();
  }

  group('bardak satırı', () {
    for (final goal in [10, 14, 20]) {
      testWidgets('$goal bardak hedefi 320 dp\'de tek satıra sığar', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await pumpWaterWidget(tester, const WaterCard());
        await setGoal(tester, goal);

        final first = find.byKey(const ValueKey('water-glass-0'));
        final last = find.byKey(ValueKey('water-glass-${goal - 1}'));
        expect(tester.getTopLeft(last).dy, tester.getTopLeft(first).dy);
        expect(tester.getSize(last).width, greaterThan(6));
        expect(
          tester.getBottomRight(last).dx,
          lessThanOrEqualTo(tester.getBottomRight(find.byType(WaterCard)).dx),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('hedef aşılınca satır uzamaz', (tester) async {
      await pumpWaterWidget(tester, const WaterCard());
      await setGoal(tester, 1);

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('+1 bardak'));
        await tester.pumpAndSettle();
      }

      expect(find.text('2 / 1 bardak'), findsOneWidget);
      expect(find.byKey(const ValueKey('water-glass-1')), findsNothing);
    });

    testWidgets('bardağa dokunmak saymaz', (tester) async {
      await pumpWaterWidget(tester, const WaterCard());

      await tester.tap(find.byKey(const ValueKey('water-glass-0')));
      await tester.pumpAndSettle();
      // The tap reaches the card, whose route the harness does not have.
      tester.takeException();

      expect(find.text('0 / 10 bardak'), findsOneWidget);
    });
  });
}
