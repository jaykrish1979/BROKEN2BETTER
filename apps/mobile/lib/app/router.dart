import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/controller.dart';
import '../data/models.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/budgets/budgets_screen.dart';
import '../features/expenses/add_expense_screen.dart';
import '../features/expenses/expense_details_screen.dart';
import '../features/expenses/expense_list_screen.dart';
import '../features/home/dashboard_screen.dart';
import '../features/home/home_shell.dart';
import '../features/home/more_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/receipts/presentation/receipts_inbox_screen.dart';
import '../features/recurring/recurring_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/receipts/data/mlkit_ocr_engine.dart';
import '../features/receipts/data/receipt_parser.dart';
import '../features/receipts/presentation/receipt_capture_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settlements/settlements_screen.dart';
import '../features/trips/trip_details_screen.dart';
import '../features/trips/trips_screen.dart';

GoRouter createRouter(JaspController controller) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: controller,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final loggingIn = loc == '/login' || loc == '/register' || loc == '/forgot-password';
      final splash = loc == '/splash';
      if (controller.booting || controller.awaitingBiometric) {
        return splash ? null : '/splash';
      }
      if (!controller.isLoggedIn) {
        return loggingIn ? null : '/login';
      }
      if (loggingIn || splash) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (context, state) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home/expenses',
              builder: (context, state) => const ExpenseListScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home/shared',
              builder: (context, state) => const ExpenseListScreen(sharedOnly: true),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/home/trips', builder: (context, state) => const TripsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/home/more', builder: (context, state) => const MoreScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/expenses/add',
        builder: (context, state) {
          final extra = state.extra is Map ? Map<String, dynamic>.from(state.extra as Map) : const <String, dynamic>{};
          return AddExpenseScreen(
            expenseId: extra['expenseId'] as String?,
            initialKind: extra['kind'] == 'shared' ? ExpenseKind.shared : null,
            initialTripId: extra['tripId'] as String?,
            openScanner: extra['scan'] == true,
            isMileage: extra['mileage'] == true,
            receiptId: extra['receiptId'] as String?,
            initialMerchant: extra['merchant'] as String?,
            initialAmountPaise: extra['amountPaise'] as int?,
          );
        },
      ),
      GoRoute(
        path: '/expenses/:id',
        builder: (context, state) => ExpenseDetailsScreen(expenseId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/trips/:id',
        builder: (context, state) => TripDetailsScreen(tripId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/settlements', builder: (context, state) => const SettlementsScreen()),
      GoRoute(path: '/budgets', builder: (context, state) => const BudgetsScreen()),
      GoRoute(path: '/analytics', builder: (context, state) => const AnalyticsScreen()),
      GoRoute(path: '/reports', builder: (context, state) => const ReportsScreen()),
      GoRoute(path: '/receipts', builder: (context, state) => const ReceiptsInboxScreen()),
      GoRoute(path: '/recurring', builder: (context, state) => const RecurringScreen()),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
      GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(
        path: '/receipts/scan',
        builder: (context, state) {
          final app = context.read<JaspController>();
          return ReceiptCaptureScreen(
            ocrEngine: MlKitOcrEngine(),
            parser: ReceiptParser(),
            api: app.attachments,
            returnPrefill: true,
          );
        },
      ),
    ],
  );
}
