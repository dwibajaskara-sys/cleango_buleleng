import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';

class CustomerBottomNavigation extends StatelessWidget {
  const CustomerBottomNavigation({super.key, required this.currentRoute});

  final String currentRoute;

  @override
  Widget build(BuildContext context) {
    final selectedIndex = switch (currentRoute) {
      AppRoutes.customerHome => 0,
      AppRoutes.customerHistory => 1,
      _ => 2,
    };

    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: (index) {
        final route = switch (index) {
          0 => AppRoutes.customerHome,
          1 => AppRoutes.customerHistory,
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
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Beranda',
        ),
        BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profil',
        ),
      ],
    );
  }
}
