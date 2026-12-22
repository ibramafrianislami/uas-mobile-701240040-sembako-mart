
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../repositories/dashboard_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/session_manager.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final SessionManager _sessionManager = SessionManager();
  final AuthService _authService = AuthService();
  final DashboardRepository _dashboardRepository =
      DashboardRepository();

  UserModel? _admin;
  Map<String, int> _statistics = {};

  bool _isLoading = true;
  String? _errorMessage;
  String? _statisticsError;

  @override
  void initState() {
    super.initState();
    _loadAdmin();
  }

  // ==========================================
  // LOAD ADMIN DAN STATISTIK
  // ==========================================

  Future<void> _loadAdmin() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _statisticsError = null;
    });

    try {
      final isLoggedIn = await _sessionManager.isLoggedIn();

      if (!isLoggedIn) {
        await _redirectToLogin();
        return;
      }

      final userId = await _sessionManager.getUserId();

      if (userId == null) {
        await _redirectToLogin();
        return;
      }

      final user = await _authService.getUserById(userId);

      if (user == null || user.role.toLowerCase() != 'admin') {
        await _redirectToLogin();
        return;
      }

      if (!mounted) return;

      _admin = user;

      try {
        _statistics =
            await _dashboardRepository.getDashboardStatistics();
      } catch (e) {
        _statisticsError = 'Gagal memuat statistik: $e';
      }

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan: $e';
      });
    }
  }

  Future<void> _redirectToLogin() async {
    await _sessionManager.clearSession();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari akun admin?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await _sessionManager.clearSession();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  // ==========================================
  // MENU CARD
  // ==========================================

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 1,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // STATISTIC CARD
  // ==========================================

  Widget _buildStatisticCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              value.toString(),
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // ORDER STATUS CARD
  // ==========================================

  Widget _buildOrderStatusCard({
    required String title,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DASHBOARD CONTENT
  // ==========================================

  Widget _buildDashboardContent() {
    final products = _statistics['productCount'] ?? 0;
    final categories = _statistics['categoryCount'] ?? 0;
    final orders = _statistics['orderCount'] ?? 0;
    final customers = _statistics['userCount'] ?? 0;
    final admins = _statistics['adminCount'] ?? 0;

    return RefreshIndicator(
      onRefresh: _loadAdmin,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 27,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.admin_panel_settings,
                    size: 30,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selamat Datang,',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _admin?.fullName ?? 'Administrator',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Administrator SEMBAKO MART',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Statistik Aplikasi',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          if (_statisticsError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _statisticsError!,
                style: const TextStyle(color: Colors.red),
              ),
            ),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.0,
            children: [
              _buildStatisticCard(
                title: 'Total Produk',
                value: products,
                icon: Icons.inventory_2,
                color: Colors.blue,
              ),
              _buildStatisticCard(
                title: 'Total Kategori',
                value: categories,
                icon: Icons.category,
                color: Colors.orange,
              ),
              _buildStatisticCard(
                title: 'Total Pesanan',
                value: orders,
                icon: Icons.receipt_long,
                color: Colors.purple,
              ),
              _buildStatisticCard(
                title: 'Total Pelanggan',
                value: customers,
                icon: Icons.people,
                color: Colors.green,
              ),
            ],
          ),

          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: const Icon(
                Icons.admin_panel_settings,
                color: Colors.blueGrey,
              ),
              title: const Text(
                'Total Administrator',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: Text(
                admins.toString(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Ringkasan Status Pesanan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.15,
            children: [
              _buildOrderStatusCard(
                title: 'Pending',
                count: _statistics['pendingOrders'] ?? 0,
                color: Colors.orange,
              ),
              _buildOrderStatusCard(
                title: 'Diproses',
                count: _statistics['processingOrders'] ?? 0,
                color: Colors.blue,
              ),
              _buildOrderStatusCard(
                title: 'Dikirim',
                count: _statistics['shippedOrders'] ?? 0,
                color: Colors.purple,
              ),
              _buildOrderStatusCard(
                title: 'Selesai',
                count: _statistics['completedOrders'] ?? 0,
                color: Colors.green,
              ),
              _buildOrderStatusCard(
                title: 'Dibatalkan',
                count: _statistics['cancelledOrders'] ?? 0,
                color: Colors.red,
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            'Menu Administrasi',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          _buildMenuCard(
            icon: Icons.inventory_2,
            title: 'Kelola Produk',
            subtitle: 'Tambah, ubah, dan hapus produk',
            onTap: () async {
              await Navigator.pushNamed(
                context,
                AppRoutes.adminProducts,
              );
              if (mounted) await _loadAdmin();
            },
          ),

          _buildMenuCard(
            icon: Icons.category,
            title: 'Kelola Kategori',
            subtitle: 'Tambah, ubah, dan hapus kategori',
            onTap: () async {
              await Navigator.pushNamed(
                context,
                AppRoutes.adminCategories,
              );
              if (mounted) await _loadAdmin();
            },
          ),

          _buildMenuCard(
            icon: Icons.receipt_long,
            title: 'Kelola Pesanan',
            subtitle: 'Lihat dan proses pesanan pelanggan',
            onTap: () async {
              await Navigator.pushNamed(
                context,
                AppRoutes.adminOrders,
              );
              if (mounted) await _loadAdmin();
            },
          ),

          _buildMenuCard(
            icon: Icons.people,
            title: 'Data Pengguna',
            subtitle: 'Lihat data admin dan pelanggan',
            onTap: () async {
              await Navigator.pushNamed(
                context,
                AppRoutes.adminUsers,
              );
              if (mounted) await _loadAdmin();
            },
          ),

          _buildMenuCard(
            icon: Icons.bar_chart,
            title: 'Laporan Penjualan',
            subtitle: 'Lihat pendapatan dan riwayat transaksi',
            onTap: () async {
              await Navigator.pushNamed(
                context,
                AppRoutes.adminSalesReport,
              );
              if (mounted) await _loadAdmin();
            },
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dashboard Admin',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadAdmin,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadAdmin,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildDashboardContent(),
    );
  }
}
