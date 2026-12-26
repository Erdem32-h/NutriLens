import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// App Store rejection risks that a refactor could silently bring back.
void main() {
  test('no user-facing text names Google Play (App Store 2.3.10)', () {
    for (final file in Directory('lib/l10n').listSync().whereType<File>()) {
      expect(
        file.readAsStringSync(),
        isNot(matches(RegExp('Google Play|Play Store'))),
        reason: file.path,
      );
    }
  });

  test('the screen is never recorded (App Store 2.5.14)', () {
    expect(
      File('lib/main.dart').readAsStringSync(),
      isNot(contains('options.replay')),
    );
  });

  test('the privacy manifest declares what leaves the device', () {
    final manifest = File(
      'ios/Runner/PrivacyInfo.xcprivacy',
    ).readAsStringSync();
    for (final type in ['Health', 'OtherUserContent', 'PhotosorVideos']) {
      expect(
        manifest,
        matches(
          RegExp(
            'NSPrivacyCollectedDataType$type</string>\\s*'
            '<key>NSPrivacyCollectedDataTypeLinked</key>\\s*<true/>',
          ),
        ),
        reason: type,
      );
    }
  });
}
