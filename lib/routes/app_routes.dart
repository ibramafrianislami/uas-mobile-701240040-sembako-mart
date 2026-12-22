import 'package:flutter/material.dart';

import '../screens/splash/splash_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/login_screen.dart';

import '../screens/products/product_list_screen.dart';
import '../screens/products/product_detail_screen.dart';

import '../screens/checkout/checkout_screen.dart';

import '../screens/orders/order_history_screen.dart';
import '../screens/orders/order_detail_screen.dart';

import '../screens/profile/address_list_screen.dart';

import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_product_list_screen.dart';
import '../screens/admin/admin_category_list_screen.dart';
import '../screens/admin/admin_order_list_screen.dart';
import '../screens/admin/admin_order_detail_screen.dart';
import '../screens/admin/admin_user_list_screen.dart';
import '../screens/admin/admin_sales_report_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String home = '/home';
  static const String register = '/register';
  static const String login = '/login';

  static const String adminDashboard = '/admin-dashboard';
  static const String adminProducts = '/admin-products';
  static const String adminCategories = '/admin-categories';
  static const String adminOrders = '/admin-orders';
  static const String adminOrderDetail = '/admin-order-detail';
  static const String adminUsers = '/admin-users';
  static const String adminSalesReport = '/admin-sales-report';

  static const String products = '/products';
  static const String productDetail = '/product-detail';
  static const String checkout = '/checkout';
  static const String orderHistory = '/order-history';
  static const String orderDetail = '/order-detail';

  static const String addresses = '/addresses';

  static Map<String, WidgetBuilder> get routes => {
        splash: (context) => const SplashScreen(),
        home: (context) => const HomeScreen(),
        register: (context) => const RegisterScreen(),
        login: (context) => const LoginScreen(),

        adminDashboard: (context) =>
            const AdminDashboardScreen(),
        adminProducts: (context) =>
            const AdminProductListScreen(),
        adminCategories: (context) =>
            const AdminCategoryListScreen(),
        adminOrders: (context) =>
            const AdminOrderListScreen(),
        adminUsers: (context) =>
            const AdminUserListScreen(),
        adminSalesReport: (context) =>
            const AdminSalesReportScreen(),

        adminOrderDetail: (context) {
          final orderId =
              ModalRoute.of(context)!.settings.arguments as int;

          return AdminOrderDetailScreen(orderId: orderId);
        },

        products: (context) => const ProductListScreen(),

        productDetail: (context) {
          final productId =
              ModalRoute.of(context)!.settings.arguments as int;

          return ProductDetailScreen(productId: productId);
        },

        checkout: (context) => const CheckoutScreen(),
        orderHistory: (context) => const OrderHistoryScreen(),

        orderDetail: (context) {
          final orderId =
              ModalRoute.of(context)!.settings.arguments as int;

          return OrderDetailScreen(orderId: orderId);
        },

        addresses: (context) => const AddressListScreen(),
      };
}