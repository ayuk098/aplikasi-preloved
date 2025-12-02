import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:project_akhir_preloved/models/barang_model.dart';
import 'package:project_akhir_preloved/controllers/barang_controller.dart';
import 'package:project_akhir_preloved/views/detail_product.dart';

class CategoryProductScreen extends StatefulWidget {
  final String category;

  const CategoryProductScreen({super.key, required this.category});

  @override
  State<CategoryProductScreen> createState() => _CategoryProductScreenState();
}

class _CategoryProductScreenState extends State<CategoryProductScreen> {
  bool _isLoading = true;
  List<Barang> _products = [];
  Set<int> _likedProducts = {};

  final formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String? _getUserId() {
    final user = Hive.box('session_box').get('user', defaultValue: {});
    final String? userId = user['id'];
    return userId;
  }

  Future<void> _loadData() async {
    _userId = _getUserId();
    await _loadProducts();
    await _loadWishlist();
  }

  Future<void> _loadProducts() async {
    final products = await BarangController.fetchByCategory(widget.category);
    if (mounted) {
      setState(() {
        _products = products;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadWishlist() async {
    if (_userId == null) {
      if (mounted) setState(() => _likedProducts = {});
      return;
    }

    final boxName = 'wishlist_box_$_userId';
    final box = await Hive.openBox<List<int>>(boxName);

    final likedKeys =
        box.get('liked_ids', defaultValue: <int>[])?.toSet() ?? <int>{};

    if (mounted) {
      setState(() {
        _likedProducts = likedKeys;
      });
    }
  }

  Future<void> _toggleLike(int key) async {
    if (_userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Silakan login untuk menyukai barang.")),
      );
      return;
    }

    final boxName = 'wishlist_box_$_userId';
    final box = await Hive.openBox<List<int>>(boxName);

    Set<int> current = (box.get('liked_ids', defaultValue: <int>[]) ?? <int>[])
        .toSet();

    if (current.contains(key)) {
      current.remove(key);
    } else {
      current.add(key);
    }

    await box.put('liked_ids', current.toList());
    await _loadWishlist();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category),
        backgroundColor: Color(0xFFFB6F92),
        iconTheme: const IconThemeData(color: Colors.white), // Tambahkan ini
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 20,
        ), // Tambahkan ini
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
          ? const Center(child: Text("Tidak ada produk di kategori ini."))
          : Padding(
              padding: const EdgeInsets.all(12),
              child: GridView.builder(
                itemCount: _products.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.7,
                ),
                itemBuilder: (context, index) {
                  final product = _products[index];

                  final key = product.key as int;
                  final bool isLiked = _likedProducts.contains(key);

                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailProductScreen(product: product),
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                                child: Image.network(
                                  product.linkGambar,
                                  height: 150,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    height: 150,
                                    color: Colors.grey[200],
                                    child: const Icon(Icons.broken_image),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: InkWell(
                                  onTap: () => _toggleLike(key),
                                  borderRadius: BorderRadius.circular(30),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.9),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isLiked
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: isLiked
                                          ? Colors.redAccent
                                          : Colors.grey[700],
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.namaBarang,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  product.brand,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Ukuran: ${product.ukuran}",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  formatter.format(
                                    int.tryParse(
                                          product.harga.replaceAll(
                                            RegExp(r'[^0-9]'),
                                            '',
                                          ),
                                        ) ??
                                        0,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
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
            ),
    );
  }
}
