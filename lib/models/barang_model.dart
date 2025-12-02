import 'package:hive/hive.dart';
part 'barang_model.g.dart';

@HiveType(typeId: 0)
class Barang extends HiveObject {
  @HiveField(0)
  String namaBarang;
  @HiveField(1)
  String ukuran;
  @HiveField(2)
  String kondisi;
  @HiveField(3)
  String brand;
  @HiveField(4)
  String kategori;
  @HiveField(5)
  String deskripsi;
  @HiveField(6)
  String harga;
  @HiveField(7)
  String bahan;
  @HiveField(8)
  String kontakPenjual;
  @HiveField(9)
  String lokasi;
  @HiveField(10)
  String linkGambar;
  @HiveField(11)
  bool isSold;


  Barang({
    required this.namaBarang,
    required this.ukuran,
    required this.kondisi,
    required this.brand,
    required this.kategori,
    required this.deskripsi,
    required this.harga,
    required this.bahan,
    required this.kontakPenjual,
    required this.lokasi,
    required this.linkGambar,
    this.isSold = false
  });

  factory Barang.fromJson(Map<String, dynamic> json) {
    return Barang(
      namaBarang: json['nama_barang'],
      ukuran: json['ukuran'],
      kondisi: json['kondisi'],
      brand: json['brand'],
      kategori: json['kategori'],
      deskripsi: json['deskripsi'],
      harga: json['harga'],
      bahan: json['bahan'],
      kontakPenjual: json['kontak_penjual'],
      lokasi: json['lokasi'],
      linkGambar: json['link_gambar'],
      isSold: json['is_sold'] ?? false,
    );
  }
}
