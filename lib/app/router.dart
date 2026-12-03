import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/notifications/notification_service.dart';
import '../domain/entities/bp_reading.dart';
import '../domain/entities/weight_reading.dart';
import '../features/weight/pages/weight_entry_page.dart';

import '../features/auth/pages/login_page.dart';
import '../features/blood_pressure/pages/bp_entry_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/profile/pages/my_profile_page.dart';
import '../features/profile/pages/profile_form_page.dart';
import '../features/records/records_page.dart';
import '../features/settings/settings_page.dart';
import '../features/trends/trends_page.dart';

/// 五個主分頁的殼層，使用 IndexedStack 保留各頁狀態（S-01 底部導覽）。
class HomeShell extends StatelessWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const List<_Destination> _destinations = <_Destination>[
    _Destination('首頁', Icons.home_outlined, Icons.home),
    _Destination('紀錄', Icons.list_alt_outlined, Icons.list_alt),
    _Destination('分析', Icons.show_chart_outlined, Icons.show_chart),
    _Destination('我的', Icons.person_outline, Icons.person),
    _Destination('設定', Icons.settings_outlined, Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

GoRouter createRouter() => GoRouter(
  initialLocation: NotificationService.instance.initialRoute ?? '/',
  routes: <RouteBase>[
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          HomeShell(navigationShell: navigationShell),
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(path: '/', builder: (context, state) => const DashboardPage()),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/records',
              builder: (context, state) => const RecordsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/trends',
              builder: (context, state) => const TrendsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/me',
              builder: (context, state) => const MyProfilePage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsPage(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/weight/new',
      builder: (context, state) =>
          WeightEntryPage(existing: state.extra as WeightReading?),
    ),
    GoRoute(
      path: '/bp/new',
      builder: (context, state) =>
          BpEntryPage(existing: state.extra as BpReading?),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileFormPage(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginPage(),
    ),
  ],
);

/// 每次啟動建立新的 router；測試也能拿到乾淨狀態。
final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  final router = createRouter();
  ref.onDispose(router.dispose);
  return router;
});
