import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:project_akhir_preloved/models/barang_model.dart';
import 'package:project_akhir_preloved/views/checkout.dart';
import 'package:project_akhir_preloved/controllers/barang_controller.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Future<Box<Barang>> _cartBoxFuture;
  String? _userId;
  final Color _primaryPink = Color(0xFFFFF0F5);
  final Color _accentPink = Color(0xFFFB6F92);
  final Color _textColor = Color(0xFF333333);
  final Color _secondaryTextColor = Color(0xFF666666);
  final Color _white = const Color.fromARGB(255, 252, 249, 249);
  final Color _red = Color(0xFFFF4C4C);

  @override
  void initState() {
    super.initState();
    _userId = _loadUserId();
    _cartBoxFuture = _openCartBox();
  }

  String? _loadUserId() {
    final user = Hive.box('session_box').get('user', defaultValue: {});
    return user['id'];
  }

  Future<Box<Barang>> _openCartBox() async {
    if (_userId == null) {
      throw Exception("User tidak ditemukan, silakan login.");
    }
    if (!Hive.isBoxOpen(BarangController.barangBoxName)) {
      await Hive.openBox<Barang>(BarangController.barangBoxName);
    }

    final boxName = 'cart_box_$_userId';
    if (Hive.isBoxOpen(boxName)) return Hive.box<Barang>(boxName);

    return await Hive.openBox<Barang>(boxName);
  }

  void _removeItem(dynamic key, Box<Barang> box) => box.delete(key);

  String _formatHarga(double total) {
    String formattedTotal = total
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
    return "Rp $formattedTotal";
  }

  double _calculateAvailableTotal(Box<Barang> cartBox) {
    final barangBox = Hive.box<Barang>(BarangController.barangBoxName);

    double total = 0;
    for (var key in cartBox.keys) {
      final mainItem = barangBox.get(key);

      final bool isStillAvailable =
          (mainItem != null && mainItem.isSold == false);

      if (isStillAvailable) {
        final item = cartBox.get(key)!;
        total +=
            int.tryParse(
              item.harga.toString().replaceAll(RegExp(r'[^0-9]'), ''),
            ) ??
            0;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Box<Barang>>(
      future: _cartBoxFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: _white,
            body: Center(child: CircularProgressIndicator(color: _accentPink)),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: _white,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 60, color: _accentPink),
                    const SizedBox(height: 16),
                    Text(
                      "Gagal memuat keranjang: ${snapshot.error}",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _textColor, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final cartBox = snapshot.data!;

        return Scaffold(
          backgroundColor: _white,
          appBar: AppBar(
            title: const Text(
              "Keranjang",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: _accentPink,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: ValueListenableBuilder(
            valueListenable: cartBox.listenable(),
            builder: (context, Box<Barang> box, _) {
              if (box.values.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 80,
                        color: _secondaryTextColor.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "Keranjang Kamu Kosong",
                        style: TextStyle(
                          fontSize: 18,
                          color: _secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Yuk tambahkan barang favoritmu!",
                        style: TextStyle(
                          fontSize: 14,
                          color: _secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                );
              }
              final double availableTotal = _calculateAvailableTotal(box);
              final bool canCheckout = availableTotal > 0;

              return Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: box.keys.length,
                      itemBuilder: (context, index) {
                        final key = box.keyAt(index);
                        final item = box.get(key)!;
                        final barangBox = Hive.box<Barang>(
                          BarangController.barangBoxName,
                        );
                        final mainItem = barangBox.get(key);
                        final bool isSold =
                            (mainItem == null || mainItem.isSold == true);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: _accentPink.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        item.linkGambar,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          width: 80,
                                          height: 80,
                                          color: _primaryPink,
                                          child: Icon(
                                            Icons.photo,
                                            color: _accentPink,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.brand.toString().toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: _secondaryTextColor,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            item.namaBarang,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: _textColor,
                                              decoration: isSold
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            "Ukuran: ${item.ukuran}",
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: _secondaryTextColor,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _formatHarga(
                                              double.tryParse(
                                                    item.harga.replaceAll(
                                                      RegExp(r'[^0-9]'),
                                                      '',
                                                    ),
                                                  ) ??
                                                  0,
                                            ),
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: isSold
                                                  ? _secondaryTextColor
                                                  : _red,
                                              fontWeight: FontWeight.bold,
                                              decoration: isSold
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.delete_outline,
                                        color: _accentPink,
                                      ),
                                      onPressed: () => _removeItem(key, box),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSold)
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withOpacity(0.9),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      "TERJUAL",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          blurRadius: 15,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Total (Tersedia):",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _textColor,
                              ),
                            ),
                            Text(
                              _formatHarga(availableTotal),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: _red,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _accentPink,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: _secondaryTextColor
                                  .withOpacity(0.3),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                            onPressed: canCheckout
                                ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const CheckoutScreen(),
                                      ),
                                    );
                                  }
                                : null,
                            child: Text(
                              canCheckout
                                  ? "Checkout"
                                  : "Tidak ada barang tersedia",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
