import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';

class AdminNavigationDrawer extends StatelessWidget {
  const AdminNavigationDrawer({super.key, required this.currentRoute});

  final String currentRoute;

  @override
  Widget build(BuildContext context) {
    final destinations = [
      (
        route: AppRoutes.adminVerifyMitra,
        label: 'Verifikasi Mitra',
        icon: Icons.verified_user_outlined,
      ),
      (
        route: AppRoutes.adminManageServices,
        label: 'Kelola Layanan',
        icon: Icons.cleaning_services_outlined,
      ),
      (
        route: AppRoutes.adminMonitoring,
        label: 'Transaksi & Komplain',
        icon: Icons.receipt_long_outlined,
      ),
      (
        route: AppRoutes.profileSettings,
        label: 'Profil & Pengaturan',
        icon: Icons.person_outline,
      ),
    ];

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                'CleanGo Buleleng',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final destination in destinations)
              ListTile(
                leading: Icon(destination.icon),
                title: Text(destination.label),
                selected: currentRoute == destination.route,
                onTap: () {
                  if (currentRoute != destination.route) {
                    if (destination.route == AppRoutes.profileSettings) {
                      Navigator.of(context).pushNamed(destination.route);
                    } else {
                      Navigator.of(context)
                          .pushReplacementNamed(destination.route);
                    }
                  } else {
                    Navigator.of(context).pop();
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
