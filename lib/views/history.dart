import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:project_akhir_preloved/models/history_model.dart';
import 'package:intl/intl.dart';
import 'package:project_akhir_preloved/main.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final Future<Box<HistoryModel>> _historyBoxFuture;
  String? _userId;

  // Soft pink color scheme
  final Color _primaryPink = Color(0xFFFFFAFB);
  final Color _accentPink = Color(0xFFFB6F92);
  final Color _textColor = Color(0xFF2D2D2D);
  final Color _secondaryTextColor = Color(0xFF666666);
  final Color _cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _userId = _getUserId();
    _historyBoxFuture = _openHistoryBox();
  }

  String? _getUserId() {
    final user = Hive.box('session_box').get('user', defaultValue: {});
    final String? userId = user['id'];
    return userId;
  }

  Future<void> _showOrderCompleteNotification() async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'order_channel_id',
          'Order Notifications',
          channelDescription: 'Notifikasi ketika pesanan selesai',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
        );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      0,
      'Terima kasih!',
      'Pesanan Anda sudah selesai, ditunggu pesanan selanjutnya 😊',
      notificationDetails,
    );
  }

  Future<Box<HistoryModel>> _openHistoryBox() async {
    if (_userId == null) {
      throw Exception("User tidak ditemukan, silakan login ulang.");
    }
    final boxName = 'history_box_$_userId';
    return await Hive.openBox<HistoryModel>(boxName);
  }

  void _completeOrder(HistoryModel order) async {
    order.status = "Selesai";
    await order.save();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Pesanan ${order.orderId} telah diselesaikan."),
        backgroundColor: _accentPink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    await _showOrderCompleteNotification();
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _primaryPink,
      appBar: AppBar(
        title: Text(
          "Riwayat Pesanan",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: _accentPink,
        elevation: 0,
      ),
      body: FutureBuilder<Box<HistoryModel>>(
        future: _historyBoxFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: _accentPink));
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 60, color: _accentPink),
                    const SizedBox(height: 16),
                    Text(
                      "Error memuat riwayat: ${snapshot.error}",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _textColor, fontSize: 16),
                    ),
                  ],
                ),
              ),
            );
          }

          final historyBox = snapshot.data!;

          return ValueListenableBuilder(
            valueListenable: historyBox.listenable(),
            builder: (context, Box<HistoryModel> box, _) {
              if (box.values.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history_outlined,
                        size: 80,
                        color: _secondaryTextColor.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "Belum ada riwayat pesanan",
                        style: TextStyle(
                          fontSize: 18,
                          color: _secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Pesanan Anda akan muncul di sini",
                        style: TextStyle(
                          fontSize: 14,
                          color: _secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final orders = box.values.toList()
                ..sort((a, b) => b.orderDate.compareTo(a.orderDate));

              return ListView.builder(
                itemCount: orders.length,
                padding: const EdgeInsets.all(16),
                itemBuilder: (context, index) {
                  final order = orders[index];
                  bool isDelivering = order.status == "Sedang Dikirim";
                  bool isCompleted = order.status == "Selesai";

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _accentPink.withOpacity(0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header dengan Order ID dan Status
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      order.orderId,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                        color: _textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat(
                                        'dd MMMM yyyy, HH:mm',
                                      ).format(order.orderDate),
                                      style: TextStyle(
                                        color: _secondaryTextColor,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isDelivering
                                      ? Colors.orange.withOpacity(0.1)
                                      : isCompleted
                                      ? Colors.green.withOpacity(0.1)
                                      : _accentPink.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isDelivering
                                        ? Colors.orange
                                        : isCompleted
                                        ? Colors.green
                                        : _accentPink,
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  order.status,
                                  style: TextStyle(
                                    color: isDelivering
                                        ? Colors.orange
                                        : isCompleted
                                        ? Colors.green
                                        : _accentPink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),
                          const Divider(height: 1),

                          // Daftar Produk
                          const SizedBox(height: 16),
                          Text(
                            "Produk Dipesan (${order.items.length} item):",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _textColor,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...order.items.map((item) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Container(
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: _accentPink,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      item.namaBarang,
                                      style: TextStyle(
                                        color: _textColor,
                                        fontSize: 14,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatCurrency(
                                      double.tryParse(
                                            item.harga.replaceAll(
                                              RegExp(r'[^0-9]'),
                                              '',
                                            ),
                                          ) ??
                                          0,
                                    ),
                                    style: TextStyle(
                                      color: _accentPink,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),

                          const SizedBox(height: 16),
                          const Divider(height: 1),

                          // Ringkasan Pembayaran
                          const SizedBox(height: 16),
                          _buildSummaryRow(
                            "Subtotal",
                            _formatCurrency(
                              order.totalPaid - order.shippingCost,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildSummaryRow(
                            "Ongkir (${order.courier})",
                            _formatCurrency(order.shippingCost),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                  color: _accentPink.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                            ),
                            child: _buildSummaryRow(
                              "Total Bayar",
                              _formatCurrency(order.totalPaid),
                              isTotal: true,
                            ),
                          ),

                          // Tombol Pesanan Selesai
                          if (isDelivering) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              height: 45,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _accentPink,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 2,
                                  shadowColor: _accentPink.withOpacity(0.3),
                                ),
                                onPressed: () => _completeOrder(order),
                                child: Text(
                                  "Pesanan Selesai",
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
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

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 15 : 14,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            color: isTotal ? _textColor : _secondaryTextColor,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: FontWeight.w700,
            color: isTotal ? _accentPink : _textColor,
          ),
        ),
      ],
    );
  }
}
