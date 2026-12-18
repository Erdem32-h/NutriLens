import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/constants/store_links.dart';

void main() {
  test('iOS güncelleme linki uygulama kimliğini içerir', () {
    expect(
      StoreLinks.appListingFor(TargetPlatform.iOS),
      matches(RegExp(r'^https://apps\.apple\.com/.*id\d+$')),
    );
  });
}
