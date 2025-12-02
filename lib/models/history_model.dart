import 'package:hive/hive.dart';
import 'package:project_akhir_preloved/models/barang_model.dart';
part 'history_model.g.dart';

@HiveType(typeId: 2)
class HistoryModel extends HiveObject {
  @HiveField(0)
  late String orderId;

  @HiveField(1)
  late List<Barang> items;

  @HiveField(2)
  late double totalPaid;

  @HiveField(3)
  late DateTime orderDate;

  @HiveField(4)
  late String courier;

  @HiveField(5)
  late String status;

  @HiveField(6)
  late double shippingCost;

  HistoryModel({
    required this.orderId,
    required this.items,
    required this.totalPaid,
    required this.orderDate,
    required this.courier,
    required this.status,
    required this.shippingCost,
  });
}
