import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/destination_controller.dart';
import 'package:viet_du_ky/providers/favorite_controller.dart';
import 'package:viet_du_ky/providers/home_controller.dart';
import 'package:viet_du_ky/providers/notification_controller.dart';
import 'package:viet_du_ky/providers/payment_controller.dart';
import 'package:viet_du_ky/providers/profile_controller.dart';
import 'package:viet_du_ky/providers/review_controller.dart';
import 'package:viet_du_ky/providers/search_controller.dart';
import 'package:viet_du_ky/providers/wallet_controller.dart';
import 'package:viet_du_ky/firebase_options.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/screens/admin/add_destination_view.dart';
import 'package:viet_du_ky/screens/admin/admin_dashboard_view.dart';
import 'package:viet_du_ky/screens/admin/booking_management_view.dart';
import 'package:viet_du_ky/screens/admin/system_management_view.dart';
import 'package:viet_du_ky/screens/admin/tour_management_view.dart';
import 'package:viet_du_ky/screens/admin/voucher_management_view.dart';
import 'package:viet_du_ky/screens/admin/metadata_management_view.dart';
import 'package:viet_du_ky/screens/auth/login_view.dart';
import 'package:viet_du_ky/screens/auth/register_view.dart';
import 'package:viet_du_ky/screens/booking/booking_detail_view.dart';
import 'package:viet_du_ky/screens/booking/booking_payment_simulation_view.dart';
import 'package:viet_du_ky/screens/booking/checkout_view.dart';
import 'package:viet_du_ky/screens/destination/destination_detail_view.dart';
import 'package:viet_du_ky/screens/destination/destination_review_view.dart';
import 'package:viet_du_ky/screens/destination/search_view.dart';
import 'package:viet_du_ky/screens/home/home_view.dart';
import 'package:viet_du_ky/screens/user/my_tours_view.dart';
import 'package:viet_du_ky/screens/user/notification_view.dart';
import 'package:viet_du_ky/screens/user/profile_view.dart';
import 'package:viet_du_ky/screens/user/write_review_view.dart';
import 'package:viet_du_ky/screens/wallet/wallet_history_view.dart';
import 'package:viet_du_ky/screens/wallet/wallet_payment_simulation_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  const enableAppCheck = bool.fromEnvironment('ENABLE_APP_CHECK');
  const appCheckDebugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');
  if (enableAppCheck || appCheckDebugToken.isNotEmpty) {
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? AndroidDebugProvider(
                debugToken:
                    appCheckDebugToken.isEmpty ? null : appCheckDebugToken,
              )
            : const AndroidPlayIntegrityProvider(),
        providerWeb: kDebugMode
            ? WebDebugProvider(
                debugToken:
                    appCheckDebugToken.isEmpty ? null : appCheckDebugToken,
              )
            : null,
      );
      if (kDebugMode) {
        FirebaseAppCheck.instance.getToken().catchError((Object error) {
          debugPrint(
            'App Check debug token chưa được đăng ký trên Firebase Console: $error',
          );
          return null;
        });
      }
    } catch (error) {
      debugPrint('Không thể kích hoạt Firebase App Check: $error');
    }
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.surfaceContainerLowest,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Khôi phục phiên đăng nhập nếu người dùng đã chọn "Lưu phiên"
  final restored = await AuthController.instance.tryRestoreSession();
  String initialRoute = AppRoutes.login;

  if (restored && AuthController.instance.currentUser != null) {
    if (AuthController.instance.isAdmin) {
      await AdminController.instance.loadAdminData();
      initialRoute = AppRoutes.adminDashboard;
    } else {
      await Future.wait([
        HomeController.instance.loadHomeData(),
        FavoriteController.instance.loadFavorites(),
        BookingController.instance.loadMyOrders(),
        NotificationController.instance.loadNotifications(),
        ProfileController.instance.loadProfileStats(),
        WalletController.instance.watchWalletData(),
      ]);
      initialRoute = AppRoutes.home;
    }
  }

  runApp(VietDuKyApp(initialRoute: initialRoute));
}

class VietDuKyApp extends StatelessWidget {
  final String initialRoute;

