import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:project_akhir_preloved/models/barang_model.dart';

class XenditService {
  static const String baseUrl = 'https://xendit-server.vercel.app';

  static Future<Map<String, dynamic>> createInvoice(
    double amount,
    double shippingCost,
    List<Barang> items,
  ) async {
    final String url = "$baseUrl/create-invoice";

    final user = Hive.box('session_box').get('user', defaultValue: {});
    final String userEmail = user['email'] ?? 'guest@example.com';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'amount': (amount + shippingCost).toInt(),
          'description': 'Pembayaran untuk ${items.length} produk preloved',
          'payer_email': userEmail,
          'external_id': 'preloved-${DateTime.now().millisecondsSinceEpoch}',
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['invoice_url'] == null) {
          throw Exception("Server tidak mengembalikan invoice_url.");
        }
        final invoiceId = data['invoice_id'] ?? data['id'] ?? null;
        return {
          'invoice_url': data['invoice_url'],
          'invoice_id': invoiceId,
          'raw': data,
        };
      } else {
        throw Exception(
          "Server Gagal (${response.statusCode}): ${response.body}",
        );
      }
    } catch (e) {
      throw Exception("Gagal terhubung ke server pembayaran: $e");
    }
  }
}
