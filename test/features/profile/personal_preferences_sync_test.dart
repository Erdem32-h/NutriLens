import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/profile/data/datasources/personal_preferences_remote_datasource.dart';
import 'package:nutrilens/features/profile/domain/personal_thresholds.dart';
import 'package:nutrilens/features/profile/presentation/providers/personal_priorities_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRemote extends Mock implements PersonalPreferencesRemoteDataSource {}

void main() {
  const older = '2026-12-10T10:00:00.000Z';
  const newer = '2026-12-12T10:00:00.000Z';
  late _MockRemote remote;

  setUpAll(() {
    registerFallbackValue(const PersonalThresholds());
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(<FitCriterion>{});
  });

  setUp(() {
    remote = _MockRemote();
    when(
      () => remote.upsert(
        userId: any(named: 'userId'),
        priorities: any(named: 'priorities'),
        thresholds: any(named: 'thresholds'),
        updatedAt: any(named: 'updatedAt'),
      ),
    ).thenAnswer((_) async {});
  });

  void cloud(Set<FitCriterion> priorities, String updatedAt) =>
      when(() => remote.fetch(any())).thenAnswer(
        (_) async => PersonalPreferencesSnapshot(
          priorities: priorities,
          thresholds: const PersonalThresholds(),
          updatedAt: DateTime.parse(updatedAt),
        ),
      );

  Future<SharedPreferences> run(Map<String, Object> local) async {
    SharedPreferences.setMockInitialValues(local);
    final prefs = await SharedPreferences.getInstance();
    await syncPersonalPreferences(prefs: prefs, remote: remote, userId: 'b');
    return prefs;
  }

  List<String> saved(SharedPreferences p) =>
      p.getStringList('personal_priorities') ?? const [];

  Set<FitCriterion> pushed() =>
      verify(
            () => remote.upsert(
              userId: 'b',
              priorities: captureAny(named: 'priorities'),
              thresholds: any(named: 'thresholds'),
              updatedAt: any(named: 'updatedAt'),
            ),
          ).captured.single
          as Set<FitCriterion>;

  test('başka cihazda boşaltılan liste burada da boşalır', () async {
    cloud({}, newer);
    final prefs = await run({
      'personal_priorities': ['lowSugar'],
      'personal_preferences_updated_at': older,
    });
    expect(saved(prefs), isEmpty);
  });

  test('çevrimdışı boşaltılan liste eski buluttan geri gelmez', () async {
    cloud({FitCriterion.lowSugar}, older);
    final prefs = await run({
      'personal_priorities': <String>[],
      'personal_preferences_updated_at': newer,
    });
    expect(saved(prefs), isEmpty);
    expect(pushed(), isEmpty);
  });

  test('eski sürümden gelen yerel tercih buluta yedeklenir', () async {
    when(() => remote.fetch(any())).thenAnswer((_) async => null);
    await run({
      'personal_priorities': ['lowSalt'],
    });
    expect(pushed(), {FitCriterion.lowSalt});
  });

  test('önceki hesabın tercihleri yeni hesaba geçmez', () async {
    cloud({FitCriterion.highFiber}, older);
    final prefs = await run({
      'personal_priorities': ['lowSugar'],
      'personal_preferences_updated_at': newer,
      'personal_preferences_owner': 'a',
    });
    expect(saved(prefs), ['highFiber']);
    verifyNever(
      () => remote.upsert(
        userId: any(named: 'userId'),
        priorities: any(named: 'priorities'),
        thresholds: any(named: 'thresholds'),
        updatedAt: any(named: 'updatedAt'),
      ),
    );
  });

  test('bulut okunamazsa yerel veri buluta yazılmaz', () async {
    when(() => remote.fetch(any())).thenThrow(Exception('offline'));
    await expectLater(
      run({
        'personal_priorities': ['lowSugar'],
      }),
      throwsException,
    );
    verifyNever(
      () => remote.upsert(
        userId: any(named: 'userId'),
        priorities: any(named: 'priorities'),
        thresholds: any(named: 'thresholds'),
        updatedAt: any(named: 'updatedAt'),
      ),
    );
  });
}