  const VietDuKyApp({
    super.key,
    required this.initialRoute,
  });

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.surface,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onTertiary,
        tertiaryContainer: AppColors.tertiaryContainer,
        onTertiaryContainer: AppColors.onTertiaryContainer,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
        error: AppColors.error,
        onError: AppColors.onError,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
      ),
      textTheme: GoogleFonts.beVietnamProTextTheme(),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AdminController>.value(
          value: AdminController.instance,
        ),
        ChangeNotifierProvider<AuthController>.value(
          value: AuthController.instance,
        ),
        ChangeNotifierProvider<BookingController>.value(
          value: BookingController.instance,
        ),
        ChangeNotifierProvider<DestinationController>.value(
          value: DestinationController.instance,
        ),
        ChangeNotifierProvider<FavoriteController>.value(
          value: FavoriteController.instance,
        ),
        ChangeNotifierProvider<HomeController>.value(
          value: HomeController.instance,
        ),
        ChangeNotifierProvider<NotificationController>.value(
          value: NotificationController.instance,
        ),
        ChangeNotifierProvider<PaymentController>.value(
          value: PaymentController.instance,
        ),
        ChangeNotifierProvider<ProfileController>.value(
          value: ProfileController.instance,
        ),
        ChangeNotifierProvider<ReviewController>.value(
          value: ReviewController.instance,
        ),
        ChangeNotifierProvider<SearchDestinationController>.value(
          value: SearchDestinationController.instance,
        ),
        ChangeNotifierProvider<WalletController>.value(
          value: WalletController.instance,
        ),
      ],
      child: MaterialApp(
        title: 'Việt Du Ký',
        debugShowCheckedModeBanner: false,
        theme: baseTheme,
        initialRoute: initialRoute,
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final isAdmin = AuthController.instance.isAdmin;

    switch (settings.name) {
      // --- NHÓM AUTH (UI1, UI2) ---
      case AppRoutes.login:
        return _buildPageRoute(const LoginView(), settings);
      case AppRoutes.register:
        return _buildPageRoute(const RegisterView(), settings);

      // --- NHÓM TRAVELER (UI3 -> UI10, UI15, UI16) ---
      case AppRoutes.home:
        return _buildPageRoute(const HomeView(), settings);
      case AppRoutes.destinationDetail:
        final destId = settings.arguments as int?;
        return _buildPageRoute(
          DestinationDetailView(destinationId: destId),
          settings,
        );
      case AppRoutes.destinationReview:
        final destId = settings.arguments as int?;
        return _buildPageRoute(
          DestinationReviewView(destinationId: destId),
          settings,
        );
      case AppRoutes.search:
        return _buildPageRoute(const SearchView(), settings);
      case AppRoutes.profile:
        return _buildPageRoute(const ProfileView(), settings);
      case AppRoutes.myTours:
        return _buildPageRoute(
          MyToursView(
            initialHistory: settings.arguments == 'history',
            initialSaved: settings.arguments == 'saved',
          ),
          settings,
        );
      case AppRoutes.bookingDetail:
        return _buildPageRoute(const BookingDetailView(), settings);
      case AppRoutes.checkout:
        return _buildPageRoute(const CheckoutView(), settings);
      case AppRoutes.bookingPaymentSimulation:
        final args = settings.arguments;
        return _buildPageRoute(
          args is BookingPaymentSimulationArgs
              ? BookingPaymentSimulationView(args: args)
              : const CheckoutView(),
          settings,
        );
      case AppRoutes.notifications:
        return _buildPageRoute(const NotificationView(), settings);
      case AppRoutes.walletHistory:
        return _buildPageRoute(const WalletHistoryView(), settings);
      case AppRoutes.walletPaymentSimulation:
        final tx = settings.arguments;
        return _buildPageRoute(
          tx is WalletTransactionModel
              ? WalletPaymentSimulationView(transaction: tx)
              : const WalletHistoryView(),
          settings,
        );
      case AppRoutes.writeReview:
        final order = settings.arguments;
        return _buildPageRoute(
          order is OrderModel && order.orderId != null
              ? WriteReviewView(order: order)
              : const MyToursView(initialHistory: true),
          settings,
        );

      // --- NHÓM ADMIN (UI11 -> UI14, UI17) CÓ KIỂM TRA PHÂN QUYỀN ---
      case AppRoutes.adminDashboard:
        if (!isAdmin) return _buildPageRoute(const LoginView(), settings);
        return _buildPageRoute(const AdminDashboardView(), settings);
      case AppRoutes.tourManagement:
        if (!isAdmin) return _buildPageRoute(const LoginView(), settings);
        return _buildPageRoute(const TourManagementView(), settings);
      case AppRoutes.bookingManagement:
        if (!isAdmin) return _buildPageRoute(const LoginView(), settings);
        return _buildPageRoute(const BookingManagementView(), settings);
      case AppRoutes.systemManagement:
        if (!isAdmin) return _buildPageRoute(const LoginView(), settings);
        return _buildPageRoute(const SystemManagementView(), settings);
      case AppRoutes.addDestination:
        if (!isAdmin) return _buildPageRoute(const LoginView(), settings);
        return _buildPageRoute(const AddDestinationView(), settings);
      case AppRoutes.voucherManagement:
        if (!isAdmin) return _buildPageRoute(const LoginView(), settings);
        return _buildPageRoute(const VoucherManagementView(), settings);
      case AppRoutes.metadataManagement:
        if (!isAdmin) return _buildPageRoute(const LoginView(), settings);
        return _buildPageRoute(const MetadataManagementView(), settings);

      default:
        return _buildPageRoute(const LoginView(), settings);
    }
  }

  MaterialPageRoute<dynamic> _buildPageRoute(
    Widget page,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(
      builder: (_) => page,
      settings: settings,
    );
  }
}
