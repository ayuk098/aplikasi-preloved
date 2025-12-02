import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:project_akhir_preloved/models/barang_model.dart';
import 'package:project_akhir_preloved/views/detail_product.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late final Box<List<int>> _wishlistBox;
  String? _userId;

  final formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _userId = _getUserId();
    _initWishlistBox();
  }

  String? _getUserId() {
    final user = Hive.box('session_box').get('user', defaultValue: {});
    return user['id'];
  }

  Future<void> _initWishlistBox() async {
    if (_userId == null) return;

    final boxName = 'wishlist_box_$_userId';
    if (Hive.isBoxOpen(boxName)) {
      _wishlistBox = Hive.box<List<int>>(boxName);
    } else {
      _wishlistBox = await Hive.openBox<List<int>>(boxName);
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return const Center(child: Text("Silakan login untuk melihat wishlist."));
    }

    if (!Hive.isBoxOpen('wishlist_box_$_userId')) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Wishlist Saya",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Color(0xFFFB6F92),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ValueListenableBuilder(
        valueListenable: _wishlistBox.listenable(),
        builder: (context, Box<List<int>> box, _) {
          final wishlistKeys =
              box.get('liked_ids', defaultValue: <int>[])?.toSet() ?? <int>{};

          return ValueListenableBuilder(
            valueListenable: Hive.box<Barang>('barang_box').listenable(),
            builder: (context, Box<Barang> barangBox, _) {
              final likedItems = wishlistKeys
                  .map((key) => barangBox.get(key))
                  .where((item) => item != null && !item.isSold)
                  .toList();

              if (likedItems.isEmpty) {
                return const Center(
                  child: Text(
                    "Anda belum menyukai barang apapun.",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                );
              }

              return GridView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: likedItems.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.68,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemBuilder: (context, index) {
                  final product = likedItems[index]!;

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailProductScreen(product: product),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
              );
            },
          );
        },
      ),
    );
  }
}
