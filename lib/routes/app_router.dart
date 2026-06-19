import 'package:go_router/go_router.dart';
import '../data/models/expense_model.dart';
import '../presentation/screens/add_expense/add_expense_screen.dart';
import '../presentation/screens/ai_insights/ai_insights_screen.dart';
import '../presentation/screens/auth/login_screen.dart';
import '../presentation/screens/budget_detail/budget_detail_screen.dart';
import '../presentation/screens/home/home_screen.dart';
import '../presentation/screens/main/main_screen.dart';
import '../presentation/screens/receipt_scanner/receipt_scanner_screen.dart';
import '../presentation/screens/settings/manage_categories_screen.dart';
import '../presentation/screens/settings/settings_screen.dart';
import '../presentation/screens/splash/splash_screen.dart';
import '../presentation/screens/statistics/statistics_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  debugLogDiagnostics: false,
  routes: [
    GoRoute(
      path: '/',
      builder: (_, s) => const SplashScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, s, shell) => MainScreen(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (ctx, s) => const HomeScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/statistics', builder: (ctx, s) => const StatisticsScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/ai', builder: (ctx, s) => const AIInsightsScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/settings', builder: (ctx, s) => const SettingsScreen())],
        ),
      ],
    ),
    GoRoute(
      path: '/add-expense',
      builder: (_, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return AddExpenseScreen(initialData: extra);
      },
    ),
    GoRoute(
      path: '/edit-expense/:id',
      builder: (_, state) {
        final expense = state.extra as ExpenseModel;
        return AddExpenseScreen(expense: expense);
      },
    ),
    GoRoute(
      path: '/receipt-scanner',
      builder: (ctx, s) => const ReceiptScannerScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (ctx, s) => const LoginScreen(),
    ),
    GoRoute(
      path: '/manage-categories',
      builder: (ctx, s) => const ManageCategoriesScreen(),
    ),
    GoRoute(
      path: '/budget-detail',
      builder: (ctx, s) => const BudgetDetailScreen(),
    ),
  ],
);
