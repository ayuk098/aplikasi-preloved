part of 'barang_model.dart';
class BarangAdapter extends TypeAdapter<Barang> {
  @override
  final int typeId = 0;

  @override
  Barang read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Barang(
      namaBarang: fields[0] as String,
      ukuran: fields[1] as String,
      kondisi: fields[2] as String,
      brand: fields[3] as String,
      kategori: fields[4] as String,
      deskripsi: fields[5] as String,
      harga: fields[6] as String,
      bahan: fields[7] as String,
      kontakPenjual: fields[8] as String,
      lokasi: fields[9] as String,
      linkGambar: fields[10] as String,
    );
  }

  @override
  void write(BinaryWriter writer, Barang obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.namaBarang)
      ..writeByte(1)
      ..write(obj.ukuran)
      ..writeByte(2)
      ..write(obj.kondisi)
      ..writeByte(3)
      ..write(obj.brand)
      ..writeByte(4)
      ..write(obj.kategori)
      ..writeByte(5)
      ..write(obj.deskripsi)
      ..writeByte(6)
      ..write(obj.harga)
      ..writeByte(7)
      ..write(obj.bahan)
      ..writeByte(8)
      ..write(obj.kontakPenjual)
      ..writeByte(9)
      ..write(obj.lokasi)
      ..writeByte(10)
      ..write(obj.linkGambar);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BarangAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
