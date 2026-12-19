import 'package:flutter/material.dart';

import '../../features/customer/order/customer_order_form_data.dart';
import '../../features/customer/order/customer_order_form_repository.dart';
import '../../features/customer/order/customer_order_form_screen.dart';
import '../../features/customer/order/customer_order_summary_repository.dart';
import '../../features/customer/order/customer_order_summary_screen.dart';
import '../../features/customer/order/customer_order_timeline_repository.dart';
import '../../features/customer/order/customer_order_timeline_screen.dart';
import '../../features/customer/order/order_form_device_services.dart';
import '../../features/customer/payment/customer_payment_proof_picker.dart';
import '../../features/customer/payment/customer_payment_repository.dart';
import '../../features/customer/payment/customer_payment_screen.dart';
import '../../features/customer/rating/customer_rating_repository.dart';
import '../../features/customer/rating/customer_rating_screen.dart';
import '../../features/customer/home/customer_home_screen.dart';
import '../../features/customer/home/customer_service_detail_screen.dart';
import '../../features/customer/history/customer_order_history_repository.dart';
import '../../features/customer/history/customer_order_history_screen.dart';
import '../../features/customer/repository/customer_home_repository.dart';
import '../../features/customer/repository/customer_service_detail_repository.dart';
import '../../features/auth/screen/login_screen.dart';
import '../../features/auth/screen/lupa_password_screen.dart';
import '../../features/auth/screen/mitra_document_picker.dart';
import '../../features/auth/screen/register_pelanggan_screen.dart';
import '../../features/auth/screen/register_mitra_screen.dart';
import '../../features/auth/screen/splash_screen.dart';
import '../../models/profile.dart';
import '../../models/order.dart';
import '../../models/service.dart';
import '../config/supabase_client.dart';
import '../local_db/draft_dao.dart';
import '../local_db/history_cache_dao.dart';
import '../theme/app_spacing.dart';

class AppRoutes {
  const AppRoutes._();

  static const splash = '/splash';
  static const login = '/login';
  static const registerCustomer = '/register/customer';
  static const registerMitra = '/register/mitra';
  static const mitraResubmitDocuments = '/register/mitra/resubmit';
  static const forgotPassword = '/forgot-password';
  static const customerHome = '/customer/home';
  static const serviceDetail = '/customer/service-detail';
  static const orderForm = '/customer/order-form';
  static const priceSummary = '/customer/price-summary';
  static const orderTimeline = '/customer/order-timeline';
  static const payment = '/customer/payment';
  static const rating = '/customer/rating';
  static const customerHistory = '/customer/history';
  static const mitraDashboard = '/mitra/dashboard';
  static const mitraOrderDetail = '/mitra/order-detail';
  static const mitraWork = '/mitra/work';
  static const additionalCost = '/mitra/additional-cost';
  static const mitraEarnings = '/mitra/earnings';
  static const adminVerifyMitra = '/admin/verify-mitra';
  static const adminManageServices = '/admin/services';
  static const adminMonitoring = '/admin/monitoring';
  static const profileSettings = '/profile';
}

class AppRouter {
  const AppRouter._();

