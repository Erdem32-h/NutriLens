import 'package:flutter/widgets.dart';

/// The app's root navigator. Lives outside `app_router.dart` so a provider can
/// show a dialog without importing every screen.
final rootNavigatorKey = GlobalKey<NavigatorState>();
