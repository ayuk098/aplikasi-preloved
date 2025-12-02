import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:project_akhir_preloved/models/barang_model.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:project_akhir_preloved/services/xendit_service.dart';
import 'package:project_akhir_preloved/views/payment_webview.dart';
import 'package:project_akhir_preloved/views/main_screen.dart';
import 'package:project_akhir_preloved/models/history_model.dart';
import 'package:project_akhir_preloved/controllers/barang_controller.dart';
import 'package:intl/intl.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late Future<Box<Barang>> _cartBoxFuture;
  Box<Barang>? cartBox;

  String? _userId;
  String? _selectedCourier;

  double _shippingCost = 0.0;
  double _subTotal = 0.0;

  bool _isCalculating = false;
  bool _isPlacingOrder = false;

  final TextEditingController _addressController = TextEditingController(
    text: "Pilih Kurir untuk mendeteksi alamat GPS Anda",
  );

  String _locationStatus = "Silakan pilih kurir untuk menghitung ongkir.";

  final List<String> couriers = ["JNE - REG", "SiCepat - HALU", "J&T - EZ"];

  // Soft pink color scheme
  final Color _primaryPink = Color(0xFFFFFAFB);
  final Color _accentPink = Color(0xFFFB6F92);
  final Color _lightPink = Color(0xFFFFF0F5);
  final Color _textColor = Color(0xFF2D2D2D);
  final Color _secondaryTextColor = Color(0xFF666666);
  final Color _cardColor = Colors.white;

  String? _getUserId() {
    final session = Hive.box('session_box').get('user', defaultValue: {});
    return session['id'];
  }

  @override
  void initState() {
    super.initState();
    _cartBoxFuture = _loadCart();
  }

  Future<Box<Barang>> _loadCart() async {
    _userId = _getUserId();
    if (_userId == null) {
      throw Exception("User tidak ditemukan, silakan login ulang.");
    }

    final boxName = "cart_box_$_userId";

    if (!Hive.isBoxOpen(BarangController.barangBoxName)) {
      await Hive.openBox<Barang>(BarangController.barangBoxName);
    }

    if (!Hive.isAdapterRegistered(HistoryModelAdapter().typeId)) {
      Hive.registerAdapter(HistoryModelAdapter());
    }

    final box = await Hive.openBox<Barang>(boxName);
    cartBox = box;

    _calculateSubtotal(box);
    return box;
  }

  void _calculateSubtotal(Box<Barang> box) {
    _subTotal = box.values.fold(
      0,
      (sum, item) =>
          sum +
          (int.tryParse(item.harga.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0),
    );
  }

  Future<void> _calculateShipping(String? courier) async {
    if (courier == null || cartBox == null || cartBox!.isEmpty) return;

    setState(() {
      _selectedCourier = courier;
      _isCalculating = true;
      _locationStatus = "Meminta izin lokasi...";
      _addressController.text = "Mencari lokasi Anda...";
    });

    try {
      final userPosition = await _getUserLocation();
      final placemarks = await placemarkFromCoordinates(
        userPosition.latitude,
        userPosition.longitude,
      );

      String userAddress = "Tidak dapat mendeteksi alamat";
      if (placemarks.isNotEmpty) {
        final pm = placemarks.first;
        userAddress =
            "${pm.street ?? ''}, ${pm.subLocality ?? ''}, ${pm.locality ?? ''}";
      }
      _addressController.text = userAddress;

      final sellerAddress = cartBox!.values.first.lokasi;
      final sellerLocations = await locationFromAddress(sellerAddress);
      if (sellerLocations.isEmpty) {
        throw Exception("Alamat penjual tidak valid: $sellerAddress");
      }
      final sellerLocation = sellerLocations.first;

      final distance =
          Geolocator.distanceBetween(
            userPosition.latitude,
            userPosition.longitude,
            sellerLocation.latitude,
            sellerLocation.longitude,
          ) /
          1000;

      double costPerKm = 150;
      if (courier.contains("JNE")) costPerKm = 100;
      if (courier.contains("SiCepat")) costPerKm = 80;
      if (courier.contains("J&T")) costPerKm = 90;

      const baseCost = 5000;
      _shippingCost = baseCost + (distance * costPerKm);

      setState(() {
        _locationStatus =
            "Jarak: ${distance.toStringAsFixed(1)} km dari lokasi penjual";
        _isCalculating = false;
      });
    } catch (e) {
      setState(() {
        _shippingCost = 0;
        _locationStatus = "Gagal menghitung ongkir: $e";
        _addressController.text = "Gagal mendeteksi alamat.";
        _isCalculating = false;
      });
    }
  }

  Future<Position> _getUserLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception("GPS tidak aktif.");
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) {
      throw Exception("Izin lokasi ditolak permanen.");
    }
    return Geolocator.getCurrentPosition();
  }

  Future<void> _handlePayment() async {
    if (_userId == null || cartBox == null) return;

    setState(() => _isPlacingOrder = true);
    List<String> soldItemNames = [];
    List<dynamic> itemKeys = cartBox!.keys.toList();

    try {
      for (var key in itemKeys) {
        final isAlreadySold = await BarangController.isSold(key);
        if (isAlreadySold) {
          soldItemNames.add(cartBox!.get(key)!.namaBarang);
          await cartBox!.delete(key);
        }
      }

      if (soldItemNames.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Barang: ${soldItemNames.join(", ")} sudah terjual dan dihapus dari keranjang.",
            ),
            backgroundColor: Colors.orange,
          ),
        );
        _calculateSubtotal(cartBox!);
        setState(() => _isPlacingOrder = false);
        return;
      }

      if (cartBox!.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Keranjang Anda kosong."),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isPlacingOrder = false);
        return;
      }

      final response = await XenditService.createInvoice(
        _subTotal,
        _shippingCost,
        cartBox!.values.toList(),
      );

      final invoiceUrl = response['invoice_url'];
      final invoiceId = response['invoice_id'];

      final paymentResult = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              PaymentWebView(invoiceUrl: invoiceUrl, invoiceId: invoiceId),
        ),
      );

      if (paymentResult == true) {
        final historyBox = await Hive.openBox<HistoryModel>(
          "history_box_$_userId",
        );
        List<Barang> purchasedItems = [];

        for (var key in cartBox!.keys) {
          await BarangController.markAsSold(key);
          purchasedItems.add(cartBox!.get(key)!);
        }

        final order = HistoryModel(
          orderId: "PRELOVED-${DateTime.now().millisecondsSinceEpoch}",
          items: purchasedItems,
          totalPaid: _subTotal + _shippingCost,
          orderDate: DateTime.now(),
          courier: _selectedCourier ?? "Tidak ada kurir",
          status: "Sedang Dikirim",
          shippingCost: _shippingCost,
        );

        await historyBox.add(order);
        await cartBox!.clear();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Pembayaran Berhasil!"),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 2)),
          (route) => false,
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Pembayaran dibatalkan atau gagal."),
            backgroundColor: Colors.grey,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  String _formatCurrency(double number) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(number);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Box<Barang>>(
      future: _cartBoxFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting ||
            !snapshot.hasData) {
          return Scaffold(
            backgroundColor: _primaryPink,
            appBar: AppBar(
              title: Text(
                "Checkout",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: _accentPink,
              iconTheme: const IconThemeData(color: Colors.white),
              elevation: 0,
            ),
            body: Center(child: CircularProgressIndicator(color: _accentPink)),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: _primaryPink,
            appBar: AppBar(
              title: Text(
                "Checkout",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: _accentPink,
              iconTheme: const IconThemeData(color: Colors.white),
              elevation: 0,
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 60, color: _accentPink),
                    const SizedBox(height: 16),
                    Text(
                      "Error: ${snapshot.error}",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: _textColor),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: _primaryPink,
          appBar: AppBar(
            title: Text(
              "Checkout",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            backgroundColor: _accentPink,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: ValueListenableBuilder(
            valueListenable: cartBox!.listenable(),
            builder: (context, Box<Barang> box, _) {
              if (box.isEmpty) {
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
                        "Keranjang Anda kosong.",
                        style: TextStyle(
                          fontSize: 18,
                          color: _secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          _buildOrderItems(),
                          const SizedBox(height: 16),
                          _buildAddressSection(),
                          const SizedBox(height: 16),
                          _buildShippingSelection(),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                  _buildPaymentSummary(),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildOrderItems() {
    return _buildSection(
      "Produk Pesanan",
      Icons.shopping_bag_outlined,
      ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: cartBox?.length ?? 0,
        itemBuilder: (context, index) {
          final barang = cartBox!.getAt(index)!;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _lightPink,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _accentPink.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    barang.linkGambar,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 60,
                      height: 60,
                      color: _cardColor,
                      child: Icon(Icons.photo, color: _accentPink),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        barang.namaBarang,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _textColor,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        barang.brand,
                        style: TextStyle(
                          fontSize: 13,
                          color: _accentPink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Ukuran: ${barang.ukuran}",
                        style: TextStyle(
                          fontSize: 12,
                          color: _secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formatCurrency(
                    double.tryParse(
                          barang.harga.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0,
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _accentPink,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddressSection() {
    return _buildSection(
      "Alamat Pengiriman",
      Icons.location_on_outlined,
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              readOnly: true,
              controller: _addressController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Alamat akan terdeteksi otomatis...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: _accentPink.withOpacity(0.3)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: _accentPink.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: _accentPink),
                ),
                filled: true,
                fillColor: _cardColor,
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Alamat akan terdeteksi otomatis saat memilih kurir",
              style: TextStyle(fontSize: 12, color: _secondaryTextColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShippingSelection() {
    return _buildSection(
      "Pengiriman",
      Icons.local_shipping_outlined,
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _accentPink.withOpacity(0.3)),
              ),
              child: DropdownButtonFormField<String>(
                value: _selectedCourier,
                hint: Text(
                  "Pilih Kurir",
                  style: TextStyle(color: _secondaryTextColor),
                ),
                items: couriers.map((c) {
                  return DropdownMenuItem(
                    value: c,
                    child: Text(c, style: TextStyle(color: _textColor)),
                  );
                }).toList(),
                onChanged: (v) => _calculateShipping(v),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: Icon(Icons.arrow_drop_down, color: _accentPink),
              ),
            ),
            const SizedBox(height: 12),
            _isCalculating
                ? Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _lightPink,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _accentPink,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Menghitung ongkir...",
                            style: TextStyle(
                              color: _textColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _lightPink,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _locationStatus,
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, Widget child) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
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
          ),
          const Divider(height: 1),
          child,
        ],
      ),
    );
  }

  Widget _buildPaymentSummary() {
    return ValueListenableBuilder(
      valueListenable: cartBox!.listenable(),
      builder: (context, Box<Barang> box, _) {
        _calculateSubtotal(box);
        final total = _subTotal + _shippingCost;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSummaryRow("Subtotal", _formatCurrency(_subTotal)),
              _buildSummaryRow("Ongkos Kirim", _formatCurrency(_shippingCost)),
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 8),
              _buildSummaryRow(
                "Total Pembayaran",
                _formatCurrency(total),
                isTotal: true,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed:
                      (_selectedCourier == null ||
                          _isCalculating ||
                          _isPlacingOrder ||
                          box.isEmpty)
                      ? null
                      : _handlePayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentPink,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    elevation: 3,
                    shadowColor: _accentPink.withOpacity(0.3),
                  ),
                  child: _isPlacingOrder
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : Text(
                          "Bayar Sekarang",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
              color: isTotal ? _textColor : _secondaryTextColor,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 20 : 15,
              fontWeight: FontWeight.w700,
              color: isTotal ? _accentPink : _textColor,
            ),
          ),
        ],
      ),
    );
  }
}
