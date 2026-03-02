import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../domain/providers/auth_provider.dart';
import '../pages/login_page.dart';
import '../pages/dashboard_page.dart';
import '../pages/properties_page.dart';
import '../pages/leads_page.dart';
import '../pages/analytics_page.dart';
import '../pages/agents_page.dart';
import '../pages/settings_page.dart';
import '../pages/matching_page.dart';
import '../pages/deals_page.dart';
import '../widgets/app_layout.dart';

// Key for root navigator
final rootNavigatorKey = GlobalKey<NavigatorState>();
final shellNavigatorKey = GlobalKey<NavigatorState>();

class AppRouter {
  static GoRouter router(BuildContext context) {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/dashboard',
      redirect: (context, state) {
        final authProvider = context.read<AuthProvider>();
        final isLoggedIn = authProvider.isAuthenticated;
        final isLoggingIn = state.uri.toString() == '/auth/login';

        if (authProvider.isLoading) return null; // Wait for init

        if (!isLoggedIn && !isLoggingIn) return '/auth/login';
        if (isLoggedIn && isLoggingIn) return '/dashboard';

        return null;
      },
      routes: [
        GoRoute(
          path: '/auth/login',
          builder: (context, state) => const LoginPage(),
        ),
        ShellRoute(
          navigatorKey: shellNavigatorKey,
          builder: (context, state, child) {
            return AppLayout(title: _getTitle(state.uri.toString()), child: child);
          },
          routes: [
            GoRoute(
              path: '/dashboard',
              builder: (context, state) => const DashboardPage(),
            ),
            GoRoute(
              path: '/properties',
              builder: (context, state) => const PropertiesPage(),
            ),
            GoRoute(
              path: '/leads',
              builder: (context, state) => const LeadsPage(),
            ),
            GoRoute(
              path: '/matching',
              builder: (context, state) => const MatchingPage(),
            ),
            GoRoute(
              path: '/analytics',
              builder: (context, state) => const AnalyticsPage(),
            ),
            GoRoute(
              path: '/agents',
              builder: (context, state) => const AgentsPage(),
            ),
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsPage(),
            ),
            GoRoute(
              path: '/deals',
              builder: (context, state) => const DealsPage(),
            ),
          ],
        ),
      ],
    );
  }

  static String _getTitle(String path) {
    if (path.startsWith('/dashboard')) return 'Dashboard';
    if (path.startsWith('/properties')) return 'Properties';
    if (path.startsWith('/leads')) return 'Leads';
    if (path.startsWith('/matching')) return 'Matching';
    if (path.startsWith('/analytics')) return 'Analytics';
    if (path.startsWith('/agents')) return 'Agents';
    if (path.startsWith('/settings')) return 'Settings';
    if (path.startsWith('/deals')) return 'Deals Closed';
    return '';
  }
}
