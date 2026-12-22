import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/cart_model.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../repositories/cart_repository.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/product_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/session_manager.dart';
import '../profile/profile_content.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final GlobalKey<_CartContentState> _cartKey =
      GlobalKey<_CartContentState>();

  late final List<Widget> _pages = [
    const _HomeContent(),
    const _CategoryContent(),
    _CartContent(key: _cartKey),
    const ProfileContent(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });

          if (index == 2) {
            _cartKey.currentState?._loadCart();
          }
        },
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primaryLight,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Kategori',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart_rounded),
            label: 'Keranjang',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PRODUCT IMAGE HELPER
// ============================================================

String? getProductFallbackAsset(ProductModel product) {
  final name = product.name.toLowerCase();

  if (name.contains('beras')) {
    return 'assets/images/beras_premium.jpg';
  }

  if (name.contains('minyak')) {
    return 'assets/images/minyak_goreng.jpg';
  }

  if (name.contains('gula')) {
    return 'assets/images/gula_pasir.jpg';
  }

  if (name.contains('telur')) {
    return 'assets/images/telur.jpg';
  }

  if (name.contains('tepung')) {
    return 'assets/images/tepung_terigu.jpg';
  }

  if (name.contains('mi ') ||
      name.contains('mie') ||
      name.contains('indomie')) {
    return 'assets/images/mi_instan.jpg';
  }

  if (name.contains('susu')) {
    return 'assets/images/susu.jpg';
  }

  if (name.contains('kecap')) {
    return 'assets/images/kecap_manis.jpg';
  }

  if (name.contains('kaldu') ||
      name.contains('penyedap') ||
      name.contains('royco') ||
      name.contains('masako')) {
    return 'assets/images/bumbu_kaldu.jpg';
  }

  if (name.contains('garam')) {
    return 'assets/images/garam.jpg';
  }

  if (name.contains('sabun') || name.contains('cuci piring')) {
    return 'assets/images/sabun_cuci_piring.jpg';
  }

  if (name.contains('tisu') || name.contains(' tissue')) {
    return 'assets/images/tisu.jpg';
  }

  return null;
}

String? getProductImagePath(ProductModel product) {
  if (product.imagePath != null && product.imagePath!.isNotEmpty) {
    return product.imagePath;
  }

  return getProductFallbackAsset(product);
}

// ============================================================
// PRODUCT IMAGE WIDGET
// ============================================================

Widget buildProductImage(
  ProductModel product, {
  double? width,
  double? height,
  double radius = 17,
}) {
  final imagePath = getProductImagePath(product);
  final fallbackAsset = getProductFallbackAsset(product);

  Widget buildPlaceholder() {
    return const Center(
      child: Icon(
        Icons.shopping_basket_outlined,
        size: 55,
        color: AppColors.primary,
      ),
    );
  }

  Widget buildAssetImage(String? assetPath) {
    if (assetPath == null) {
      return buildPlaceholder();
    }

    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return buildPlaceholder();
      },
    );
  }

  Widget image;

  if (imagePath != null &&
      imagePath.isNotEmpty &&
      !imagePath.startsWith('assets/')) {
    final file = File(imagePath);

    if (file.existsSync()) {
      image = Image.file(
        file,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return buildAssetImage(fallbackAsset);
        },
      );
    } else {
      image = buildAssetImage(fallbackAsset);
    }
  } else {
    image = buildAssetImage(imagePath);
  }

  return Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(radius),
    ),
    clipBehavior: Clip.antiAlias,
    child: image,
  );
}

// ============================================================
// HOME CONTENT
// ============================================================

class _HomeContent extends StatefulWidget {
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  final ProductRepository _productRepository = ProductRepository();
  final CategoryRepository _categoryRepository = CategoryRepository();

