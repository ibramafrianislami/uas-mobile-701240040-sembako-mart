
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembako_mart/core/theme/app_theme.dart';
import 'package:sembako_mart/routes/app_routes.dart';

void main() {
  group('SEMBAKO MART App Configuration Tests', () {
    test('App theme uses Material 3', () {
      final theme = AppTheme.lightTheme;

      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
    });

    test('App theme has correct color scheme', () {
      final theme = AppTheme.lightTheme;

      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, isNotNull);
      expect(theme.colorScheme.error, isNotNull);
    });

    test('App routes contain required customer routes', () {
      final routes = AppRoutes.routes;

      expect(routes.containsKey(AppRoutes.splash), isTrue);
      expect(routes.containsKey(AppRoutes.home), isTrue);
      expect(routes.containsKey(AppRoutes.login), isTrue);
      expect(routes.containsKey(AppRoutes.register), isTrue);
      expect(routes.containsKey(AppRoutes.products), isTrue);
      expect(routes.containsKey(AppRoutes.productDetail), isTrue);
      expect(routes.containsKey(AppRoutes.checkout), isTrue);
      expect(routes.containsKey(AppRoutes.orderHistory), isTrue);
    });

    test('App routes contain required administrator routes', () {
      final routes = AppRoutes.routes;

      expect(
        routes.containsKey(AppRoutes.adminDashboard),
        isTrue,
      );
      expect(
        routes.containsKey(AppRoutes.adminProducts),
        isTrue,
      );
      expect(
        routes.containsKey(AppRoutes.adminCategories),
        isTrue,
      );
      expect(
        routes.containsKey(AppRoutes.adminOrders),
        isTrue,
      );
      expect(
        routes.containsKey(AppRoutes.adminUsers),
        isTrue,
      );
      expect(
        routes.containsKey(AppRoutes.adminSalesReport),
        isTrue,
      );
    });

    test('App route names are not empty', () {
      final routeNames = AppRoutes.routes.keys;

      for (final routeName in routeNames) {
        expect(routeName.trim().isNotEmpty, isTrue);
      }
    });
  });
}
