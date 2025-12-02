import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart'; 
import '../models/barang_model.dart';
import '../controllers/barang_controller.dart';

class DetailProductScreen extends StatefulWidget {
  final Barang product;
  const DetailProductScreen({super.key, required this.product});

  @override
  State<DetailProductScreen> createState() => _DetailProductScreenState();
}

class _DetailProductScreenState extends State<DetailProductScreen>
    with SingleTickerProviderStateMixin {
  bool _isAddingToCart = false;
  bool _isWishlisted = false;
  bool _isSold = false;

  String? _userId;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

 //tema warna
  final Color _primaryPink = const Color(0xFFFFFAFB);
  final Color _accentPink = const Color(0xFFFB6F92);
  final Color _lightPink = const Color(0xFFFFF0F5);
  final Color _textColor = const Color(0xFF2D2D2D);
  final Color _secondaryTextColor = const Color(0xFF666666);
  final Color _cardColor = Colors.white;
  final Color _red = const Color(0xFFFF5252);
  final Color _green = const Color(0xFF4CAF50);

  String _selectedCurrency = 'IDR';
  final Map<String, double> _exchangeRates = {
    'IDR': 1.0,
    'USD': 0.000063,
    'EUR': 0.000059,
    'GBP': 0.000050,
    'SGD': 0.000085,
    'MYR': 0.00028,
    'JPY': 0.0096,
    'AUD': 0.000097,
    'CNY': 0.00046,
    'KRW': 0.088,
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();

    _userId = _getUserId();
    _loadStatuses();
  }

  String? _getUserId() {
    final user = Hive.box('session_box').get('user', defaultValue: {});
    return user?['id'];
  }

  Future<void> _loadStatuses() async {
    await _loadWishlistStatus();
    await _loadSoldStatus();
  }

  Future<void> _loadWishlistStatus() async {
    try {
      if (_userId == null) {
        if (mounted) setState(() => _isWishlisted = false);
        return;
      }
      final wishlist = await BarangController.getWishlist(_userId!);
      if (mounted) {
        setState(() {
          _isWishlisted = wishlist.contains(widget.product.key);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isWishlisted = false);
    }
  }

  Future<void> _loadSoldStatus() async {
    if (!Hive.isBoxOpen(BarangController.barangBoxName)) {
      await Hive.openBox<Barang>(BarangController.barangBoxName);
    }
    final isSold = await BarangController.isSold(widget.product.key);
    if (mounted) {
      setState(() => _isSold = isSold);
    }
  }

  Future<void> _toggleWishlist() async {
    try {
      if (_userId == null) {
        _showSnackBar("Silakan login untuk menyukai barang.", _accentPink);
        return;
      }
      await BarangController.toggleWishlist(widget.product.key, _userId!);
      await _loadWishlistStatus();
      _showSnackBar(
        _isWishlisted ? "Ditambahkan ke wishlist" : "Dihapus dari wishlist",
        _accentPink,
      );
    } catch (e) {
      _showSnackBar("Gagal update wishlist: $e", Colors.red);
    }
  }

  Future<void> _addToCart() async {
    setState(() => _isAddingToCart = true);
    try {
      final sessionBox = Hive.box('session_box');
      final user = sessionBox.get('user');
      if (user == null) throw "Silakan login terlebih dahulu.";

      final userId = user['id'];
      final boxName = "cart_box_$userId";
      late Box<Barang> cartBox;

      if (Hive.isBoxOpen(boxName)) {
        cartBox = Hive.box<Barang>(boxName);
      } else {
        cartBox = await Hive.openBox<Barang>(boxName);
      }

      if (cartBox.containsKey(widget.product.key)) {
        _showSnackBar(
          "${widget.product.namaBarang} sudah di keranjang",
          _green,
        );
      } else {
        final barangForCart = Barang(
          namaBarang: widget.product.namaBarang,
          ukuran: widget.product.ukuran,
          kondisi: widget.product.kondisi,
          brand: widget.product.brand,
          kategori: widget.product.kategori,
          deskripsi: widget.product.deskripsi,
          harga: widget.product.harga,
          bahan: widget.product.bahan,
          kontakPenjual: widget.product.kontakPenjual,
          lokasi: widget.product.lokasi,
          linkGambar: widget.product.linkGambar,
          isSold: widget.product.isSold,
        );
        await cartBox.put(widget.product.key, barangForCart);
        _showSnackBar("Berhasil ditambahkan ke keranjang!", _green);
      }
    } catch (e) {
      _showSnackBar("Gagal menambah: $e", Colors.red);
    }
    if (mounted) {
      setState(() => _isAddingToCart = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _getConvertedPrice(String originalPrice) {
    String cleanPrice = originalPrice.replaceAll(RegExp(r'[^0-9]'), '');
    double priceInIdr = double.tryParse(cleanPrice) ?? 0;
    double rate = _exchangeRates[_selectedCurrency] ?? 1.0;
    double convertedPrice = priceInIdr * rate;
    int decimalDigits = 2;
    if (['IDR', 'JPY', 'KRW'].contains(_selectedCurrency)) {
      decimalDigits = 0;
    }
    String symbol = '';
    switch (_selectedCurrency) {
      case 'IDR':
        symbol = 'Rp ';
        break;
      case 'USD':
        symbol = '\$ ';
        break;
      case 'EUR':
        symbol = '€ ';
        break;
      case 'GBP':
        symbol = '£ ';
        break;
      case 'JPY':
        symbol = '¥ ';
        break;
      case 'KRW':
        symbol = '₩ ';
        break;
      case 'CNY':
        symbol = 'CN¥ ';
        break;
      default:
        symbol = '$_selectedCurrency ';
    }
    String locale = _selectedCurrency == 'IDR' ? 'id_ID' : 'en_US';

    final format = NumberFormat.currency(
      locale: locale,
      symbol: symbol,
      decimalDigits: decimalDigits,
    );

    return format.format(convertedPrice);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return ValueListenableBuilder(
      valueListenable: Hive.box<Barang>(
        BarangController.barangBoxName,
      ).listenable(keys: [product.key]),
      builder: (context, Box<Barang> box, _) {
        final liveProduct = box.get(product.key);
        final bool isNowSold =
            (liveProduct == null || liveProduct.isSold == true);

        return Scaffold(
          backgroundColor: _primaryPink,
          appBar: AppBar(
            title: Text(
              "Detail Produk",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 18,
                color: _cardColor,
              ),
            ),
            backgroundColor: _accentPink,
            elevation: 0,
            foregroundColor: _cardColor,
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _lightPink,
                ),
                child: IconButton(
                  icon: Icon(
                    _isWishlisted ? Icons.favorite : Icons.favorite_outline,
                    color: _isWishlisted ? _accentPink : _textColor,
                    size: 24,
                  ),
                  onPressed: _toggleWishlist,
                ),
              ),
            ],
          ),
          body: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 280,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        children: [
                          Image.network(
                            product.linkGambar,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (_, __, ___) => Container(
                              color: _lightPink,
                              child: Icon(
                                Icons.photo,
                                color: _accentPink,
                                size: 60,
                              ),
                            ),
                          ),
                          if (isNowSold)
                            Container(
                              color: Colors.black54,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                  child: const Text(
                                    "TERJUAL",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 5),

                  // Product Info
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.namaBarang,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: _textColor,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _accentPink.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _accentPink.withOpacity(0.2),
                            ),
                          ),
                          child: Text(
                            product.brand.toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              color: _accentPink,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              _getConvertedPrice(product.harga),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: isNowSold ? _secondaryTextColor : _red,
                                decoration: isNowSold
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedCurrency,
                                  icon: const Icon(
                                    Icons.arrow_drop_down,
                                    color: Colors.black54,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  onChanged: (String? newValue) {
                                    if (newValue != null) {
                                      setState(() {
                                        _selectedCurrency = newValue;
                                      });
                                    }
                                  },
                                  items: _exchangeRates.keys
                                      .map<DropdownMenuItem<String>>((
                                        String value,
                                      ) {
                                        return DropdownMenuItem<String>(
                                          value: value,
                                          child: Text(value),
                                        );
                                      })
                                      .toList(),
                                ),
                              ),
                            ),
                          ],
                        ),

                        if (isNowSold)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              "Produk tidak tersedia",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 5),
                  _buildSection(
                    title: "Detail Produk",
                    icon: Icons.info_outline,
                    children: [
                      _buildDetailRow("Ukuran", product.ukuran),
                      _buildDetailRow("Kondisi", product.kondisi),
                      _buildDetailRow("Lokasi", product.lokasi),
                      _buildDetailRow("Bahan", product.bahan),
                    ],
                  ),

                  const SizedBox(height: 20),
                  _buildSection(
                    title: "Deskripsi",
                    icon: Icons.description_outlined,
                    children: [
                      Text(
                        product.deskripsi,
                        style: TextStyle(
                          fontSize: 15,
                          color: _textColor,
                          height: 1.6,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          bottomNavigationBar: isNowSold ? null : _buildBottomButton(),
        );
      },
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _accentPink.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _accentPink.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: _accentPink, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _textColor,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: _secondaryTextColor,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SizedBox(
        height: 55,
        child: ElevatedButton.icon(
          icon: _isAddingToCart
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                )
              : const Icon(Icons.shopping_cart_outlined, size: 22),
          label: Text(
            _isAddingToCart ? "Menambahkan..." : "Tambah ke Keranjang",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _accentPink,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: 3,
          ),
          onPressed: _isAddingToCart ? null : _addToCart,
        ),
      ),
    );
  }
}
