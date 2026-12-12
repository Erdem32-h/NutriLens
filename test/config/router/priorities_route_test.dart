// Önceliklerim, ürün ve tabak sonucu ekranlarından (kabuğun dışı) push'lanır.
// Rota ShellRoute içinde olursa ikinci bir kabuk aynı navigator anahtarıyla
// kurulur ve ekran boş açılır; bu yüzden gerçek yönlendirici denetlenir.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:nutrilens/config/router/app_router.dart';
import 'package:nutrilens/config/router/route_names.dart';

Iterable<String?> _namesInsideShell(
  List<RouteBase> routes, {
  bool inShell = false,
}) sync* {
  for (final r in routes) {
    if (inShell && r is GoRoute && r.parentNavigatorKey == null) yield r.name;
    yield* _namesInsideShell(r.routes, inShell: inShell || r is ShellRoute);
  }
}

void main() {
  testWidgets('Önceliklerim rotası alt menü kabuğunun dışındadır', (
    tester,
  ) async {
    late GoRouter router;
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            router = createRouter(ref);
            return const SizedBox();
          },
        ),
      ),
    );
    addTearDown(router.dispose);

    final inShell = _namesInsideShell(router.configuration.routes).toList();
    expect(inShell, contains(RouteNames.profile)); // tarama gerçekten çalışıyor
    expect(inShell, isNot(contains(RouteNames.personalPriorities)));
    expect(router.namedLocation(RouteNames.personalPriorities), '/priorities');
  });
}