  late Future<List<ProductModel>> _productsFuture;
  late Future<List<CategoryModel>> _categoriesFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _productsFuture = _productRepository.getProducts();
    _categoriesFuture = _categoryRepository.getAllCategories();
  }

  Future<void> _refreshData() async {
    setState(_loadData);

    await Future.wait([
      _productsFuture,
      _categoriesFuture,
    ]);
  }

  void _openCategory(CategoryModel category) {
    if (category.id == null) return;

    Navigator.pushNamed(
      context,
      AppRoutes.products,
      arguments: category.id,
    );
  }

  String _formatRupiah(int price) {
    final digits = price.toString();
    final result = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      result.write(digits[i]);

      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp ${result.toString()}';
  }

  IconData _getCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'rice_bowl':
        return Icons.rice_bowl_rounded;
      case 'water_drop':
        return Icons.water_drop_rounded;
      case 'icecream':
        return Icons.icecream_rounded;
      case 'egg':
        return Icons.egg_alt_rounded;
      case 'bakery':
        return Icons.bakery_dining_rounded;
      case 'ramen':
        return Icons.ramen_dining_rounded;
      case 'local_drink':
        return Icons.local_drink_rounded;
      case 'soup':
        return Icons.soup_kitchen_rounded;
      case 'home':
        return Icons.home_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshData,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // HEADER LOGO SEMBAKO MART
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.border,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              'assets/images/logo_sembako_mart.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.shopping_basket_rounded,
                                  color: AppColors.primary,
                                  size: 34,
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SEMBAKO MART',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              Text(
                                'Belanja kebutuhan sehari-hari',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Selamat Datang! 👋',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Temukan kebutuhan harianmu di sini.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      readOnly: true,
                      decoration: InputDecoration(
                        hintText: 'Cari produk sembako...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.primary,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                      ),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Fitur pencarian akan dibuat pada tahap berikutnya.',
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 22),

                    // PROMO BANNER
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primaryDark,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PROMO SPESIAL',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Belanja Hemat\nSetiap Hari!',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Kebutuhan lengkap, harga bersahabat.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.local_offer_rounded,
                            color: AppColors.accent,
                            size: 65,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),

                    // CATEGORY TITLE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kategori Produk',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final homeState = context
                                .findAncestorStateOfType<_HomeScreenState>();

                            homeState?.setState(() {
                              homeState._selectedIndex = 1;
                            });
                          },
                          child: const Text('Lihat Semua'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // CATEGORY LIST
                    SizedBox(
                      height: 105,
                      child: FutureBuilder<List<CategoryModel>>(
                        future: _categoriesFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (snapshot.hasError) {
                            return const Center(
                              child: Text(
                                'Gagal memuat kategori.',
                                style: TextStyle(color: Colors.red),
                              ),
                            );
                          }

                          final categories = snapshot.data ?? [];

                          if (categories.isEmpty) {
                            return const Center(
                              child: Text('Belum ada kategori.'),
                            );
                          }

                          return ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: categories.length,
                            itemBuilder: (context, index) {
                              final category = categories[index];

                              return SizedBox(
                                width: 78,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => _openCategory(category),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 58,
                                        height: 58,
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryLight,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                        child: Icon(
                                          _getCategoryIcon(
                                            category.iconName,
                                          ),
                                          color: AppColors.primary,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        child: Text(
                                          category.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 25),

                    // PRODUCT TITLE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Produk Pilihan',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.products,
                            );
                          },
                          child: const Text('Lihat Semua'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // PRODUCT GRID
            FutureBuilder<List<ProductModel>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'Gagal memuat produk dari database.',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  );
                }

                final products = snapshot.data ?? [];

                if (products.isEmpty) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text('Belum ada produk tersedia.'),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 25),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final product = products[index];

                        return _ProductCard(
                          product: product,
                          formattedPrice: _formatRupiah(product.price),
                        );
                      },
                      childCount: products.length,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 13,
                      mainAxisSpacing: 13,
                      childAspectRatio: 0.76,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PRODUCT CARD
// ============================================================

class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final String formattedPrice;

  const _ProductCard({
    required this.product,
    required this.formattedPrice,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: product.id == null
          ? null
          : () {
              Navigator.pushNamed(
                context,
                AppRoutes.productDetail,
                arguments: product.id,
              );
            },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: buildProductImage(
                product,
                width: double.infinity,
                radius: 17,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    formattedPrice,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    product.stock > 0
                        ? 'Stok: ${product.stock}'
                        : 'Stok habis',
                    style: TextStyle(
                      fontSize: 10,
                      color: product.stock > 0
                          ? AppColors.textSecondary
                          : Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: Center(
                      child: Text(
                        'Lihat Detail',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CATEGORY CONTENT
// ============================================================

class _CategoryContent extends StatelessWidget {
  const _CategoryContent();

  IconData _getCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'rice_bowl':
        return Icons.rice_bowl_rounded;
      case 'water_drop':
        return Icons.water_drop_rounded;
      case 'icecream':
        return Icons.icecream_rounded;
      case 'egg':
        return Icons.egg_alt_rounded;
      case 'bakery':
        return Icons.bakery_dining_rounded;
      case 'ramen':
        return Icons.ramen_dining_rounded;
      case 'local_drink':
        return Icons.local_drink_rounded;
      case 'soup':
        return Icons.soup_kitchen_rounded;
      case 'home':
        return Icons.home_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  void _openCategory(BuildContext context, CategoryModel category) {
    if (category.id == null) return;

    Navigator.pushNamed(
      context,
      AppRoutes.products,
      arguments: category.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Kategori Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<List<CategoryModel>>(
        future: CategoryRepository().getAllCategories(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Gagal memuat kategori.'),
            );
          }

          final categories = snapshot.data ?? [];

          if (categories.isEmpty) {
            return const Center(
              child: Text('Belum ada kategori.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openCategory(context, category),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(
                        _getCategoryIcon(category.iconName),
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      category.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      category.description ?? 'Kategori produk',
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ============================================================
// CART CONTENT
// ============================================================

class _CartContent extends StatefulWidget {
  const _CartContent({super.key});

  @override
  State<_CartContent> createState() => _CartContentState();
}

class _CartContentState extends State<_CartContent> {
  final CartRepository _cartRepository = CartRepository();

  bool _isLoading = true;
  bool _isProcessing = false;
  String? _errorMessage;
  List<CartModel> _cartItems = [];

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  String _formatRupiah(int price) {
    final digits = price.toString();
    final result = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      result.write(digits[i]);

      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp ${result.toString()}';
  }

  int get _total {
    return _cartItems.fold<int>(
      0,
      (total, item) => total + item.subtotal,
    );
  }

  int get _totalQuantity {
    return _cartItems.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );
  }

  Future<void> _loadCart() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final userId = await SessionManager().getUserId();

      if (userId == null) {
        throw Exception(
          'Sesi pengguna tidak ditemukan. Silakan login kembali.',
        );
      }

      final items = await _cartRepository.getCartItems(userId);

      if (!mounted) return;

      setState(() {
        _cartItems = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openCheckout() async {
    if (_isProcessing || _cartItems.isEmpty) return;

    final result = await Navigator.pushNamed(
      context,
      AppRoutes.checkout,
    );

    if (!mounted) return;

    if (result == true) {
      await _loadCart();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil dibuat.'),
        ),
      );
    }
  }

  Future<void> _changeQuantity(
    CartModel item,
    int newQuantity,
  ) async {
    if (_isProcessing || newQuantity < 1) return;

    if (newQuantity > item.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jumlah melebihi stok yang tersedia.'),
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await _cartRepository.updateQuantity(
        cartId: item.cartId,
        quantity: newQuantity,
      );

      await _loadCart();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah jumlah: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _removeItem(CartModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Produk'),
          content: Text(
            'Apakah kamu yakin ingin menghapus '
            '${item.productName} dari keranjang?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _cartRepository.removeCartItem(item.cartId);
      await _loadCart();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk berhasil dihapus dari keranjang.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus produk: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              size: 75,
              color: AppColors.primary,
            ),
            const SizedBox(height: 18),
            const Text(
              'Keranjang Masih Kosong',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Yuk, pilih produk kebutuhan harianmu!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                final homeState = context
                    .findAncestorStateOfType<_HomeScreenState>();

                homeState?.setState(() {
                  homeState._selectedIndex = 0;
                });
              },
              icon: const Icon(Icons.shopping_basket_rounded),
              label: const Text('Mulai Belanja'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItem(CartModel item) {
    final imagePath = item.imagePath;

    Widget imageContent;

    if (imagePath != null && imagePath.isNotEmpty) {
      if (imagePath.startsWith('assets/')) {
        imageContent = Image.asset(
          imagePath,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(
              Icons.shopping_basket_rounded,
              color: AppColors.primary,
              size: 35,
            );
          },
        );
      } else {
        final file = File(imagePath);

        imageContent = file.existsSync()
            ? Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.shopping_basket_rounded,
                    color: AppColors.primary,
                    size: 35,
                  );
                },
              )
            : const Icon(
                Icons.shopping_basket_rounded,
                color: AppColors.primary,
                size: 35,
              );
      }
    } else {
      imageContent = const Icon(
        Icons.shopping_basket_rounded,
        color: AppColors.primary,
        size: 35,
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageContent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _formatRupiah(item.price),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Stok: ${item.stock}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _quantityButton(
                      icon: Icons.remove,
                      onPressed: item.quantity > 1
                          ? () => _changeQuantity(
                                item,
                                item.quantity - 1,
                              )
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                      ),
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _quantityButton(
                      icon: Icons.add,
                      onPressed: item.quantity < item.stock
                          ? () => _changeQuantity(
                                item,
                                item.quantity + 1,
                              )
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isProcessing ? null : () => _removeItem(item),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 30,
      height: 30,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: _isProcessing ? null : onPressed,
        icon: Icon(icon, size: 17),
        style: IconButton.styleFrom(
          backgroundColor: AppColors.primaryLight,
          foregroundColor: AppColors.primary,
          disabledBackgroundColor: Colors.grey.shade200,
          disabledForegroundColor: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Produk',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '$_totalQuantity item',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Belanja',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _formatRupiah(_total),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _openCheckout,
                child: const Text('Lanjut ke Checkout'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Keranjang Belanja',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          if (_cartItems.isNotEmpty)
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _loadCart,
              icon: const Icon(Icons.refresh_rounded),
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
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 55,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadCart,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _cartItems.isEmpty
                  ? _buildEmptyCart()
                  : RefreshIndicator(
                      onRefresh: _loadCart,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            '$_totalQuantity produk di keranjang',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ..._cartItems.map(_buildCartItem),
                        ],
                      ),
                    ),
      bottomNavigationBar: !_isLoading &&
              _errorMessage == null &&
              _cartItems.isNotEmpty
          ? _buildSummary()
          : null,
    );
  }
}