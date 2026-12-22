
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/session_manager.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;

  final SessionManager _sessionManager = SessionManager();
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  void _checkSession() {
    _navigationTimer = Timer(
      const Duration(seconds: 2),
      () async {
        if (!mounted) return;

        String destination = AppRoutes.login;

        try {
          final isLoggedIn = await _sessionManager.isLoggedIn();

          if (isLoggedIn) {
            final userId = await _sessionManager.getUserId();

            if (userId != null) {
              final user = await _authService.getUserById(userId);

              if (user != null) {
                final role = user.role.toLowerCase();

                if (role == 'admin') {
                  destination = AppRoutes.adminDashboard;
                } else if (role == 'customer') {
                  destination = AppRoutes.home;
                } else {
                  await _sessionManager.clearSession();
                }
              } else {
                await _sessionManager.clearSession();
              }
            } else {
              await _sessionManager.clearSession();
            }
          }
        } catch (e) {
          await _sessionManager.clearSession();
          destination = AppRoutes.login;
        }

        if (!mounted) return;

        Navigator.pushReplacementNamed(
          context,
          destination,
        );
      },
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.shopping_basket_rounded,
                size: 65,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'SEMBAKO MART',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Belanja Mudah, Harga Bersahabat',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 45),
            const SizedBox(
              width: 25,
              height: 25,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
