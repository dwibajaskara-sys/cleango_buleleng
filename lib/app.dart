import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_client.dart';
import 'core/notif/notification_service.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'features/mitra/order/mitra_location_service.dart';
import 'features/mitra/provider/mitra_dashboard_provider.dart';
import 'features/mitra/provider/mitra_order_detail_provider.dart';
import 'features/mitra/provider/mitra_work_provider.dart';
import 'features/mitra/repository/mitra_dashboard_repository.dart';
import 'features/mitra/repository/mitra_order_repository.dart';
import 'features/mitra/repository/mitra_work_repository.dart';
import 'features/mitra/work/mitra_work_photo_picker.dart';
import 'features/mitra/provider/mitra_additional_cost_provider.dart';
import 'features/mitra/repository/mitra_additional_cost_repository.dart';
import 'features/admin/provider/admin_verify_mitra_provider.dart';
import 'features/admin/repository/admin_verify_mitra_repository.dart';
import 'features/admin/provider/admin_manage_services_provider.dart';
import 'features/admin/repository/admin_manage_services_repository.dart';
import 'features/admin/provider/admin_monitoring_provider.dart';
import 'features/admin/repository/admin_monitoring_repository.dart';
import 'features/mitra/provider/mitra_earnings_provider.dart';
import 'features/mitra/repository/mitra_earnings_repository.dart';
import 'features/auth/provider/auth_provider.dart';
import 'features/auth/provider/profile_provider.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/auth/repository/profile_repository.dart';
import 'features/customer/provider/customer_home_provider.dart';
import 'features/customer/provider/customer_order_form_provider.dart';
import 'features/customer/provider/customer_order_history_provider.dart';
import 'features/customer/provider/customer_order_summary_provider.dart';
import 'features/customer/provider/customer_order_timeline_provider.dart';
import 'features/customer/provider/customer_payment_provider.dart';
import 'features/customer/provider/customer_rating_provider.dart';
import 'features/customer/provider/customer_service_detail_provider.dart';
import 'features/customer/repository/customer_home_repository.dart';
import 'features/customer/order/customer_order_form_repository.dart';
import 'features/customer/order/customer_order_summary_repository.dart';
import 'features/customer/order/customer_order_timeline_repository.dart';
import 'features/customer/order/order_form_device_services.dart';
import 'features/customer/payment/customer_payment_proof_picker.dart';
import 'features/customer/payment/customer_payment_repository.dart';
import 'features/customer/rating/customer_rating_repository.dart';
import 'features/customer/history/customer_order_history_repository.dart';
import 'features/customer/repository/customer_service_detail_repository.dart';
import 'core/local_db/draft_dao.dart';
import 'core/local_db/history_cache_dao.dart';

class CleanGoApp extends StatelessWidget {
  const CleanGoApp({super.key, this.showSupabaseConfigWarning = false});

