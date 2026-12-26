import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Only the iPhone / iPad can show Apple's sheet for the app's own id.
bool canEndAppleLink(User? user) =>
    defaultTargetPlatform == TargetPlatform.iOS &&
    (user?.appMetadata['provider'] == 'apple' ||
        (user?.identities ?? const []).any((i) => i.provider == 'apple'));

/// Apple's one-time code for ending the "Sign in with Apple" link when the
/// account is deleted (App Store 5.1.1(v)). The server uses it at once and
/// stores nothing. Null when the user closes the sheet or Apple fails.
Future<String?> requestAppleDeletionCode() async {
  try {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: const [],
    );
    return credential.authorizationCode;
  } on SignInWithAppleException {
    return null;
  } on PlatformException {
    return null;
  }
}
