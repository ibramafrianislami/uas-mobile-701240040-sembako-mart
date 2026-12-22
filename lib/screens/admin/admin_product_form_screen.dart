
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/product_repository.dart';

class AdminProductFormScreen extends StatefulWidget {
  final ProductModel? product;

  const AdminProductFormScreen({
    super.key,
    this.product,
  });

  @override
  State<AdminProductFormScreen> createState() =>
      _AdminProductFormScreenState();
}

class _AdminProductFormScreenState
    extends State<AdminProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final ProductRepository _productRepository = ProductRepository();
  final CategoryRepository _categoryRepository = CategoryRepository();
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController =
      TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();

  List<CategoryModel> _categories = [];
  int? _selectedCategoryId;

  String? _imagePath;

  bool _isActive = true;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isPickingImage = false;

  String? _errorMessage;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    if (product != null) {
      _nameController.text = product.name;
      _descriptionController.text = product.description ?? '';
      _priceController.text = product.price.toString();
      _stockController.text = product.stock.toString();
      _selectedCategoryId = product.categoryId;
      _isActive = product.isActive;
      _imagePath = product.imagePath;
    }

    _loadCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories =
          await _categoryRepository.getAllCategories();

      if (!mounted) return;

      setState(() {
        _categories = categories;

        if (_categories.isNotEmpty) {
          final selectedExists = _categories.any(
            (category) => category.id == _selectedCategoryId,
          );

          if (!selectedExists) {
            _selectedCategoryId = _categories.first.id;
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    if (_isPickingImage || _isSaving) return;

    setState(() {
      _isPickingImage = true;
    });

    try {
      final XFile? selectedImage = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (selectedImage == null || !mounted) return;

      final appDirectory = await getApplicationDocumentsDirectory();

      final imageDirectory = Directory(
        p.join(appDirectory.path, 'product_images'),
      );

      if (!await imageDirectory.exists()) {
        await imageDirectory.create(recursive: true);
      }

      final extension = p.extension(selectedImage.path).toLowerCase();
      final safeExtension = extension.isEmpty ? '.jpg' : extension;

      final fileName =
          'product_${DateTime.now().microsecondsSinceEpoch}$safeExtension';

      final savedImage = await File(selectedImage.path).copy(
        p.join(imageDirectory.path, fileName),
      );

      if (!mounted) return;

      setState(() {
        _imagePath = savedImage.path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto produk berhasil dipilih.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih foto: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
    }
  }

  void _removeImage() {
    setState(() {
      _imagePath = null;
    });
  }

  Widget _buildImagePreview() {
    final path = _imagePath;

    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      clipBehavior: Clip.antiAlias,
      child: path != null && File(path).existsSync()
          ? Image.file(
              File(path),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Text('Foto tidak dapat ditampilkan.'),
                );
              },
            )
          : const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.image_outlined,
                  size: 60,
                  color: Colors.grey,
                ),
                SizedBox(height: 8),
                Text(
                  'Belum ada foto produk',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
    );
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih kategori produk.'),
        ),
      );
      return;
    }

    final price = int.tryParse(_priceController.text.trim());
    final stock = int.tryParse(_stockController.text.trim());

    if (price == null || stock == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final product = ProductModel(
        id: widget.product?.id,
        categoryId: _selectedCategoryId!,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        price: price,
        stock: stock,
        imagePath: _imagePath,
        isActive: _isActive,
        createdAt: widget.product?.createdAt,
        updatedAt: DateTime.now(),
      );

      if (_isEditing) {
        await _productRepository.updateProduct(product);
      } else {
        await _productRepository.addProduct(product);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _isSaving = false;
      });
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Colors.grey.shade300,
            ),
          ),
        ),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          _isEditing ? 'Edit Produk' : 'Tambah Produk',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _errorMessage = null;
                            });
                            _loadCategories();
                          },
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _categories.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada kategori. Tambahkan kategori terlebih dahulu.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Text(
                            'Foto Produk',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildImagePreview(),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isPickingImage
                                      ? null
                                      : _pickImage,
                                  icon: _isPickingImage
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.photo_library),
                                  label: Text(
                                    _isPickingImage
                                        ? 'Memuat foto...'
                                        : 'Pilih dari Galeri',
                                  ),
                                ),
                              ),
                              if (_imagePath != null) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: 'Hapus foto',
                                  onPressed: _removeImage,
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 20),
                          _buildTextField(
                            label: 'Nama Produk',
                            controller: _nameController,
                            hint: 'Contoh: Beras Premium 5 Kg',
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Nama produk wajib diisi.';
                              }
                              return null;
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: DropdownButtonFormField<int>(
                              initialValue: _selectedCategoryId,
                              decoration: InputDecoration(
                                labelText: 'Kategori Produk',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _categories
                                  .where(
                                    (category) => category.id != null,
                                  )
                                  .map(
                                    (category) => DropdownMenuItem<int>(
                                      value: category.id!,
                                      child: Text(category.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedCategoryId = value;
                                });
                              },
                              validator: (value) {
                                if (value == null) {
                                  return 'Kategori wajib dipilih.';
                                }
                                return null;
                              },
                            ),
                          ),
                          _buildTextField(
                            label: 'Deskripsi',
                            controller: _descriptionController,
                            hint: 'Masukkan deskripsi produk',
                            maxLines: 3,
                          ),
                          _buildTextField(
                            label: 'Harga Produk',
                            controller: _priceController,
                            hint: 'Contoh: 15000',
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Harga wajib diisi.';
                              }

                              final price = int.tryParse(value.trim());

                              if (price == null) {
                                return 'Harga harus berupa angka bulat.';
                              }

                              if (price < 0) {
                                return 'Harga tidak boleh negatif.';
                              }

                              return null;
                            },
                          ),
                          _buildTextField(
                            label: 'Stok Produk',
                            controller: _stockController,
                            hint: 'Contoh: 100',
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Stok wajib diisi.';
                              }

                              final stock = int.tryParse(value.trim());

                              if (stock == null) {
                                return 'Stok harus berupa angka bulat.';
                              }

                              if (stock < 0) {
                                return 'Stok tidak boleh negatif.';
                              }

                              return null;
                            },
                          ),
                          Card(
                            color: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: SwitchListTile(
                              title: const Text(
                                'Status Produk',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                _isActive
                                    ? 'Produk aktif dan dapat ditampilkan.'
                                    : 'Produk nonaktif dan tidak ditampilkan.',
                              ),
                              value: _isActive,
                              activeTrackColor: AppColors.primary,
                              onChanged: (value) {
                                setState(() {
                                  _isActive = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed:
                                  _isSaving ? null : _saveProduct,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isEditing
                                          ? 'Simpan Perubahan'
                                          : 'Simpan Produk',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }
}
