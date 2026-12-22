import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/product_model.dart';
import '../../repositories/cart_repository.dart';
import '../../repositories/product_repository.dart';
import '../../services/session_manager.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;

  const ProductDetailScreen({
    super.key,
    required this.productId,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ProductRepository _productRepository = ProductRepository();
  final CartRepository _cartRepository = CartRepository();

  bool _isAddingToCart = false;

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

  Widget _buildImagePlaceholder() {
    return const Center(
      child: Icon(
        Icons.shopping_basket_rounded,
        size: 100,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildProductImage(ProductModel product) {
    final imagePath = product.imagePath;

    // Prioritaskan foto yang diunggah oleh admin.
    if (imagePath != null && imagePath.trim().isNotEmpty) {
      final imageFile = File(imagePath);

      if (imageFile.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.file(
            imageFile,
            width: double.infinity,
            height: 250,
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

    if (assetPath != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.asset(
          assetPath,
          width: double.infinity,
          height: 250,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildImagePlaceholder();
          },
        ),
      );
    }

    return _buildImagePlaceholder();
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

  Future<void> _addToCart(ProductModel product) async {
    if (_isAddingToCart) return;

    if (product.id == null) {
      _showMessage('Produk tidak valid.');
      return;
    }

    if (product.stock <= 0) {
      _showMessage('Stok produk sedang habis.');
      return;
    }

    setState(() {
      _isAddingToCart = true;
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
        productId: product.id!,
        quantity: 1,
      );

      if (!mounted) return;

      _showMessage(
        '${product.name} berhasil ditambahkan ke keranjang.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal menambahkan produk. Periksa stok produk.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAddingToCart = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Detail Produk',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<ProductModel?>(
        future: _productRepository.getProductById(widget.productId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Gagal memuat detail produk.'),
            );
          }

          final product = snapshot.data;

          if (product == null) {
            return const Center(
              child: Text('Produk tidak ditemukan.'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 250,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: _buildProductImage(product),
                ),

                const SizedBox(height: 24),

                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  _formatRupiah(product.price),
                  style: const TextStyle(
                    fontSize: 21,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          product.stock > 0
                              ? 'Stok tersedia: ${product.stock}'
                              : 'Stok produk habis',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Deskripsi Produk',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  product.description?.isNotEmpty == true
                      ? product.description!
                      : 'Tidak ada deskripsi produk.',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: product.stock > 0 && !_isAddingToCart
                        ? () => _addToCart(product)
                        : null,
                    icon: _isAddingToCart
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.shopping_cart_outlined,
                          ),
                    label: Text(
                      _isAddingToCart
                          ? 'Menambahkan...'
                          : 'Tambah ke Keranjang',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade400,
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}