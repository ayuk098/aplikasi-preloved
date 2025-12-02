import 'package:hive/hive.dart';
import '../models/barang_model.dart';

class BarangController {
  static const String barangBoxName = 'barang_box';
  static Future<void> addBarang(Barang barang) async {
    final box = Hive.box<Barang>(barangBoxName); 

    bool exists = box.values.any((b) =>
        b.namaBarang == barang.namaBarang &&
        b.kategori == barang.kategori &&
        b.harga == barang.harga
    );

    if (!exists) {
      await box.add(barang);
    }
  }

  static Future<List<Barang>> getAllBarang() async {
    final box = Hive.box<Barang>(barangBoxName);
    return box.values.where((b) => b.isSold == false).toList();
  }

  static Future<List<Barang>> fetchByCategory(String category) async {
    final allProducts = await getAllBarang(); 
    return allProducts
        .where((b) => b.kategori.toLowerCase() == category.toLowerCase())
        .toList();
  }

  static Future<void> markAsSold(int key) async {
    final box = Hive.box<Barang>(barangBoxName);
    final barang = box.get(key);

    if (barang != null) {
      barang.isSold = true;
      await barang.save();
    }
  }

  static Future<bool> isSold(int key) async {
    final box = Hive.box<Barang>(barangBoxName);
    final barang = box.get(key);
    return barang?.isSold ?? false;
  }

  static Future<Set<int>> getWishlist(String userId) async {
    final String wishlistBoxName = 'wishlist_box_$userId'; 
    final box = await Hive.openBox<List<int>>(wishlistBoxName);
    final list = box.get('liked_ids', defaultValue: <int>[]) ?? <int>[];
    return list.toSet();
  }

  static Future<void> toggleWishlist(int productKey, String userId) async {
    final String wishlistBoxName = 'wishlist_box_$userId'; 
    final box = await Hive.openBox<List<int>>(wishlistBoxName);

    Set<int> current = (box.get('liked_ids', defaultValue: <int>[]) ?? <int>[]) .toSet();

    if (current.contains(productKey)) {
      current.remove(productKey);
    } else {
      current.add(productKey);
    }

    await box.put('liked_ids', current.toList());
  }
}