import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:project_akhir_preloved/controllers/barang_controller.dart';
import 'package:project_akhir_preloved/models/barang_model.dart';
import 'package:project_akhir_preloved/services/api_service.dart';
import 'package:project_akhir_preloved/views/detail_product.dart';
import 'package:project_akhir_preloved/views/category_product.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  List<Barang> _allProducts = [];
  List<Barang> _displayedProducts = [];
  Set<int> _likedProducts = {};
  Set<int> _cartProductKeys = {};
  String? _userId;
  Box<List<int>>? _wishlistBox;

  final TextEditingController _searchController = TextEditingController();

  String _selectedZone = "WIB";
  final Map<String, int> _timeDifferences = {
    "WIB": 0,
    "WITA": 1,
    "WIT": 2,
    "LONDON": -7,
  };

//tema warna
  final Color _primaryPink = const Color.fromARGB(255, 226, 217, 220);
  final Color _accentPink = const Color(0xFFFB6F92);
  final Color _darkPink = const Color(0xFFF8BBD0);
  final Color _textColor = const Color(0xFF333333);
  final Color _secondaryTextColor = const Color(0xFF666666);
  final Color _white = const Color.fromARGB(255, 252, 249, 249);
  final Color _red = const Color(0xFFFF5252);
  final Color _green = const Color(0xFF4CAF50);

  String _convertTime(int hour) {
    int newHour = hour + _timeDifferences[_selectedZone]!;
    if (newHour >= 24) newHour -= 24;
    if (newHour < 0) newHour += 24;
    return "${newHour.toString().padLeft(2, '0')}:00";
  }

  @override
  void initState() {
    super.initState();
    _userId = _getUserId();
    _initWishlist();
    _initCartStatus();
    _loadData();
  }

  String? _getUserId() {
    final user = Hive.box('session_box').get('user', defaultValue: {});
    return user['id'];
  }

  Future<void> _initWishlist() async {
    if (_userId == null) return;
    final likedIds = await BarangController.getWishlist(_userId!);
    if (mounted) setState(() => _likedProducts = likedIds);
  }

  Future<void> _initCartStatus() async {
    if (_userId == null) return;

    final boxName = "cart_box_$_userId";
    late Box<Barang> cartBox;

    if (Hive.isBoxOpen(boxName)) {
      cartBox = Hive.box<Barang>(boxName);
    } else {
      cartBox = await Hive.openBox<Barang>(boxName);
    }

    if (mounted) {
      setState(() {
        _cartProductKeys = cartBox.keys.cast<int>().toSet();
      });
    }
  }

  Future<void> _loadData() async {
    await _fetchData();
  }

  Future<void> _toggleCart(Barang product) async {
    if (_userId == null) {
      _showSnackBar("Silakan login untuk berbelanja.", _accentPink);
      return;
    }

    try {
      final boxName = "cart_box_$_userId";
      final cartBox = Hive.isBoxOpen(boxName)
          ? Hive.box<Barang>(boxName)
          : await Hive.openBox<Barang>(boxName);

      if (cartBox.containsKey(product.key)) {
        await cartBox.delete(product.key);
        _showSnackBar("Dihapus dari keranjang", _secondaryTextColor);
      } else {
        final barangForCart = Barang(
          namaBarang: product.namaBarang,
          ukuran: product.ukuran,
          kondisi: product.kondisi,
          brand: product.brand,
          kategori: product.kategori,
          deskripsi: product.deskripsi,
          harga: product.harga,
          bahan: product.bahan,
          kontakPenjual: product.kontakPenjual,
          lokasi: product.lokasi,
          linkGambar: product.linkGambar,
          isSold: product.isSold,
        );
        await cartBox.put(product.key, barangForCart);
        _showSnackBar("Masuk keranjang!", _green);
      }

      // Refresh tampilan icon
      await _initCartStatus();
    } catch (e) {
      _showSnackBar("Gagal update keranjang: $e", _red);
    }
  }

  Future<void> _toggleLike(int key) async {
    if (_userId == null) {
      _showSnackBar("Silakan login untuk menyukai barang.", _accentPink);
      return;
    }

    try {
      await BarangController.toggleWishlist(key, _userId!);
      await _initWishlist();
    } catch (e) {
      _showSnackBar("Gagal like: $e", _red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      final apiProducts = await ApiService().fetchBarang();
      for (var item in apiProducts) {
        await BarangController.addBarang(item);
      }
    } catch (_) {}

    final stored = await BarangController.getAllBarang();

    if (mounted) {
      setState(() {
        _allProducts = stored;
        _displayedProducts = stored;
        _isLoading = false;
      });
    }
  }

  void _filterProducts(String query) {
    setState(() {
      _displayedProducts = _allProducts
          .where(
            (p) => p.namaBarang.toLowerCase().contains(query.toLowerCase()),
          )
          .toList();
    });
  }

  Widget _buildCategoryBar() {
    final categories = [
      {'name': 'Celana', 'image': 'assets/celana.png'},
      {'name': 'Sepatu', 'image': 'assets/sepatu.png'},
      {'name': 'Jaket', 'image': 'assets/jaket.png'},
      {'name': 'Aksesoris', 'image': 'assets/aksesoris.png'},
      {'name': 'Tas', 'image': 'assets/tas.png'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: categories.map((cat) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CategoryProductScreen(category: cat['name'] as String),
                  ),
                );
              },
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: _darkPink.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Image.asset(
                        cat['image'] as String,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            Icon(Icons.photo, color: _accentPink, size: 28),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat['name'] as String,
                    style: TextStyle(fontSize: 13, color: _textColor),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: "Cari produk...",
          prefixIcon: Icon(Icons.search, color: _accentPink),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(color: _accentPink.withOpacity(0.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(color: _accentPink),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        onChanged: _filterProducts,
      ),
    );
  }

  Widget _buildOperationalHeader() {
    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Jam Operasional",
                style: TextStyle(fontSize: 14, color: _secondaryTextColor),
              ),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _accentPink.withOpacity(0.5),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedZone,
                    items: _timeDifferences.keys
                        .map(
                          (zone) => DropdownMenuItem(
                            value: zone,
                            child: Text(
                              zone,
                              style: TextStyle(fontSize: 14, color: _textColor),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedZone = value!),
                    style: TextStyle(fontSize: 14, color: _textColor),
                    icon: Icon(Icons.arrow_drop_down, color: _accentPink),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            "${_convertTime(8)} - ${_convertTime(20)} $_selectedZone",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _accentPink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid() {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: _accentPink));
    }

    if (_displayedProducts.isEmpty) {
      return Container(
        margin: const EdgeInsets.all(40),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(Icons.search_off, size: 60, color: _secondaryTextColor),
            const SizedBox(height: 16),
            Text(
              "Tidak ada produk",
              style: TextStyle(
                fontSize: 16,
                color: _textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: _displayedProducts.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.6,
        ),
        itemBuilder: (context, index) {
          final product = _displayedProducts[index];
          final key = product.key;
          final isLiked = _likedProducts.contains(key);
          final isInCart = _cartProductKeys.contains(key);

          return GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailProductScreen(product: product),
                ),
              );
              _initWishlist();
              _initCartStatus();
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: _accentPink.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 8,
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: Image.network(
                            product.linkGambar,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: _primaryPink,
                              child: Icon(
                                Icons.broken_image,
                                color: _secondaryTextColor,
                              ),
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
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.2),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Icon(
                                isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: isLiked
                                    ? _accentPink
                                    : _secondaryTextColor,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.namaBarang,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: _textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            product.brand,
                            style: TextStyle(
                              fontSize: 12,
                              color: _secondaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Ukuran: ${product.ukuran}",
                            style: TextStyle(
                              fontSize: 11,
                              color: _secondaryTextColor,
                            ),
                          ),

                          const Spacer(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Harga
                              Expanded(
                                child: Text(
                                  product.harga,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _red,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),

                              // Tombol Keranjang
                              InkWell(
                                onTap: () => _toggleCart(product),
                                borderRadius: BorderRadius.circular(30),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isInCart
                                        ? _green.withOpacity(0.1)
                                        : Colors.grey.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isInCart
                                        ? Icons.shopping_cart
                                        : Icons.add_shopping_cart,
                                    color: isInCart
                                        ? _green
                                        : _secondaryTextColor,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildOperationalHeader(),
            _buildSearchBar(),
            _buildCategoryBar(),
            _buildProductGrid(),
          ],
        ),
      ),
    );
  }
}
