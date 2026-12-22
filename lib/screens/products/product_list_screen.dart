import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../repositories/cart_repository.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/product_repository.dart';
import '../../services/session_manager.dart';
import 'product_detail_screen.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final ProductRepository _productRepository = ProductRepository();
  final CategoryRepository _categoryRepository = CategoryRepository();
  final CartRepository _cartRepository = CartRepository();

  final TextEditingController _searchController = TextEditingController();
  final Set<int> _addingProductIds = {};

  List<CategoryModel> _categories = [];
  Future<List<ProductModel>>? _productsFuture;

  int? _selectedCategoryId;
  bool _sortByPrice = false;
  bool _routeArgumentsRead = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadProducts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_routeArgumentsRead) return;
    _routeArgumentsRead = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is int) {
      _selectedCategoryId = arguments;
      _loadProducts();
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _categoryRepository.getAllCategories();

      if (!mounted) return;

      setState(() {
        _categories = categories;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat kategori.'),
        ),
      );
    }
  }

  void _loadProducts() {
    _productsFuture = _productRepository.getProducts(
      categoryId: _selectedCategoryId,
      keyword: _searchController.text,
      sortByPrice: _sortByPrice,
    );
  }

  void _refreshProducts() {
    setState(_loadProducts);
  }

  Future<void> _refreshAll() async {
    _refreshProducts();
    await _loadCategories();
    await _productsFuture;
  }

  String? _getProductAsset(ProductModel product) {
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

  Widget _buildImagePlaceholder() {
    return const Center(
      child: Icon(
        Icons.shopping_basket_outlined,
        size: 55,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildProductImage(ProductModel product) {
    final imagePath = product.imagePath;

    // Prioritaskan foto hasil upload admin.
    if (imagePath != null && imagePath.trim().isNotEmpty) {
      final imageFile = File(imagePath);

      if (imageFile.existsSync()) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(15),
          ),
          child: Image.file(
            imageFile,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _buildImagePlaceholder();
            },
          ),
        );
      }
    }

    // Gunakan gambar bawaan jika belum ada foto upload.
    final assetPath = _getProductAsset(product);

    if (assetPath == null) {
      return _buildImagePlaceholder();
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(15),
      ),
      child: Image.asset(
        assetPath,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      ),
    );
  }

  Future<void> _addToCart(ProductModel product) async {
    final productId = product.id;

    if (productId == null) {
      _showMessage('Produk tidak valid.');
      return;
    }

    if (product.stock <= 0) {
      _showMessage('Stok produk sedang habis.');
      return;
    }

    if (_addingProductIds.contains(productId)) return;

    setState(() {
      _addingProductIds.add(productId);
    });

    try {
      final userId = await SessionManager().getUserId();

      if (!mounted) return;

      if (userId == null) {
        _showMessage('Silakan login terlebih dahulu.');
        return;
      }

      await _cartRepository.addToCart(
        userId: userId,
        productId: productId,
        quantity: 1,
      );

      if (!mounted) return;

      _showMessage(
        '${product.name} berhasil ditambahkan ke keranjang.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal menambahkan produk ke keranjang. Periksa stok produk.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _addingProductIds.remove(productId);
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Katalog Produk',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => _refreshProducts(),
                decoration: InputDecoration(
                  hintText: 'Cari nama produk...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () {
                      _searchController.clear();
                      _refreshProducts();
                    },
                    icon: const Icon(Icons.close),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: _selectedCategoryId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Kategori',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua kategori'),
                        ),
                        ..._categories.map(
                          (category) => DropdownMenuItem<int?>(
                            value: category.id,
                            child: Text(
                              category.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedCategoryId = value;
                          _loadProducts();
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: 'Urutkan harga',
                    onPressed: () {
                      setState(() {
                        _sortByPrice = !_sortByPrice;
                        _loadProducts();
                      });
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primaryLight,
                    ),
                    icon: Icon(
                      Icons.sort,
                      color: _sortByPrice
                          ? AppColors.primaryDark
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 5),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _sortByPrice
                      ? 'Urutan: Harga termurah'
                      : 'Urutan: Nama produk',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<ProductModel>>(
                future: _productsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Gagal memuat produk.'),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: _refreshProducts,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    );
                  }

                  final products = snapshot.data ?? [];

                  if (products.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: _refreshAll,
                      child: ListView(
                        physics:
                            const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 130),
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 65,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(height: 15),
                          Center(
                            child: Text('Produk tidak ditemukan.'),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _refreshAll,
                    child: GridView.builder(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      itemCount: products.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 13,
                        mainAxisSpacing: 13,
                        childAspectRatio: 0.72,
                      ),
                      itemBuilder: (context, index) {
                        final product = products[index];

                        final isAdding = product.id != null &&
                            _addingProductIds.contains(product.id);

                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: product.id == null
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ProductDetailScreen(
                                        productId: product.id!,
                                      ),
                                    ),
                                  );
                                },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Container(
                                    width: double.infinity,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius:
                                          BorderRadius.vertical(
                                        top: Radius.circular(15),
                                      ),
                                    ),
                                    child:
                                        _buildProductImage(product),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product.name,
                                        maxLines: 2,
                                        overflow:
                                            TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight:
                                              FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Text(
                                        _formatRupiah(product.price),
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight:
                                              FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        'Stok: ${product.stock}',
                                        style: const TextStyle(
                                          color:
                                              AppColors.textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          const Expanded(
                                            child: Text(
                                              'Lihat detail',
                                              style: TextStyle(
                                                color:
                                                    AppColors.primary,
                                                fontSize: 11,
                                                fontWeight:
                                                    FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.arrow_forward,
                                            size: 13,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          SizedBox(
                                            width: 34,
                                            height: 34,
                                            child: IconButton(
                                              tooltip:
                                                  'Tambah ke keranjang',
                                              padding: EdgeInsets.zero,
                                              style:
                                                  IconButton.styleFrom(
                                                backgroundColor:
                                                    AppColors
                                                        .primaryLight,
                                                foregroundColor:
                                                    AppColors.primary,
                                              ),
                                              onPressed: isAdding ||
                                                      product.stock <= 0
                                                  ? null
                                                  : () => _addToCart(
                                                        product,
                                                      ),
                                              icon: isAdding
                                                  ? const SizedBox(
                                                      width: 16,
                                                      height: 16,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                    )
                                                  : const Icon(
                                                      Icons
                                                          .add_shopping_cart,
                                                      size: 17,
                                                    ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}