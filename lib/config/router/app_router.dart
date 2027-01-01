import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../supabase/supabase_config.dart';
import '../../core/session/app_session.dart';
import '../../core/utils/gs1_digital_link.dart';
import '../../features/app_shell/app_shell_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/scanner/presentation/screens/scanner_page.dart';
import '../../features/products/presentation/screens/products_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/product/presentation/screens/product_detail_screen.dart';
import '../../features/product/presentation/screens/edit_product_screen.dart';
import '../../features/scanner/presentation/screens/food_result_screen.dart';
import '../../features/feed/presentation/screens/feed_screen.dart';
import '../../features/meals/presentation/screens/all_meals_screen.dart';
import '../../features/meals/presentation/screens/meals_screen.dart';
import '../../features/meals/presentation/screens/meal_detail_screen.dart';
import '../../features/meals/presentation/screens/daily_coach_screen.dart';
import '../../features/meals/presentation/screens/diet_report_screen.dart';
import '../../features/meals/domain/entities/meal_entry_entity.dart';
import '../../features/premium/presentation/screens/paywall_screen.dart';
import '../../features/premium/presentation/screens/subscription_screen.dart';
import '../../features/profile/presentation/screens/allergen_selection_screen.dart';
import '../../features/profile/presentation/screens/diet_filter_screen.dart';
import '../../features/profile/presentation/screens/oil_filter_screen.dart';
import '../../features/profile/presentation/screens/chemical_filter_screen.dart';
import '../../features/profile/presentation/screens/personal_priorities_screen.dart';
import '../../features/profile/presentation/screens/family_profiles_screen.dart';
import '../../features/product/presentation/screens/additive_detail_screen.dart';
import '../../features/nutrient_guide/presentation/screens/nutrient_detail_screen.dart';
import '../../features/nutrient_guide/presentation/screens/nutrient_guide_screen.dart';
import '../../features/comparison/presentation/screens/comparison_screen.dart';
import '../../features/shopping/presentation/screens/shopping_list_screen.dart';
import '../../features/trends/presentation/screens/trends_screen.dart';
import '../../features/breathing/presentation/screens/breathing_screen.dart';
import '../../features/breathing/presentation/screens/breathing_session_screen.dart';
import '../../features/water/presentation/screens/water_screen.dart';
import '../../features/weight/presentation/screens/weight_screen.dart';
import '../../features/fasting/presentation/screens/fasting_screen.dart';
import '../../features/ramadan/presentation/screens/ramadan_screen.dart';
import 'root_navigator_key.dart';
import 'route_names.dart';