  final bool showSupabaseConfigWarning;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // --- Universal (Kara) ---
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(AuthRepository()),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(ProfileRepository()),
        ),
        // --- Pelanggan (Syaeful) ---
        ChangeNotifierProvider<CustomerHomeProvider>(
          create: (_) => CustomerHomeProvider(
            CustomerHomeRepository(AppSupabase.client),
            requestNotificationPermission:
                NotificationService.instance.requestPermission,
            showNotification: NotificationService.instance.show,
          ),
        ),
        ChangeNotifierProvider<CustomerServiceDetailProvider>(
          create: (_) => CustomerServiceDetailProvider(
            CustomerServiceDetailRepository(AppSupabase.client),
          ),
        ),
        ChangeNotifierProvider<CustomerOrderFormProvider>(
          create: (_) => CustomerOrderFormProvider(
            dataSource: CustomerOrderFormRepository(
              AppSupabase.client,
              DraftDao(),
            ),
            connectivitySource: ConnectivityPlusStatusSource(),
            locationSource: GeolocatorCurrentLocationSource(),
            photoSource: CameraOrderLocationPhotoSource(),
          ),
        ),
        ChangeNotifierProvider<CustomerOrderSummaryProvider>(
          create: (_) => CustomerOrderSummaryProvider(
            CustomerOrderSummaryRepository(AppSupabase.client, DraftDao()),
          ),
        ),
        ChangeNotifierProvider<CustomerOrderTimelineProvider>(
          create: (_) => CustomerOrderTimelineProvider(
            CustomerOrderTimelineRepository(AppSupabase.client),
          ),
        ),
        ChangeNotifierProvider<CustomerPaymentProvider>(
          create: (_) {
            final repository = CustomerPaymentRepository(AppSupabase.client);
            return CustomerPaymentProvider(
              dataSource: repository,
              confirmationDataSource: repository,
              proofPicker: ImagePickerCustomerPaymentProofPicker(),
            );
          },
        ),
        ChangeNotifierProvider<CustomerRatingProvider>(
          create: (_) => CustomerRatingProvider(
            CustomerRatingRepository(AppSupabase.client),
          ),
        ),
        ChangeNotifierProvider<CustomerOrderHistoryProvider>(
          create: (_) {
            final connectivity = ConnectivityPlusStatusSource();
            return CustomerOrderHistoryProvider(
              CustomerOrderHistoryRepository(
                AppSupabase.client,
                HistoryCacheDao(),
                currentConnectivityStatus: connectivity.currentStatus,
                connectivityChanges: connectivity.statusChanges,
              ),
            );
          },
        ),
        // --- Mitra & Admin (Rona) ---
        ChangeNotifierProvider<MitraDashboardProvider>(
          create: (_) => MitraDashboardProvider(
            repository: MitraDashboardRepository(AppSupabase.client),
            notificationService: NotificationService.instance,
          ),
        ),
        ChangeNotifierProvider<MitraOrderDetailProvider>(
          create: (_) => MitraOrderDetailProvider(
            repository: MitraOrderRepository(AppSupabase.client),
            locationService: const MitraLocationService(),
          ),
        ),
        ChangeNotifierProvider<MitraWorkProvider>(
          create: (_) => MitraWorkProvider(
            repository: MitraWorkRepository(AppSupabase.client),
            photoPicker: MitraWorkPhotoPicker(),
          ),
        ),
        ChangeNotifierProvider<MitraAdditionalCostProvider>(
          create: (_) => MitraAdditionalCostProvider(
            repository: MitraAdditionalCostRepository(AppSupabase.client),
          ),
        ),
        ChangeNotifierProvider<AdminVerifyMitraProvider>(
          create: (_) => AdminVerifyMitraProvider(
            repository: AdminVerifyMitraRepository(AppSupabase.client),
          ),
        ),
        ChangeNotifierProvider<AdminManageServicesProvider>(
          create: (_) => AdminManageServicesProvider(
            repository: AdminManageServicesRepository(AppSupabase.client),
          ),
        ),
        ChangeNotifierProvider<AdminMonitoringProvider>(
          create: (_) => AdminMonitoringProvider(
            repository: AdminMonitoringRepository(AppSupabase.client),
          ),
        ),
        ChangeNotifierProvider<MitraEarningsProvider>(
          create: (_) => MitraEarningsProvider(
            repository: MitraEarningsRepository(AppSupabase.client),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'CleanGo Buleleng',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (_, child) {
          final app = child ?? const SizedBox.shrink();
          if (!showSupabaseConfigWarning) {
            return app;
          }

          return Column(
            children: [
              Material(
                color: AppColors.error,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.background,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Supabase belum dikonfigurasi. Tambahkan '
                            'SUPABASE_URL dan SUPABASE_ANON_KEY di '
                            'dart_defines.json, lalu jalankan dengan '
                            '--dart-define-from-file=dart_defines.json.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.background,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: app,
                ),
              ),
            ],
          );
        },
        initialRoute: AppRoutes.splash,
        routes: AppRouter.routes,
        onUnknownRoute: AppRouter.onUnknownRoute,
      ),
    );
  }
}