  static final Map<String, WidgetBuilder> routes = {
    // --- Universal (Kara) ---
    AppRoutes.splash: (_) => const SplashScreen(),
    AppRoutes.login: (_) => const LoginScreen(),
    AppRoutes.registerCustomer: (_) => const RegisterPelangganScreen(),
    AppRoutes.registerMitra: (_) =>
        RegisterMitraScreen(documentPicker: ImagePickerMitraDocumentPicker()),
    AppRoutes.mitraResubmitDocuments: (_) => RegisterMitraScreen(
      isDocumentResubmission: true,
      documentPicker: ImagePickerMitraDocumentPicker(),
    ),
    AppRoutes.forgotPassword: (_) => const LupaPasswordScreen(),

    AppRoutes.profileSettings: (_) => const AppRoutePlaceholder(
      screenNumber: 22,
      title: 'Profil dan Pengaturan',
    ),

    // --- Pelanggan (Syaeful) ---
    AppRoutes.customerHome: (_) => CustomerHomeScreen(
      dataSource: CustomerHomeRepository(AppSupabase.client),
    ),
    AppRoutes.serviceDetail: (context) {
      final service = ModalRoute.of(context)?.settings.arguments;
      if (service is! Service) {
        return const AppRoutePlaceholder(
          screenNumber: 7,
          title: 'Detail Layanan',
          description:
              'Data layanan tidak tersedia. Kembali ke beranda dan pilih '
              'layanan kembali.',
        );
      }

      return CustomerServiceDetailScreen(
        service: service,
        dataSource: CustomerServiceDetailRepository(AppSupabase.client),
      );
    },
    AppRoutes.orderForm: (context) {
      final service = ModalRoute.of(context)?.settings.arguments;
      if (service is! Service) {
        return const AppRoutePlaceholder(
          screenNumber: 8,
          title: 'Form Order, Pin GPS, dan Foto',
          description:
              'Data layanan tidak tersedia. Kembali ke beranda dan pilih '
              'layanan kembali.',
        );
      }

      return CustomerOrderFormScreen(
        service: service,
        dataSource: CustomerOrderFormRepository(AppSupabase.client, DraftDao()),
        connectivitySource: ConnectivityPlusStatusSource(),
        locationSource: GeolocatorCurrentLocationSource(),
        photoSource: CameraOrderLocationPhotoSource(),
      );
    },
    AppRoutes.priceSummary: (context) {
      final submission = ModalRoute.of(context)?.settings.arguments;
      if (submission is! OrderFormSubmission) {
        return const AppRoutePlaceholder(
          screenNumber: 9,
          title: 'Ringkasan Estimasi Harga',
          description:
              'Data pesanan tidak tersedia. Kembali ke form dan lengkapi '
              'pesanan terlebih dahulu.',
        );
      }

      return CustomerOrderSummaryScreen(
        submission: submission,
        dataSource: CustomerOrderSummaryRepository(
          AppSupabase.client,
          DraftDao(),
        ),
      );
    },
    AppRoutes.orderTimeline: (context) {
      final order = ModalRoute.of(context)?.settings.arguments;
      if (order is! Order) {
        return const AppRoutePlaceholder(
          screenNumber: 10,
          title: 'Timeline Status Order',
          description:
              'Data pesanan tidak tersedia. Kembali ke beranda dan pilih '
              'pesanan kembali.',
        );
      }

      return CustomerOrderTimelineScreen(
        order: order,
        dataSource: CustomerOrderTimelineRepository(AppSupabase.client),
      );
    },
    AppRoutes.payment: (context) {
      final order = ModalRoute.of(context)?.settings.arguments;
      if (order is! Order) {
        return const AppRoutePlaceholder(
          screenNumber: 11,
          title: 'Pembayaran dan Bukti',
          description:
              'Data pesanan tidak tersedia. Kembali ke timeline dan pilih '
              'pesanan kembali.',
        );
      }

      return CustomerPaymentScreen(
        order: order,
        dataSource: CustomerPaymentRepository(AppSupabase.client),
        proofPicker: ImagePickerCustomerPaymentProofPicker(),
      );
    },
    AppRoutes.rating: (context) {
      final order = ModalRoute.of(context)?.settings.arguments;
      if (order is! Order) {
        return const AppRoutePlaceholder(
          screenNumber: 12,
          title: 'Rating dan Ulasan',
          description:
              'Data pesanan tidak tersedia. Kembali ke timeline dan pilih '
              'pesanan selesai.',
        );
      }

      return CustomerRatingScreen(
        order: order,
        dataSource: CustomerRatingRepository(AppSupabase.client),
      );
    },
    AppRoutes.customerHistory: (_) {
      final connectivity = ConnectivityPlusStatusSource();
      return CustomerOrderHistoryScreen(
        dataSource: CustomerOrderHistoryRepository(
          AppSupabase.client,
          HistoryCacheDao(),
          currentConnectivityStatus: connectivity.currentStatus,
          connectivityChanges: connectivity.statusChanges,
        ),
      );
    },

    // --- Mitra & Admin (Rona) ---
    AppRoutes.mitraDashboard: (_) => const AppRoutePlaceholder(
      screenNumber: 14,
      title: 'Dashboard Mitra',
      description: 'Status verifikasi mitra akan ditampilkan di halaman ini.',
    ),
    AppRoutes.mitraOrderDetail: (_) => const AppRoutePlaceholder(
      screenNumber: 15,
      title: 'Detail Order Mitra',
    ),
    AppRoutes.mitraWork: (_) =>
        const AppRoutePlaceholder(screenNumber: 16, title: 'Halaman Kerja'),
    AppRoutes.additionalCost: (_) => const AppRoutePlaceholder(
      screenNumber: 17,
      title: 'Ajukan Biaya Tambahan',
    ),
    AppRoutes.mitraEarnings: (_) => const AppRoutePlaceholder(
      screenNumber: 18,
      title: 'Pendapatan, Rating, dan Riwayat Mitra',
    ),
    AppRoutes.adminVerifyMitra: (_) => const AppRoutePlaceholder(
      screenNumber: 19,
      title: 'Admin: Verifikasi Mitra',
    ),
    AppRoutes.adminManageServices: (_) => const AppRoutePlaceholder(
      screenNumber: 20,
      title: 'Admin: Kelola Layanan dan Tarif',
    ),
    AppRoutes.adminMonitoring: (_) => const AppRoutePlaceholder(
      screenNumber: 21,
      title: 'Admin: Monitoring dan Komplain',
    ),
  };

  static String homeRouteForProfile(Profile? profile) {
    if (profile == null) {
      return AppRoutes.login;
    }

    return switch (profile.role) {
      ProfileRole.pelanggan => AppRoutes.customerHome,
      ProfileRole.mitra => AppRoutes.mitraDashboard,
      ProfileRole.admin => AppRoutes.adminVerifyMitra,
    };
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const AppRoutePlaceholder(
        screenNumber: 2,
        title: 'Login',
        description: 'Halaman yang diminta tidak tersedia.',
      ),
    );
  }
}

class AppRoutePlaceholder extends StatelessWidget {
  const AppRoutePlaceholder({
    super.key,
    required this.screenNumber,
    required this.title,
    this.description = 'Tampilan fitur akan dibuat pada task screen terkait.',
  });

  final int screenNumber;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Screen $screenNumber',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(description, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