final _rootNavigatorKey = rootNavigatorKey;
final _shellNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter(WidgetRef ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    // Land on Meals: a local Drift read — instant. The camera (init +
    // permission) starts only when the user taps a scan button.
    initialLocation: '/meals',
    debugLogDiagnostics: kDebugMode,
    onException: (context, state, router) {
      debugPrint('[GoRouter] No route for: ${state.uri}');
      router.go('/meals');
    },
    redirect: (context, state) {
      final path = state.uri.path;

      // Root path has no route — send to meals (initial landing).
      if (path == '/' || path.isEmpty) return '/meals';

      final products = legacyProductsRedirect(path);
      if (products != null) return products;

      // The /reset-password route is allowed regardless of auth state:
      // the deep-link from the password reset email puts Supabase into
      // a `passwordRecovery` session, so the user IS technically signed
      // in, but redirecting them straight to /meals would skip the
      // whole point of the email link. Treat it as a special-case
      // public route.
      final isResetRoute = state.matchedLocation == '/reset-password';
      if (isResetRoute) return null;

      // Routes a signed-out visitor may reach on their own. /onboarding
      // is included: it is the first-launch destination and must not
      // bounce back to /login before the user has seen it. Anything on
      // this list is also reachable *from* onboarding — tapping "I
      // already have an account" must not be undone by a redirect.
      final isPublicRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/forgot-password' ||
          state.matchedLocation == '/onboarding';

      // Supabase başlatılmamışsa login'e yönlendir
      if (!SupabaseConfig.isInitialized) {
        if (!isPublicRoute) return '/login';
        return null;
      }

      final session = Supabase.instance.client.auth.currentSession;
      final isLoggedIn = session != null;
      // Guest mode: user explicitly chose "continue without account".
      // They get the same route access as logged-in users; the only
      // gated screens (premium purchase, community submit) check
      // `isGuestProvider` themselves and show a register prompt.
      final isGuest = ref.read(isGuestProvider);

      if (!isLoggedIn && !isGuest && !isPublicRoute) {
        // First launch shows what the app does before asking for an
        // account. Landing a brand-new install straight on an
        // email/password form is the single largest drop-off point —
        // the visitor has seen nothing yet that would justify signing
        // up. Every later launch goes to /login as before.
        return ref.read(hasSeenOnboardingProvider) ? '/login' : '/onboarding';
      }
      // Only fully-authenticated users get bounced off the signed-out
      // routes. Guests must be allowed to walk into /register so they
      // can upgrade their session — the previous version of this
      // branch trapped guests on /meals when they tapped the "Hesap
      // aç" CTA.
      if (isLoggedIn && isPublicRoute) {
        return '/meals';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: RouteNames.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: RouteNames.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        name: RouteNames.resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShellScreen(child: child),
        routes: [
          GoRoute(
            path: '/products',
            name: RouteNames.products,
            builder: (context, state) {
              final sections = ProductsSection.values.asNameMap();
              final tab = state.uri.queryParameters['tab'];
              return ProductsScreen(
                key: ValueKey(tab),
                initial: sections[tab] ?? ProductsSection.history,
              );
            },
          ),
          GoRoute(
            path: '/meals',
            name: RouteNames.meals,
            builder: (context, state) => const FeedScreen(),
          ),
          GoRoute(
            path: '/my-meals',
            name: RouteNames.myMeals,
            builder: (context, state) => const MealsScreen(),
          ),
          GoRoute(
            path: '/trends',
            name: RouteNames.trends,
            builder: (context, state) => const TrendsScreen(),
          ),
          GoRoute(
            path: '/profile',
            name: RouteNames.profile,
            builder: (context, state) => const ProfileScreen(),
            routes: [
              GoRoute(
                path: 'allergens',
                name: RouteNames.allergenSelection,
                builder: (context, state) => const AllergenSelectionScreen(),
              ),
              GoRoute(
                path: 'diets',
                name: RouteNames.dietFilter,
                builder: (context, state) => const DietFilterScreen(),
              ),
              GoRoute(
                path: 'oils',
                name: RouteNames.oilFilter,
                builder: (context, state) => const OilFilterScreen(),
              ),
              GoRoute(
                path: 'chemicals',
                name: RouteNames.chemicalFilter,
                builder: (context, state) => const ChemicalFilterScreen(),
              ),
              GoRoute(
                path: 'family',
                name: RouteNames.familyProfiles,
                builder: (context, state) => const FamilyProfilesScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/scanner',
        name: RouteNames.scanner,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ScannerPage(),
      ),
      GoRoute(
        path: '/meals/log',
        name: RouteNames.mealLog,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AllMealsScreen(),
      ),
      GoRoute(
        path: '/product/:barcode',
        name: RouteNames.productDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final barcode = state.pathParameters['barcode']!;
          final extra = state.extra;
          return ProductDetailScreen(
            barcode: barcode,
            digitalLink: extra is Gs1DigitalLink ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/product/:barcode/edit',
        name: RouteNames.editProduct,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final barcode = state.pathParameters['barcode']!;
          final extra = state.extra as Map<String, dynamic>?;
          return EditProductScreen(barcode: barcode, productInfo: extra);
        },
      ),
      GoRoute(
        path: '/additive/:eCode',
        name: RouteNames.additiveDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final eCode = state.pathParameters['eCode']!;
          return AdditiveDetailScreen(eCode: eCode);
        },
      ),
      GoRoute(
        path: '/nutrients',
        name: RouteNames.nutrientGuide,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            NutrientGuideScreen(initialTab: state.uri.queryParameters['tab']),
      ),
      GoRoute(
        path: '/nutrient/:id',
        name: RouteNames.nutrientDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            NutrientDetailScreen(nutrientId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/food-result',
        name: RouteNames.foodResult,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final imageBytes = state.extra;
          if (imageBytes is! Uint8List) {
            // Fallback: redirect to scanner if extra is missing or wrong type
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.goNamed(RouteNames.scanner);
            });
            return const SizedBox.shrink();
          }
          return FoodResultScreen(imageBytes: imageBytes);
        },
      ),
      GoRoute(
        path: '/meal-detail',
        name: RouteNames.mealDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final meal = state.extra;
          if (meal is! MealEntryEntity) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.goNamed(RouteNames.meals);
            });
            return const SizedBox.shrink();
          }
          return MealDetailScreen(meal: meal);
        },
      ),
      GoRoute(
        path: '/meals/coach',
        name: RouteNames.dailyCoach,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DailyCoachScreen(),
      ),
      GoRoute(
        path: '/meals/report',
        name: RouteNames.dietReport,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DietReportScreen(),
      ),
      GoRoute(
        path: '/weight',
        name: RouteNames.weight,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WeightScreen(),
      ),
      GoRoute(
        path: '/breathing',
        name: RouteNames.breathing,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BreathingScreen(),
      ),
      GoRoute(
        path: '/breathing/session',
        name: RouteNames.breathingSession,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BreathingSessionScreen(),
      ),
      GoRoute(
        path: '/water',
        name: RouteNames.water,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WaterScreen(),
      ),
      GoRoute(
        path: '/ramadan',
        name: RouteNames.ramadan,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RamadanScreen(),
      ),
      GoRoute(
        path: '/fasting',
        name: RouteNames.fasting,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const FastingScreen(),
      ),
      GoRoute(
        path: '/paywall',
        name: RouteNames.paywall,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PaywallScreen(),
      ),
      GoRoute(
        path: '/subscription',
        name: RouteNames.subscription,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SubscriptionScreen(),
      ),
      // Outside the shell: product and meal results push this screen, and
      // pushing a shell child from there mounts a second, blank shell.
      GoRoute(
        path: '/priorities',
        name: RouteNames.personalPriorities,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PersonalPrioritiesScreen(),
      ),
      GoRoute(
        path: '/shopping',
        name: RouteNames.shoppingList,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ShoppingListScreen(),
      ),
      GoRoute(
        path: '/compare',
        name: RouteNames.compare,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final a = extra?['a'] as String?;
          final b = extra?['b'] as String?;
          if (a == null || b == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.goNamed(RouteNames.meals);
            });
            return const SizedBox.shrink();
          }
          return ComparisonScreen(barcodeA: a, barcodeB: b);
        },
      ),
    ],
  );
}

/// History and favourites used to be tabs of their own; both are sections of
/// the products tab now. Null for every other path.
String? legacyProductsRedirect(String path) => switch (path) {
  '/history' => '/products',
  '/favorites' => '/products?tab=favorites',
  _ => null,
};
