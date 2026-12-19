import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';

class MitraBottomNavigation extends StatelessWidget {
  const MitraBottomNavigation({super.key, required this.currentRoute});

  final String currentRoute;

  @override
  Widget build(BuildContext context) {
    final selectedIndex = switch (currentRoute) {
      AppRoutes.mitraDashboard => 0,
      AppRoutes.mitraEarnings => 1,
      _ => 2,
    };

    return BottomNavigationBar(
      currentIndex: selectedIndex,
      type: BottomNavigationBarType.fixed,
      onTap: (index) {
        final route = switch (index) {
          0 => AppRoutes.mitraDashboard,
          1 => AppRoutes.mitraEarnings,
          _ => AppRoutes.profileSettings,
        };
        if (route != currentRoute) {
          if (route == AppRoutes.profileSettings) {
            Navigator.of(context).pushNamed(route);
          } else {
            Navigator.of(context).pushReplacementNamed(route);
          }
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          activeIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.account_balance_wallet_outlined),
          activeIcon: Icon(Icons.account_balance_wallet),
          label: 'Pendapatan',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profil',
        ),
      ],
    );
  }
}
